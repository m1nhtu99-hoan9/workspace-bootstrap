-- Shared helpers for tests/nvim/test_*.lua. Each file runs in its own headless Neovim (scripts/minitest.lua), which
-- drives child Neovims with Thomas's config. `python3 tools/check.py --only nvim` runs all, `--only nvim:git` one.
--
-- Where a test belongs:
-- | Concept                                                       | File in tests/nvim/ |
-- |---------------------------------------------------------------|---------------------|
-- | Boot, clipboard safety, Oil as the first key, restart         | test_boot.lua       |
-- | Themes: celestial, mayukai, velvet, Kanagawa cache, contrast  | test_themes.lua     |
-- | Windows, splits, buffers, zoom, core leader keys              | test_nav.lua        |
-- | snacks.nvim pickers, explorer, grep, resume                   | test_pickers.lua    |
-- | oil.nvim, yazi, conform, special paths                        | test_files.lua      |
-- | mini.diff, mini-git, lazygit, Oil with lazygit                | test_git.lua        |
-- | nvim-treesitter, blink.cmp, language server, Clojure          | test_editing.lua    |
--
-- tools/check.py sets the CHECK_* variables. Without them, as in `:lua MiniTest.run_at_location()`, a test uses the
-- repository in the working directory, the installed plugins and a temporary folder.
--
-- `child.start()` always passes `--clean`: 97 keymaps instead of 192, no plugins, no theme, and no error. So the
-- child gets `-u <config>/init.lua` to load the config, and `--cmd 'set rtp^=<config>'` to put it on the runtime path,
-- without which `require 'config.lazy'` is not found. `--cmd 'cd …'` is too late for relative file arguments.
local M = {}

local uv, fn = vim.uv, vim.fn
local repo = vim.env.CHECK_REPO or assert(uv.cwd())
local data_home = vim.env.CHECK_DATA_HOME or vim.fs.dirname(fn.stdpath 'data')
local sandbox = vim.env.CHECK_SANDBOX or fn.tempname()
fn.mkdir(sandbox, 'p')
-- The real path: macOS keeps /var/folders under /private, and the child names its buffers that way.
M.sandbox = assert(uv.fs_realpath(sandbox))
local WAIT = tonumber(vim.env.CHECK_WAIT) or 20000 -- a ceiling, not a delay
-- An in-memory clipboard, set before the config loads, so no copy key overwrites the real one.
local FAKE_CLIPBOARD = "lua local r = {} local function c(n) return function(l, k) r[n] = { l, k } end end "
  .. "local function p(n) return function() return r[n] or { { '' }, 'v' } end end "
  .. "vim.g.clipboard = { name = 'test', copy = { ['+'] = c '+', ['*'] = c '*' }, paste = { ['+'] = p '+', ['*'] = p '*' } }"
-- What a failed wait prints beside the state it waited for.
local SEEN = [[return vim.inspect({ mode = vim.api.nvim_get_mode().mode, buffer = vim.api.nvim_buf_get_name(0),
  filetype = vim.bo.filetype, line = vim.api.nvim_get_current_line(), errmsg = vim.v.errmsg }, { newline = ' ', indent = '' })]]
local children = 0

---Starts a child Neovim with Thomas's config and its own config, data, state and cache folders.
---@param o {cwd: string, args?: string[], env?: table<string, string>, state?: string}
function M.new_child(o)
  local dir = ('%s/r%.0f'):format(M.sandbox, uv.hrtime())
  local config, data, state = dir .. '/config/nvim', dir .. '/data', o.state or dir .. '/state'
  for _, d in ipairs { dir .. '/config', data .. '/nvim/snacks', state } do fn.mkdir(d, 'p') end
  assert(uv.fs_symlink(repo .. '/dotfiles/nvim', config))
  for _, part in ipairs { 'lazy', 'site' } do assert(uv.fs_symlink(data_home .. '/nvim/' .. part, data .. '/nvim/' .. part)) end
  local env = { XDG_CONFIG_HOME = dir .. '/config', XDG_DATA_HOME = data, XDG_STATE_HOME = state, XDG_CACHE_HOME = dir .. '/cache' }
  -- A test never downloads: the config's installers meet a closed port, also when the plugins are the ones in use.
  for _, k in ipairs { 'http_proxy', 'https_proxy', 'all_proxy', 'HTTPS_PROXY', 'ALL_PROXY' } do env[k] = 'http://127.0.0.1:9' end
  env = vim.tbl_extend('force', env, o.env or {})

  local child = MiniTest.new_child_neovim()
  local args = { '-u', config .. '/init.lua', '--cmd', 'set rtp^=' .. config, '-i', 'NONE', '--cmd', 'set lines=30 columns=120' }
  vim.list_extend(args, { '--cmd', FAKE_CLIPBOARD, '--cmd', 'cd ' .. fn.fnameescape(o.cwd) })
  local saved = {} -- the child inherits this process's environment, which is restored after the start
  for k, v in pairs(env) do saved[k], vim.env[k] = vim.env[k], v end
  child.start(vim.list_extend(args, o.args or {}), { connection_timeout = WAIT })
  for k in pairs(env) do vim.env[k] = saved[k] end
  children = children + 1
  if children == 2 and vim.env.CHECK_SPEC and not vim.endswith(vim.env.CHECK_SPEC, 'test_boot.lua') then
    io.stdout:write '\nWARN  this file started a second child Neovim; a restart belongs in test_boot.lua\n'
  end
  child.lua 'vim.api.nvim_exec_autocmds("UIEnter", {})' -- as in a terminal: what waits for the screen loads now

  ---Waits until the expression is true in the child, and names the state that never came.
  function child.need(expr, what)
    if vim.wait(WAIT, function() return not child.is_blocked() and child.lua_get(expr) == true end, 20) then return end
    local seen = child.is_blocked() and 'a prompt that blocks typing' or child.lua(SEEN)
    error(('%s\n  waited %d s for: %s\n  saw: %s'):format(what, WAIT / 1000, expr, seen), 2)
  end

  local stop = child.stop
  ---Quits with :qall!, so the child writes what the next start reads. A child at a prompt is killed instead.
  function child.stop()
    local job = child.job
    if not job then return end
    if child.is_blocked() then
      fn.jobstop(job.id)
    else
      pcall(child.api.nvim_exec_lua, 'vim.lsp.stop_client(vim.lsp.get_clients(), true)', {})
      pcall(child.api.nvim_command, 'silent! qall!')
      if fn.jobwait({ job.id }, WAIT)[1] == -1 then fn.jobstop(job.id) end
    end
    stop()
  end

  return child
end

---Presses keys, then waits for the state that must follow.
function M.press(child, keys, expr, what)
  child.api.nvim_input(keys)
  child.need(expr, ('%s (%s)'):format(what, keys))
end

function M.ok(cond, msg)
  if not cond then error(msg or 'failed', 2) end
end

---Runs git without the user's settings, and returns its output.
function M.git(dir, ...)
  local env = { GIT_AUTHOR_NAME = 't', GIT_AUTHOR_EMAIL = 't@x', GIT_COMMITTER_NAME = 't', GIT_COMMITTER_EMAIL = 't@x', GIT_CONFIG_GLOBAL = '/dev/null', GIT_CONFIG_NOSYSTEM = '1' }
  local r = vim.system({ 'git', '-C', dir, ... }, { env = env }):wait()
  M.ok(r.code == 0, 'git: ' .. (r.stderr or ''))
  return r.stdout
end

function M.write(path, lines)
  fn.mkdir(vim.fs.dirname(path), 'p')
  fn.writefile(lines, path)
end

---A repository `<sandbox>/<name>` on branch main, with one commit of these files.
---@param name string
---@param files table<string, string[]>
---@return string dir
function M.repo(name, files)
  local dir = M.sandbox .. '/' .. name
  for path, lines in pairs(files) do M.write(dir .. '/' .. path, lines) end
  M.git(dir, 'init', '-q', '-b', 'main')
  M.git(dir, 'add', '.')
  M.git(dir, 'commit', '-q', '-m', 'init')
  return dir
end

---The repository most files start in.
function M.shop()
  return M.repo('shop', {
    ['src/a.lua'] = { 'local M = {}', 'function M.first(alpha, beta)', '  local xylophone_alpha = alpha', '  local xylophone_beta = beta', '  return xylophone_alpha + xylophone_beta', 'end', '', 'function M.second(x, y)', '  return x * y', 'end', 'return M' },
    ['src/c.lua'] = { 'return 3' },
    ['src/a.cs'] = { 'var (x, y) = (1, 2);' },
    ['src/demo.clj'] = { '(ns demo)', '(+ 1) 2' },
  })
end

return M
