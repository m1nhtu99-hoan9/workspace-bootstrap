-- Shared helpers for tests/nvim/test_*.lua. One file runs in its own headless Neovim:
--   CHECK_SPEC=<file> CHECK_SANDBOX=<fresh dir> nvim --headless -u scripts/minitest.lua
-- `tools/check.py --only nvim:<area>` runs one file, `--only nvim` runs all in parallel.
--
-- Routing table: where a test belongs.
-- | Concept | File |
-- |---|---|
-- | Boot, clipboard safety, Oil as the first key, restart | test_boot.lua |
-- | Themes: celestial, mayukai, velvet, Kanagawa cache, contrast (OKLab) | test_themes.lua |
-- | Windows, splits, buffers, zoom, core leader keys | test_nav.lua |
-- | snacks.nvim pickers, explorer, grep, resume | test_pickers.lua |
-- | oil.nvim, yazi, conform, special paths | test_files.lua |
-- | mini.diff, mini-git, lazygit, Oil with lazygit | test_git.lua |
-- | nvim-treesitter, blink.cmp, language server, Clojure | test_editing.lua |
--
-- A child must run Thomas's config, and `child.start()` always passes `--clean` on top: 97 keymaps,
-- no plugins, no theme, no error. The `-u <sandbox>/config/nvim/init.lua` argument below loads the
-- config, and `--cmd 'set rtp^=<sandbox>/config/nvim'` puts it on the runtime path, because `-u`
-- alone fails with `module 'config.lazy' not found`. Together they give the same keymaps, plugins,
-- theme, options and runtime path as a real start.
-- File arguments stay absolute: the `--cmd 'cd ...'` runs too late for relative ones.

local M = {}

local uv, fn = vim.uv, vim.fn
local repo = assert(vim.env.CHECK_REPO, 'CHECK_REPO not set')
local cfg, data_home = repo .. '/dotfiles/nvim', assert(vim.env.CHECK_DATA_HOME, 'CHECK_DATA_HOME not set')
-- The real path, as the old suite resolved its own folder: macOS keeps /var/folders under /private,
-- and the child resolves it, so buffer names and the fixture paths must agree.
local sandbox = assert(vim.env.CHECK_SANDBOX, 'CHECK_SANDBOX not set')
sandbox = assert(uv.fs_realpath(sandbox))

-- A ceiling, not a delay: a wait ends as soon as its state holds, so a busy machine only makes the suite slower.
local WAIT = tonumber(vim.env.CHECK_WAIT) or 20000
-- What a failed wait prints beside the state it waited for.
local SEEN = [[
  local diff = package.loaded['mini.diff'] and MiniDiff.get_buf_data(0)
  local blink = package.loaded['blink.cmp']
  return vim.inspect({
    mode = vim.api.nvim_get_mode().mode, buffer = vim.api.nvim_buf_get_name(0), filetype = vim.bo.filetype,
    cursor = vim.api.nvim_win_get_cursor(0), line = vim.api.nvim_get_current_line(), diff = diff and diff.summary,
    menu = blink and blink.is_visible(), pickers = Snacks and #Snacks.picker.get(), errmsg = vim.v.errmsg,
  }, { newline = ' ', indent = '' })
]]

-- An in-memory clipboard, set before the config loads. The copy keys would otherwise
-- overwrite the real clipboard of whoever runs the suite.
local FAKE_CLIPBOARD = table.concat({
  'lua local r = {}',
  'local function copy(n) return function(lines, kind) r[n] = { lines, kind } end end',
  "local function paste(n) return function() return r[n] or { { '' }, 'v' } end end",
  "vim.g.clipboard = { name = 'test', copy = { ['+'] = copy '+', ['*'] = copy '*' }, paste = { ['+'] = paste '+', ['*'] = paste '*' } }",
}, ' ')

-- One child per file: a file that starts a second one warns once, because a restart belongs in
-- test_boot.lua, and a file should reuse its child with `_T.reset()` between cases.
local children, warned = 0, false

---Starts a child Neovim with Thomas's config, alone in a sandbox under CHECK_SANDBOX.
---@param o? {cwd?: string, args?: string[], env?: table<string,string>, state?: string, data?: string}
---@return table
function M.new_child(o)
  o = o or {}
  local dir = ('%s/r%.0f'):format(sandbox, uv.hrtime())
  for _, s in ipairs { 'config', 'state', 'cache' } do fn.mkdir(dir .. '/' .. s, 'p') end
  assert(uv.fs_symlink(cfg, dir .. '/config/nvim'))
  -- A data folder of its own: the installed plugins and parsers, but none of the pickers' history.
  -- A restart can pass the same folder twice, so the links are made only when they are missing.
  local data = o.data or dir .. '/data'
  fn.mkdir(data .. '/nvim/snacks', 'p')
  if not uv.fs_stat(data .. '/nvim/lazy') then
    for _, part in ipairs { 'lazy', 'site' } do assert(uv.fs_symlink(data_home .. '/nvim/' .. part, data .. '/nvim/' .. part)) end
  end
  local config = dir .. '/config/nvim'
  local args = {
    '-u', config .. '/init.lua',
    '--cmd', 'set rtp^=' .. vim.fn.fnameescape(config),
    '-i', 'NONE',
    '--cmd', 'set lines=30 columns=120',
    '--cmd', FAKE_CLIPBOARD,
    '--cmd', 'cd ' .. vim.fn.fnameescape(o.cwd or dir),
  }
  vim.list_extend(args, o.args or {})
  -- jobstart inherits this process's environment, so the sandbox goes in before the start.
  -- An env given here also reaches every later child of this file; a file that needs it has one child.
  local env = {
    XDG_CONFIG_HOME = dir .. '/config',
    XDG_DATA_HOME = data,
    XDG_STATE_HOME = o.state or (dir .. '/state'),
    XDG_CACHE_HOME = dir .. '/cache',
  }
  for k, v in pairs(o.env or {}) do env[k] = v end
  for k, v in pairs(env) do vim.env[k] = v end

  local child = MiniTest.new_child_neovim()
  child.start(args, { connection_timeout = WAIT })
  children = children + 1
  if children > 1 and not warned and not vim.endswith(vim.env.CHECK_SPEC or '', 'test_boot.lua') then
    warned = true
    io.stdout:write('\nWARN  this file started a second child Neovim; a restart belongs in test_boot.lua\n')
    io.stdout:flush()
  end
  -- As in a terminal: the plugins that wait for the screen load now.
  child.lua('vim.api.nvim_exec_autocmds("UIEnter", {})')

  ---Waits until the expression in the child is true, with the ceiling of CHECK_WAIT.
  ---@param expr string
  ---@return boolean
  function child.wait(expr) return vim.wait(WAIT, function() return child.lua_get(expr) == true end, 20) end

  ---Waits for a state of the child, and names the state that never came.
  ---@param expr string
  ---@param what string
  function child.need(expr, what)
    if child.wait(expr) then return end
    error(('%s\n  waited %d s for: %s\n  saw: %s'):format(what, WAIT / 1000, expr, child.lua(SEEN)), 2)
  end

  ---Types keys without waiting, as a person pressing them does.
  ---@param keys string
  function child.input(keys) return child.api.nvim_input(keys) end

  ---The text on one screen row, or on the part of it that one window covers, with the count of its colours.
  ---@param r integer row
  ---@param from? integer first column
  ---@param width? integer columns to read
  ---@return {text: string, attrs: integer}
  function child.row(r, from, width)
    return child.api.nvim_exec_lua([[
      local r, from, width = ...; vim.cmd.redraw(); local t, s, n = {}, {}, 0
      from = from or 1
      for col = from, from + (width or vim.o.columns) - 1 do
        t[#t + 1] = vim.fn.screenstring(r, col)
        local a = vim.fn.screenattr(r, col)
        if not s[a] then s[a] = true; n = n + 1 end
      end
      return { text = table.concat(t), attrs = n }
    ]], { r, from, width })
  end

  local base_stop = child.stop

  ---Quits the child with :qall!, so it writes what the next start reads. A child that shows a prompt
  ---answers no request, so it is killed instead.
  function child.stop()
    local job = child.job
    if not job then return end
    if child.api.nvim_get_mode().blocking then
      fn.jobstop(job.id)
    else
      pcall(child.api.nvim_exec_lua, 'vim.lsp.stop_client(vim.lsp.get_clients(), true)', {})
      pcall(child.api.nvim_command, 'silent! qall!')
      if fn.jobwait({ job.id }, WAIT)[1] == -1 then fn.jobstop(job.id) end
    end
    base_stop()
  end

  return child
end

---Presses keys, then waits for the state that must follow; the message names the key that failed.
---@param child table
---@param keys string
---@param expr string
---@param msg? string
function M.press(child, keys, expr, msg)
  child.api.nvim_input(keys)
  child.need(expr, (msg or '') .. ' (' .. keys .. ')')
end

---Fails a case with its message, as the old `ok(cond, msg)` did.
---@param cond any
---@param msg? string
function M.ok(cond, msg)
  if not cond then error(msg or 'failed', 2) end
end

---Presses the rows of the old contract list: {name?, keys, expr, setup?}.
---@param child table
---@param rows table[] {name: string|string[]?, keys: string, expr: string, setup?: string}
function M.contracts(child, rows)
  for _, r in ipairs(rows) do
    if r[4] then child.lua(r[4]) end
    M.press(child, r[2], r[3], (type(r[1]) == 'table' and r[1][1] or r[1] or r[2]) .. ' (' .. r[2] .. ')')
  end
end

-- Git that answers to no user config, so it behaves the same on every machine.
local genv = { GIT_AUTHOR_NAME = 't', GIT_AUTHOR_EMAIL = 't@x', GIT_COMMITTER_NAME = 't', GIT_COMMITTER_EMAIL = 't@x', GIT_CONFIG_GLOBAL = '/dev/null', GIT_CONFIG_NOSYSTEM = '1' }

---Runs git in a folder, and fails the case with its output when it does not pass.
---@param dir string
---@return string
function M.git(dir, ...)
  local r = vim.system({ 'git', '-C', dir, ... }, { env = genv }):wait()
  M.ok(r.code == 0, 'git: ' .. (r.stderr or ''))
  return r.stdout or ''
end

---Writes lines to a path, making the folders on the way.
---@param path string
---@param lines string[]
function M.write(path, lines)
  fn.mkdir(vim.fs.dirname(path), 'p')
  fn.writefile(lines, path)
end

---Makes the four folders of the suite: shop (git), notes (no git), later (orders, git), other (billing, git).
---@return table fx {shop, notes, later, other}
function M.fixtures()
  local shop, notes = sandbox .. '/shop', sandbox .. '/notes'
  for _, d in ipairs { shop .. '/src', notes } do fn.mkdir(d, 'p') end
  for path, lines in pairs {
    [shop .. '/src/a.lua'] = {
      'local M = {}', 'function M.first(alpha, beta)', '  local xylophone_alpha = alpha',
      '  local xylophone_beta = beta', '  return xylophone_alpha + xylophone_beta', 'end', '',
      'function M.second(x, y)', '  return x * y', 'end', 'return M',
    },
    [shop .. '/src/b.lua'] = { 'local b = 2', 'return b' },
    [shop .. '/src/c.lua'] = { 'local c = 3', 'return c' },
    [shop .. '/src/a.cs'] = { 'var (x, y) = (1, 2);' },
    [shop .. '/src/demo.clj'] = { '(ns demo)', '(+ 1) 2' },
  } do fn.writefile(lines, path) end
  M.git(shop, 'init', '-q', '-b', 'main')
  M.git(shop, 'add', '.')
  M.git(shop, 'commit', '-q', '-m', 'init')

  local later, other = sandbox .. '/orders', sandbox .. '/billing'
  local code, long = {}, {}
  for i = 1, 12 do code[i] = ('local line%d = %d'):format(i, i) end
  for i = 1, 200 do long[i] = 'row ' .. i end
  M.write(later .. '/.gitignore', { '*.log' })
  for name, lines in pairs {
    ['README.md'] = { '# Orders' }, ['src/a.lua'] = { 'return 1' }, ['src/z.lua'] = { 'return 26' },
    ['src/long.txt'] = long, ['src/signs.lua'] = code, ['src/mod.lua'] = { 'return 1' }, ['src/staged.lua'] = { 'return 1' },
    ['src/t.py'] = { 'class A:', '    def one(self, x, y):', '        return x', '', '    def two(self):', '        return 2', '', '', 'class B:', '    pass' },
    ['deep/d1/d2/d3/d4/d5/f5.txt'] = { '5' },
  } do M.write(later .. '/' .. name, lines) end
  M.write(other .. '/README.md', { '# Billing' })
  for _, r in ipairs { later, other } do
    M.git(r, 'init', '-q', '-b', 'main')
    M.git(r, 'add', '.')
    M.git(r, 'commit', '-q', '-m', 'init')
  end
  return { shop = shop, notes = notes, later = later, other = other, sandbox = sandbox }
end

-- A language server inside the child, which answers from a table.
M.mock_lsp = [[
  local capabilities, answers = ...
  return vim.lsp.start({ name = 'mock', cmd = function(dispatch) return {
    request = function(method, _, reply)
      if method == 'initialize' then reply(nil, { capabilities = capabilities })
      else vim.schedule(function() reply(nil, (answers or {})[method]) end) end
      return true, 1
    end,
    notify = function() end, is_closing = function() return false end, terminate = function() dispatch.on_exit(0, 0) end,
  } end }) ~= nil
]]

-- The little helpers the cases read the child with: _T.line(2), _T.reset(), _T.has_ft('wk'), …
M.t = [[
  local shop, A, F = ..., vim.api, vim.fn
  _G._T = {
    shop = shop,
    line = function(n) return A.nvim_buf_get_lines(0, n - 1, n, false)[1] or '' end,
    text = function() return table.concat(A.nvim_buf_get_lines(0, 0, -1, false), '\n') end,
    row = function() return A.nvim_win_get_cursor(0)[1] end,
    go = function(r, col) A.nvim_win_set_cursor(0, { r, col or 0 }) end,
    wins = function() return #A.nvim_tabpage_list_wins(0) end,
    win = function() return A.nvim_get_current_win() end,
    pos = function(w) return A.nvim_win_get_position(w) end,
    reg = function() return F.getreg('+') end,
    file = function() return F.expand('%:t') end,
    ft = function() return vim.bo.filetype end,
    float = function() return A.nvim_win_get_config(0).relative ~= '' end,
    sel_w = function() return math.abs(F.col('.') - F.col('v')) end,
    has_ft = function(ft)
      for _, w in ipairs(A.nvim_list_wins()) do if vim.bo[A.nvim_win_get_buf(w)].filetype == ft then return true end end
      return false
    end,
    has_buf = function(pat)
      for _, w in ipairs(A.nvim_tabpage_list_wins(0)) do if A.nvim_buf_get_name(A.nvim_win_get_buf(w)):find(pat, 1, true) then return true end end
      return false
    end,
    reset = function()
      if Snacks and Snacks.picker then for _, p in ipairs(Snacks.picker.get()) do p:close() end end
      for _, w in ipairs(A.nvim_list_wins()) do if A.nvim_win_get_config(w).relative ~= '' then pcall(A.nvim_win_close, w, true) end end
      vim.v.errmsg = ''
      vim.cmd('silent! only'); F.chdir(shop); vim.cmd('edit! ' .. shop .. '/src/a.lua')
    end,
  }
]]

---Installs the _T helpers in a child, bound to the fixture repository.
---@param child table
---@param shop string
function M.setup_t(child, shop) child.lua(M.t, { shop }) end

return M
