-- Contract-driven child-Neovim suite (run via `tools/check.py`).
-- Presses Thomas's custom keys over RPC, verifies visible results, and fails if any custom
-- cheatsheet key or live <Space> keymap lacks a contract.
local uv, fn = vim.uv, vim.fn
local repo = assert(vim.env.CHECK_REPO or uv.cwd())
local cfg, data_home, keys_json = repo .. '/dotfiles/nvim', assert(vim.env.CHECK_DATA_HOME), assert(vim.env.CHECK_KEYS_JSON)
local tmp = fn.tempname(); fn.mkdir(tmp, 'p'); tmp = assert(uv.fs_realpath(tmp))
local passed, failed = 0, 0
local function ok(cond, msg) if not cond then error(msg or 'failed', 2) end end

-- A ceiling, not a delay: a wait ends as soon as its state holds, so a busy machine only makes the suite slower.
local WAIT = tonumber(vim.env.CHECK_WAIT) or 20000 -- mutation runs expect failures, so they wait less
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

-- A data folder of its own for one child: the installed plugins and parsers, but none of the pickers' history.
local function own_data()
  local dir = tmp .. '/data' .. uv.hrtime()
  -- As after the first use: without this folder snacks.nvim keeps its counts in a file that the next start ignores.
  fn.mkdir(dir .. '/nvim/snacks', 'p')
  for _, part in ipairs { 'lazy', 'site' } do assert(uv.fs_symlink(data_home .. '/nvim/' .. part, dir .. '/nvim/' .. part)) end
  return dir
end

-- A child that shows a prompt answers no request, so no wait inside it can end.
local watchdog, children = assert(uv.new_timer()), {} ---@type uv.uv_timer_t, integer[] process ids

local function case(name, body)
  watchdog:start(60000, 0, function()
    io.stdout:write(('FAIL  the child Neovim stopped answering in %s. Is a prompt waiting?\n'):format(name))
    io.stdout:flush()
    for _, pid in ipairs(children) do uv.kill(pid, 'sigkill') end -- ends the waiting request, so the case fails
  end)
  local t0, good, err = uv.hrtime(), xpcall(body, debug.traceback)
  local dt = (uv.hrtime() - t0) / 1e9
  if good then
    passed = passed + 1; print(('PASS  %5.2fs  %s'):format(dt, name))
  else
    failed = failed + 1; print(('FAIL  %5.2fs  %s\n%s'):format(dt, name, err))
  end
end

-- An in-memory clipboard, set before the config loads. The copy keys would otherwise
-- overwrite the real clipboard of whoever runs the suite.
local FAKE_CLIPBOARD = table.concat({
  'lua local r = {}',
  'local function copy(n) return function(lines, kind) r[n] = { lines, kind } end end',
  "local function paste(n) return function() return r[n] or { { '' }, 'v' } end end",
  "vim.g.clipboard = { name = 'test', copy = { ['+'] = copy '+', ['*'] = copy '*' }, paste = { ['+'] = paste '+', ['*'] = paste '*' } }",
}, ' ')

local function child_new(o)
  local dir = tmp .. '/r' .. uv.hrtime()
  for _, s in ipairs { 'config', 'state', 'cache' } do fn.mkdir(dir .. '/' .. s, 'p') end
  assert(uv.fs_symlink(o.config or cfg, dir .. '/config/nvim'))
  local pipe = dir .. '/s.sock'
  local cmd = { vim.v.progpath, '--headless', '-n', '-i', 'NONE', '--listen', pipe, '--cmd', 'set lines=30 columns=120', '--cmd', FAKE_CLIPBOARD }
  vim.list_extend(cmd, o.args or {})
  local env = vim.tbl_extend('force', {
    XDG_CONFIG_HOME = dir .. '/config', XDG_DATA_HOME = o.data or own_data(),
    XDG_STATE_HOME = o.state or (dir .. '/state'), XDG_CACHE_HOME = dir .. '/cache',
  }, o.env or {})
  local job, ch = fn.jobstart(cmd, { cwd = o.cwd or dir, env = env }), nil
  ok(job > 0 and vim.wait(WAIT, function()
    local c_ok, c0 = pcall(fn.sockconnect, 'pipe', pipe, { rpc = true })
    if c_ok then ch = c0; return true end
  end, 20), 'child connect')
  children[#children + 1] = fn.jobpid(job)
  local child
  child = {
    lua = function(code, ...) return vim.rpcrequest(ch, 'nvim_exec_lua', code, { ... }) end,
    input = function(k) return vim.rpcrequest(ch, 'nvim_input', k) end,
    wait = function(expr)
      return vim.wait(WAIT, function() return vim.rpcrequest(ch, 'nvim_exec_lua', 'return ' .. expr, {}) == true end, 20)
    end,
    -- Wait for a state of the child, and name the state that never came.
    need = function(expr, what)
      if child.wait(expr) then return end
      error(('%s\n  waited %d s for: %s\n  saw: %s'):format(what, WAIT / 1000, expr, child.lua(SEEN)), 2)
    end,
    -- The text on one screen row, or on the part of it that one window covers.
    row = function(r, from, width)
      return vim.rpcrequest(ch, 'nvim_exec_lua', [[
        local r, from, width = ...; vim.cmd.redraw(); local t, s, n = {}, {}, 0
        from = from or 1
        for col = from, from + (width or vim.o.columns) - 1 do
          t[#t + 1] = vim.fn.screenstring(r, col)
          local a = vim.fn.screenattr(r, col)
          if not s[a] then s[a] = true; n = n + 1 end
        end
        return { text = table.concat(t), attrs = n }
      ]], { r, from, width })
    end,
    stop = function()
      pcall(vim.rpcrequest, ch, 'nvim_exec_lua', 'vim.lsp.stop_client(vim.lsp.get_clients(), true)', {})
      pcall(vim.rpcrequest, ch, 'nvim_command', 'silent! qall!')
      -- What Neovim keeps for the next start is written on the way out.
      if fn.jobwait({ job }, WAIT)[1] == -1 then pcall(fn.jobstop, job) end
      pcall(fn.chanclose, ch); pcall(fn.chanclose, job)
    end,
  }
  -- As in a terminal: the plugins that wait for the screen load now.
  child.lua('vim.api.nvim_exec_autocmds("UIEnter", {})')
  return child
end

local shop, notes = tmp .. '/shop', tmp .. '/notes'
for _, d in ipairs { shop .. '/src', notes } do fn.mkdir(d, 'p') end
local genv = { GIT_AUTHOR_NAME = 't', GIT_AUTHOR_EMAIL = 't@x', GIT_COMMITTER_NAME = 't', GIT_COMMITTER_EMAIL = 't@x', GIT_CONFIG_GLOBAL = '/dev/null', GIT_CONFIG_NOSYSTEM = '1' }
local function git(dir, ...)
  local r = vim.system({ 'git', '-C', dir, ... }, { env = genv }):wait()
  ok(r.code == 0, 'git: ' .. (r.stderr or '')); return r.stdout or ''
end

for path, lines in pairs {
  [shop .. '/src/a.lua'] = {
    'local M = {}', 'function M.first(alpha, beta)', '  local xylophone_alpha = alpha',
    '  local xylophone_beta = beta', '  return xylophone_alpha + xylophone_beta', 'end', '',
    'function M.second(x, y)', '  return x * y', 'end', 'return M',
  },
  [shop .. '/src/b.lua'] = { 'local b = 2', 'return b' },
  [shop .. '/src/c.lua'] = { 'local c = 3', 'return c' },
  [shop .. '/src/100%.md'] = { '# 100% done' },
  [shop .. '/src/a.cs'] = { 'var (x, y) = (1, 2);' },
  [shop .. '/src/a.tf'] = { 'resource "null_resource" "a" {}' },
  [shop .. '/src/demo.clj'] = { '(ns demo)', '(+ 1) 2' },
  [notes .. '/b.md'] = { '# note' },
} do fn.writefile(lines, path) end
git(shop, 'init', '-q', '-b', 'main'); git(shop, 'add', '.'); git(shop, 'commit', '-q', '-m', 'init')

local BUILTIN, EXTERNAL, CONTRACTED, LEADER = {}, { ['clj-eval-form'] = 'nREPL', ['clj-eval-top'] = 'nREPL', ['clj-eval-selection'] = 'nREPL' }, {}, {}
for _, id in ipairs(vim.split('move-bracket move-mark-go edit-comment edit-comment-selection grammar-verb-gc code-references code-rename code-action code-implementation code-hover code-diag-next code-diag-prev code-diag-show', ' ')) do
  BUILTIN[id] = true
end
local function track(ids, key)
  for _, id in ipairs(type(ids) == 'table' and ids or { ids }) do CONTRACTED[id] = true end
  if key and key:sub(1, 1) == ' ' then LEADER[key] = true end
end

-- A language server inside the child, which answers from a table.
local MOCK = [[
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

case('bare-start+oil', function()
  -- Opening the directory earlier hides the first-keypress error.
  local k = child_new { cwd = shop }
  k.input('-')
  local opened = k.wait("vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ''")
  local err = k.lua('vim.cmd.redraw(); return vim.v.errmsg')
  k.stop()
  ok(opened, 'bare nvim then - opens Oil')
  ok(err == '', 'bare nvim then -: ' .. err)
end)

local c = child_new { cwd = shop, args = { shop .. '/src/a.lua' } }
c.lua([[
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
]], shop)

local function press(keys, expr, msg, child)
  child = child or c
  child.input(keys); child.need(expr, (msg or '') .. ' (' .. keys .. ')')
end
local function run_contracts(rows)
  for _, r in ipairs(rows) do
    track(r[1] or {}, r[2])
    if r[4] then c.lua(r[4]) end
    press(r[2], r[3], (type(r[1]) == 'table' and r[1][1] or r[1] or r[2]) .. ' (' .. r[2] .. ')')
  end
end

local PICKERS = {
  { id = 'find-file',     key = '  ',  src = 'files',    hidden = true, frecency = true },
  { id = 'find-text',     key = ' /',  src = 'grep',     hidden = true },
  { id = 'find-recent',   key = ' fr', src = 'recent' },
  { id = 'find-resume',   key = ' sR', src = 'recent' },
  { id = 'find-symbols',  key = 'gO',  src = 'symbols' },
  {                       key = ' ss', src = 'symbols' },
  { id = 'find-marks',    key = ' sm', src = 'marks',    mark_a = true },
  { id = 'find-keymaps',  key = ' sk', src = 'keymaps' },
  { id = 'win-buffers',   key = ' ,',  src = 'buffers',  normal = true },
  { id = 'file-tree',     key = ' e',  src = 'explorer', cwd = shop, no_git = true },
  {                       key = ' fe', src = 'explorer', cwd = shop, no_git = true },
  { id = 'file-tree-cwd', key = ' E',  src = 'explorer', cwd = shop .. '/src' },
  {                       key = ' fE', src = 'explorer', cwd = shop .. '/src' },
}

case('startup', function()
  c.need("vim.o.statusline:find('MiniStatusline', 1, true) ~= nil", 'MiniStatusline')
  c.need("vim.o.clipboard == 'unnamedplus'", 'the system clipboard is in use')
  ok(c.lua("return vim.fn['provider#clipboard#Executable']()") == 'test', 'the suite would overwrite the real clipboard')
  local m, e, row = c.lua('return vim.api.nvim_get_mode()'), c.lua('return vim.v.errmsg'), c.row(29)
  ok(e == '' and not m.blocking and m.mode == 'n' and row.text:find('src/a.lua', 1, true) and row.attrs >= 3, 'boot: ' .. e)
end)

case('windows+buffers+clipboard', function()
  c.lua('_T.reset()')
  -- Load three buffers (a, b, c) so H (prev) and L (next) land on different files.
  run_contracts {
    { 'file-copy-rel',     ' fy',   '_T.reg() == "src/a.lua"' },
    { 'file-copy-abs',     ' fY',   '_T.reg() == _T.shop .. "/src/a.lua"' },
    { nil,                 '/xylophone<CR>', 'vim.v.hlsearch == 1' },
    { 'find-clear',        '<Esc>', 'vim.v.hlsearch == 0' },
    { 'win-buffer-prev',   'H',     '_T.file() == "a.lua"', 'vim.cmd("badd ".._T.shop.."/src/b.lua"); vim.cmd("badd ".._T.shop.."/src/c.lua"); vim.cmd("edit ".._T.shop.."/src/b.lua")' },
    { 'win-buffer-next',   'L',     '_T.file() == "b.lua"' },
    { nil,                 'L',     '_T.file() == "c.lua"' },
    { 'win-split-right',   ' |',    '_T.wins() == 2 and _T.pos(_T.win())[2] > _T.pos(_G._w1)[2]', 'vim.cmd("edit ".._T.shop.."/src/a.lua"); _G._w1 = _T.win()' },
    { 'win-left',          '<C-h>', '_T.win() == _G._w1', '_G._w2 = _T.win()' },
    { 'win-right',         '<C-l>', '_T.win() == _G._w2' },
    { 'win-split-below',   ' -',    '_T.wins() == 3 and _T.pos(_T.win())[1] > _T.pos(_G._w2)[1]' },
    { 'win-up',            '<C-k>', '_T.win() == _G._w2', '_G._w3 = _T.win()' },
    { 'win-down',          '<C-j>', '_T.win() == _G._w3' },
    { 'win-zoom',          ' wm',   '_T.float()' },
    { nil,                 ' wm',   'not _T.float()' },
    { 'win-buffer-close',  ' bd',   '_T.wins() == 2 and _T.file() ~= "c.lua"', 'vim.cmd.only(); vim.cmd("edit ".._T.shop.."/src/c.lua"); vim.cmd.vsplit()' },
    { 'win-buffer-others', ' bo',   '#vim.fn.getbufinfo({ buflisted = 1 }) == 1', 'vim.cmd.only(); vim.cmd("badd ".._T.shop.."/src/b.lua")' },
  }
end)

case('pickers+whichkey', function()
  c.lua('_T.reset(); vim.fn.chdir(...)', shop .. '/src')
  c.input('mAjma'); c.need("vim.fn.getpos(\"'A\")[2] > 0", 'mark A')
  for _, p in ipairs(PICKERS) do
    track(p.id or {}, p.key)
    local tag = p.id or p.key
    press(p.key, '#Snacks.picker.get() > 0', tag .. ' open')
    local info = c.lua([[
      local pk, ls = Snacks.picker.get()[1], {}
      for _, it in ipairs(pk:items()) do if it.label then table.insert(ls, it.label) end end
      return { src=pk.opts.source, hidden=pk.opts.hidden, mode=vim.api.nvim_get_mode().mode,
        frecency=pk.opts.matcher and pk.opts.matcher.frecency, cwd=pk:cwd(), exclude=pk.opts.exclude, labels=ls }
    ]])
    ok(p.src == 'symbols' and (info.src == 'treesitter' or info.src == 'lsp_symbols') or info.src == p.src, tag .. ' src=' .. tostring(info.src))
    if p.hidden then ok(info.hidden, tag .. ' hidden') end
    if p.frecency then ok(info.frecency, tag .. ' frecency') end
    if p.normal then ok(info.mode == 'n', tag .. ' normal') end
    if p.cwd then ok(info.cwd == p.cwd, tag .. ' cwd') end
    if p.no_git then ok(vim.list_contains(info.exclude or {}, '.git'), tag .. ' .git') end
    if p.mark_a then ok(vim.list_contains(info.labels, 'A') and not vim.list_contains(info.labels, 'a'), 'marks A-Z') end
    c.lua('for _, pk in ipairs(Snacks.picker.get()) do pk:close() end')
    c.need('#Snacks.picker.get() == 0', tag .. ' close')
  end
  -- The tree searches fuzzily and keeps the folders above a match.
  press(' e', "#Snacks.picker.get() == 1 and #Snacks.picker.get()[1]:items() > 1 and vim.bo.filetype == 'snacks_picker_list'", 'tree open')
  press('/', "vim.bo.filetype == 'snacks_picker_input' and vim.fn.mode() == 'i'", 'tree search box') -- typed any earlier, letters act on files
  press('dmclj', "(function() local s = {}; for _, i in ipairs(Snacks.picker.get()[1]:items()) do s[vim.fs.basename(i.file)] = true end; return s['demo.clj'] and s.src and not s['a.lua'] end)() == true", 'tree fuzzy search')
  c.lua('for _, pk in ipairs(Snacks.picker.get()) do pk:close() end; _T.reset()')
  press(' ?', "(function() for _, w in ipairs(vim.api.nvim_list_wins()) do if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'wk' then return vim.api.nvim_win_get_width(w) < vim.o.columns / 2 end end return false end)()", 'which-key is a box in the corner')
  press('<Esc>', "not _T.has_ft('wk')")
  -- `nvim .` opens the folder in Oil, not in the tree.
  local dir = child_new { cwd = shop, args = { '.' } }
  local in_oil = dir.wait("vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ''")
  dir.stop()
  ok(in_oil, 'nvim . opens Oil')
  run_contracts {
    { 'find-buffer-keys', ' ?', "_T.has_ft('wk')" }, { nil, '<Esc>', "not _T.has_ft('wk')" },
    { 'win-keys', '<C-w><Space>', "_T.has_ft('wk')" }, { nil, '<Esc>', "not _T.has_ft('wk')" },
  }
end)

case('oil+bars+yazi+session', function()
  c.lua('_T.reset()'); track('file-folder')
  -- Verify Oil (not Snacks explorer) owns directory buffers (replace_netrw = false).
  c.lua('vim.cmd("edit " .. ...)', shop .. '/src')
  c.need("_T.ft() == 'oil'", 'a folder opens in Oil')
  c.lua('_T.reset()')
  press('-', "_T.ft() == 'oil' and _T.line(1) ~= ''", 'Oil open')
  local e, stl, row = c.lua('return vim.v.errmsg'), c.lua('return vim.o.statusline'), c.row(29)
  ok(e == '' and stl:find('MiniStatusline', 1, true) and row.attrs >= 3 and c.lua('return _T.float() and vim.wo.signcolumn == "yes:2"'), 'Oil bar/float')
  c.lua("vim.fn.setreg('+', 'KEEP')")
  press(' fy', "vim.fn.execute('messages'):find('Nothing copied', 1, true) ~= nil and _T.reg() == 'KEEP'", 'fy on Oil warns')
  press('-', ("vim.api.nvim_buf_get_name(0) == %q and _T.line(1) ~= ''"):format('oil://' .. shop .. '/'), 'Oil up')
  press(' bd', "not _T.float() and _T.file() == 'a.lua'", 'bd Oil')

  local berr = c.lua([[
    local shop, notes = ...; vim.cmd.split()
    for _, t in ipairs {
      { '', '%F%m%r', '#%t' }, { 'oil:///tmp/bar-probe/', '%F%m%r', '#%t' },
      { 'fugitive://' .. shop .. '/.git//0/a.lua', '%F%m%r', '#%t' },
      { shop .. '/src/100%.md', 'src/100%%.md%m%r', 'shop/%t' }, { notes .. '/b.md', '%F%m%r', 'notes/%t' },
    } do
      local b = vim.api.nvim_create_buf(true, false)
      if t[1] ~= '' then vim.api.nvim_buf_set_name(b, t[1]) end
      vim.api.nvim_win_set_buf(0, b)
      for w, p in pairs { bar = { MiniStatusline.active, t[2] }, line = { TopBar.line, t[3] }, crumb = { TopBar.breadcrumb, '' } } do
        local g, x = pcall(p[1]); if not g or not x:find(p[2], 1, true) then return w .. ':' .. tostring(x) end
      end
    end
    vim.cmd.only(); vim.cmd('edit ' .. shop .. '/src/b.lua')
    vim.bo.fileencoding, vim.bo.fileformat = 'utf-8', 'unix'
    if MiniStatusline.section_fileinfo({ trunc_width = 0 }):find('utf-8[unix]', 1, true) then return 'utf8' end
    vim.b.minigit_summary_string = 'main ( M)'; vim.api.nvim_exec_autocmds('User', { pattern = 'MiniGitUpdated' })
    return vim.b.minigit_summary_string == 'main' and '' or 'minigit'
  ]], shop, notes)
  ok(berr == '', 'bars: ' .. berr)

  run_contracts {
    { 'find-breadcrumb', ' ;', '_G._dp == true', "package.loaded['dropbar.api'] = { pick = function() _G._dp = true end }" },
    { 'file-yazi', ' y', '#_G._yz == 1', "_T.reset(); _G._yz={}; package.loaded['yazi']={yazi=function(_,d) table.insert(_G._yz,d or 'f') end}; vim.api.nvim_create_user_command('Yazi',function() table.insert(_G._yz,'c') end,{force=true}); vim.fn.chdir(_T.shop..'/src')" },
    { 'file-yazi-root', ' Y', '#_G._yz == 2 and _G._yz[2] == _T.shop', "require('yazi').yazi=function(_,d) table.insert(_G._yz,d or 'f') end" },
  }
end)

case('treesitter+clojure+rainbow', function()
  c.lua('_T.reset()')
  c.need('vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil', 'Treesitter colours Lua')
  run_contracts {
    { 'move-function-next', ']m',   '_T.row() == 2', '_T.go(1)' },
    { nil,                  ']m',   '_T.row() == 8' },
    { 'move-function-prev', '[m',   '_T.row() == 2' },
    { 'edit-swap-arg',      ' a',   "_T.line(2):find('beta, alpha', 1, true) ~= nil", '_T.go(2, 18)' },
    { nil,                  ' A',   "_T.line(2):find('alpha, beta', 1, true) ~= nil" },
    { { 'edit-change-arg', 'grammar-object-ia' }, 'ciaX<Esc>', "_T.line(2):find('(X, beta)', 1, true) ~= nil", '_T.go(2, 18)' },
    { { 'edit-delete-function', 'grammar-object-af' }, 'daf', "not _T.text():find('M.first', 1, true)", 'vim.cmd("undo"); _T.go(3, 2)' },
    { 'edit-select-grow',   '<CR>', "vim.fn.mode() == 'v'", 'vim.cmd("undo"); _T.go(2, 18)' },
    { nil,                  '<CR>', '_T.sel_w() > _G._w0', '_G._w0 = _T.sel_w()' },
    { 'edit-select-shrink', '<BS>', '_T.sel_w() == _G._w0' },
    { 'edit-select-grow-ctrl', '<C-Space>', "vim.fn.mode() == 'v'", 'vim.cmd("normal! \\27"); _T.go(2, 18)' },
  }
  c.input('<Esc>')

  local err = c.lua([[
    local tf, cs = ...
    local nb = vim.api.nvim_create_buf(false, true); vim.bo[nb].buftype, vim.bo[nb].filetype = 'nofile', 'lua'
    for _, m in ipairs(vim.api.nvim_buf_get_keymap(nb, 'n')) do if m.lhs == '<CR>' then return 'CR nofile' end end
    vim.api.nvim_buf_delete(nb, { force = true })
    -- Normal buffer (buftype == '') with markdown filetype tests the prose scope filter directly.
    local sf, mb = Snacks.config.indent.scope.filter, vim.api.nvim_create_buf(true, false)
    vim.bo[mb].filetype = 'markdown'; if sf(mb) or not sf(0) then return 'indent scope' end; vim.api.nvim_buf_delete(mb, { force = true })
    vim.cmd('edit ' .. tf)
    if vim.bo.filetype ~= 'terraform' or vim.treesitter.language.get_lang('terraform') ~= 'hcl' then return 'tf/hcl' end
    vim.v.errmsg = ''; vim.cmd('help linebreak'); vim.cmd.redraw(); if vim.v.errmsg ~= '' then return vim.v.errmsg end; vim.cmd('bwipeout!')
    for _, l in ipairs { 'vim', 'c_sharp' } do if vim.treesitter.language.add(l) then local g, e = pcall(vim.treesitter.query.get, l, 'rainbow-delimiters'); if not g then return l .. ':' .. tostring(e) end end end
    vim.cmd('edit ' .. cs); vim.cmd.redraw(); if vim.v.errmsg ~= '' then return vim.v.errmsg end
    vim.api.nvim_exec_autocmds('User', { pattern = 'TSUpdate' })
    if require('nvim-treesitter.parsers').mermaid.install_info.url ~= 'https://github.com/grammar-grove/tree-sitter-mermaid' then return 'mermaid fork' end
    if vim.treesitter.language.add('mermaid') and vim.treesitter.get_string_parser('flowchart LR\n  a -->|"q"| b\n', 'mermaid'):parse()[1]:root():has_error() then return 'mermaid err' end
    return ''
  ]], shop .. '/src/a.tf', shop .. '/src/a.cs')
  ok(err == '', err)

  c.lua('vim.cmd("edit " .. ...)', shop .. '/src/demo.clj')
  c.need("not vim.tbl_isempty(vim.fn.maparg('>)', 'n', false, true)) and not vim.tbl_isempty(vim.fn.maparg('\\\\lv', 'n', false, true))", 'Clojure keys')
  ok(c.lua("return vim.g['conjure#client#clojure#nrepl#connection#auto_repl#enabled']") == false, 'auto_repl')
  run_contracts {
    { 'clj-slurp', '>)',    "_T.line(2) == '(+ 1 2)'", '_T.go(2, 1)' },
    { 'clj-barf',  '<LT>)', "_T.line(2) == '(+ 1) 2'" },
    { 'clj-log',   '\\lv',  "_T.has_buf('conjure-log-')" },
  }
end)

case('git-diff+blink+format+lsp', function()
  c.lua('_T.reset()')
  -- A real server answers when it has read the project, and each answer rebuilds the completion menu.
  local lerr = c.lua([[
    local servers = { 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }
    for _, n in ipairs(servers) do if not vim.lsp.is_enabled(n) then return n end end
    if vim.lsp.semantic_tokens.is_enabled() then return 'semtok' end
    vim.lsp.enable(servers, false); vim.lsp.stop_client(vim.lsp.get_clients(), true)
    return ''
  ]])
  ok(lerr == '', 'LSP: ' .. lerr)
  c.need('#vim.lsp.get_clients() == 0', 'real language servers stopped')
  c.lua("vim.api.nvim_buf_set_lines(0,2,3,false,{'  local xylophone_alpha = alpha + 1'}); vim.api.nvim_buf_set_lines(0,8,9,false,{'  return x * y + 1'})")
  c.need('MiniDiff.get_buf_data(0) ~= nil and MiniDiff.get_buf_data(0).summary.n_ranges == 2', 'mini.diff marks 2 changed places')
  run_contracts {
    { 'git-next',    ']h',   '_T.row() == 3', '_T.go(1)' },
    { 'git-last',    ']H',   '_T.row() == 9' },
    { 'git-prev',    '[h',   '_T.row() == 3' },
    { nil,           ']H',   '_T.row() == 9' },
    { 'git-first',   '[H',   '_T.row() == 3' },
    { 'git-overlay', ' go',  'MiniDiff.get_buf_data(0).overlay == true' },
    { nil,           ' go',  'MiniDiff.get_buf_data(0).overlay == false' },
    { 'git-reset',   'gHgh', "_T.line(9) == '  return x * y'", '_T.go(9)' },
    { 'git-stage',   'ghgh', 'MiniDiff.get_buf_data(0).summary.n_ranges == 0', '_T.go(3)' },
  }
  ok(git(shop, 'diff', '--cached'):find('alpha %+ 1') ~= nil, 'staged')
  git(shop, 'reset', '-q', 'HEAD', '--', 'src/a.lua'); c.lua('_T.reset()')

  track({ 'code-accept', 'code-next-item', 'code-close-menu', 'code-signature', 'code-format', 'code-definition' }, ' cf')
  c.input('i<Esc>')
  c.need("(function() vim.api.nvim_exec_autocmds('InsertEnter',{}); return not vim.tbl_isempty(vim.fn.maparg('<C-y>','i',false,true)) end)()", 'blink loaded')
  c.lua('_T.go(11)')
  press('o', "vim.fn.mode() == 'i'", 'blink open 1')
  press('xylophone_', "require('blink.cmp').is_visible() and #require('blink.cmp.completion.list').items >= 2", 'blink menu')
  press('<CR>', "not require('blink.cmp').is_visible() and _T.line(12):find('xylophone_', 1, true) ~= nil and vim.trim(_T.line(12)) ~= 'xylophone_'", 'blink CR')
  press('<Esc>', "vim.fn.mode() == 'n'", 'blink esc 1')
  press('o', "vim.fn.mode() == 'i'", 'blink open 2')
  press('xylophone_', "require('blink.cmp').is_visible()", 'blink reopen')
  press('<C-n>', "require('blink.cmp.completion.list').selected_item_idx == 2 or not require('blink.cmp').is_visible()", 'blink C-n')
  press('<C-y>', "not require('blink.cmp').is_visible() and _T.line(13):find('xylophone_', 1, true) ~= nil and vim.trim(_T.line(13)) ~= 'xylophone_'", 'blink C-y')
  press('<Esc>', "vim.fn.mode() == 'n'", 'blink esc 2')
  press('o', "vim.fn.mode() == 'i'", 'blink open 3')
  press('xylophone_', "require('blink.cmp').is_visible()", 'blink reopen 2')
  local n0 = c.lua('return vim.api.nvim_buf_line_count(0)')
  press('<C-e>', "not require('blink.cmp').is_visible()", 'blink C-e')
  press('<CR>', ('vim.api.nvim_buf_line_count(0) > %d'):format(n0), 'blink CR newline')
  c.input('<Esc>')
  local prose = c.lua([[
    vim.cmd('enew'); vim.bo.filetype = 'markdown'
    local ids = require('blink.cmp.sources.lib').get_enabled_provider_ids('default')
    vim.cmd('bwipeout!'); return table.concat(ids, ' ')
  ]])
  ok(prose == 'path', 'Markdown completes paths only, not words: ' .. prose)

  if fn.executable('stylua') == 1 then
    local f = shop .. '/src/fmt.lua'; fn.writefile({ 'local   z=1' }, f); c.lua('vim.cmd("edit " .. ...)', f)
    press(' cf', "_T.line(1) == 'local z = 1'", 'cf')
    c.lua("vim.api.nvim_buf_set_lines(0,0,1,false,{'local   z=2'}); vim.cmd('write')")
    c.need("_T.line(1) == 'local z = 2'", 'format on save')
    c.lua("vim.b.disable_autoformat=true; vim.api.nvim_buf_set_lines(0,0,1,false,{'local   z=3'}); vim.cmd('write')")
    ok(c.lua("return _T.line(1) == 'local   z=3'"), 'disable_autoformat')
    fn.delete(f)
  else print('SKIP: format-on-save (stylua missing)') end

  c.lua('_T.reset(); Snacks.picker.lsp_definitions = function() _G._gd = true end')
  c.lua(MOCK, { definitionProvider = true })
  c.need("vim.fn.maparg('gd', 'n', false, true).buffer == 1", 'gd is mapped when a server attaches')
  press('gd', '_G._gd == true', 'gd asks the server')
end)

case('themes', function()
  local res = c.lua([[
    local function lin(c) local f=function(v) return v<=0.04045 and v/12.92 or ((v+0.055)/1.055)^2.4 end return f(bit.rshift(c,16)/255),f(bit.band(bit.rshift(c,8),255)/255),f(bit.band(c,255)/255) end
    local function cr(a,b) local L=function(x) local r,g,bl=lin(x) return 0.2126*r+0.7152*g+0.0722*bl end local la,lb=L(a),L(b) return la>lb and (la+0.05)/(lb+0.05) or (lb+0.05)/(la+0.05) end
    local function dist(a,b)
      local lab=function(x) local r,g,bl=lin(x) local l,m,s=(0.4122214708*r+0.5363325363*g+0.0514459929*bl)^(1/3),(0.2119034982*r+0.6806995451*g+0.1073969566*bl)^(1/3),(0.0883024619*r+0.2817188376*g+0.6299787005*bl)^(1/3) return 0.2104542553*l+0.7936177850*m-0.0040720468*s,1.9779984951*l-2.4285922050*m+0.4505937099*s,0.0259040371*l+0.7827717662*m-0.8086757660*s end
      local l1,a1,b1=lab(a); local l2,a2,b2=lab(b); return math.sqrt((l1-l2)^2+(a1-a2)^2+(b1-b2)^2)
    end
    local TEXT = vim.split('Normal Comment Keyword @keyword.conditional @keyword.import @keyword.modifier Function Type String Number Boolean @constant.builtin Constant @variable @property @variable.parameter @variable.builtin @module Operator @punctuation.bracket @punctuation.delimiter @punctuation.special @tag @tag.attribute @attribute @string.regexp @markup.heading @markup.strong @markup.quote.markdown SnacksPickerDir DiagnosticError DiagnosticWarn DiagnosticInfo DiagnosticHint', ' ')
    local BEHIND = { Normal=4.5, NormalFloat=4.5, CursorLine=3.8, Visual=3.0, DiffAdd=3.0, DiffChange=3.0, DiffDelete=3.0, DiffText=3.0 }
    local OWN = vim.split('TabLineFill TabLine Search CurSearch PmenuSel StatusLine MiniStatuslineFilename MiniStatuslineDevinfo MiniDiffOverDelete MiniDiffOverContext MiniDiffOverChange MiniStatuslineModeNormal MiniStatuslineModeInsert MiniStatuslineModeVisual MiniStatuslineModeReplace MiniStatuslineModeCommand MiniStatuslineModeOther', ' ')
    local FILLS = { Search=3.0, CurSearch=4.5, Visual=1.4, CursorLine=1.12 }
    local MENU = { BlinkCmpLabel='BlinkCmpMenu', BlinkCmpLabelMatch='BlinkCmpMenu', BlinkCmpLabelDetails='BlinkCmpMenu', BlinkCmpMenuSelection='BlinkCmpMenuSelection', BlinkCmpDoc='BlinkCmpDoc' }
    local BORDERS, SIGNS, RAINBOW = {'BlinkCmpMenuBorder','BlinkCmpDocBorder','BlinkCmpDocSeparator','FloatBorder'}, {'MiniDiffSignAdd','MiniDiffSignChange','MiniDiffSignDelete'}, {'RainbowDelimiterBlue','RainbowDelimiterRed','RainbowDelimiterOrange','RainbowDelimiterGreen'}
    local fails = {}
    for _, name in ipairs { 'celestial', 'mayukai', 'velvet' } do
      vim.v.errmsg = ''; vim.cmd.colorscheme(name)
      if vim.v.errmsg ~= '' then table.insert(fails, name .. ':load') end
      local hl = function(g) return vim.api.nvim_get_hl(0, { name = g, link = false }) end
      -- Oil's git marks use the colours of the diff bars: green is new, blue is changed, red is gone.
      for status, sign in pairs { Added = 'MiniDiffSignAdd', Modified = 'MiniDiffSignChange', Deleted = 'MiniDiffSignDelete' } do
        for _, column in ipairs { 'Index', 'WorkingTree' } do
          local mark = 'OilGitStatus' .. column .. status
          if hl(mark).fg ~= hl(sign).fg then table.insert(fails, name .. ':' .. mark) end
        end
      end
      local base = hl('Normal'); local fg, bg = function(g) return hl(g).fg or base.fg end, function(g) return hl(g).bg or base.bg end
      local chk = function(w, v, m) if v < m then table.insert(fails, ('%s:%s %.2f<%.2f'):format(name, w, v, m)) end end
      for fl, m in pairs(BEHIND) do for _, t in ipairs(TEXT) do chk(t .. '/' .. fl, cr(fg(t), bg(fl)), m) end end
      for _, g in ipairs(OWN) do chk(g, cr(fg(g), bg(g)), 4.5) end
      for g, m in pairs(FILLS) do chk(g, cr(bg(g), bg('Normal')), m) end
      local wb = cr(fg('WinBar'), bg('Normal')); chk('WinBar', wb, 1.2); chk('WBf', 1.6 / wb, 1.0)
      for g, bk in pairs(MENU) do chk(g, cr(fg(g), bg(bk)), 4.5) end
      local mc = cr(fg('BlinkCmpLabel'), bg('BlinkCmpMenu'))
      for _, g in ipairs(BORDERS) do local bv = cr(fg(g), bg(g)); chk(g, bv, 1.2); chk(g .. 'q', mc / bv, 1.5) end
      chk('S/V', cr(fg('Search'), bg('Visual')), 4.5)
      for i, a in ipairs(SIGNS) do chk(a, cr(fg(a), bg('Normal')), 3.0); for j = i + 1, #SIGNS do chk(a .. j, dist(fg(a), fg(SIGNS[j])), 0.1) end; chk(a .. 'S', dist(fg(a), fg('SnacksIndentScope')), 0.1) end
      for i, a in ipairs(RAINBOW) do chk(a, cr(fg(a), bg('CursorLine')), 3.8); for j = i + 1, #RAINBOW do chk(a .. j, dist(fg(a), fg(RAINBOW[j])), 0.1) end; chk(a .. 'F', dist(fg(a), fg('Function')), 0.1); chk(a .. 'S', dist(fg(a), fg('SnacksIndentScope')), 0.1) end
    end
    vim.cmd.colorscheme('celestial'); return table.concat(fails, '\n')
  ]])
  ok(res == '', res)
end)

-- A second repository, for what depends on another project, on the next start, or on the keys inside a list.
local later, other, loose = tmp .. '/orders', tmp .. '/billing', tmp .. '/loose'
local function write(path, lines) fn.mkdir(vim.fs.dirname(path), 'p'); fn.writefile(lines, path) end
local code = {}
for i = 1, 12 do code[i] = ('local line%d = %d'):format(i, i) end
local long = {}
for i = 1, 200 do long[i] = 'row ' .. i end
write(later .. '/.gitignore', { '*.log' })
for name, lines in pairs {
  ['README.md'] = { '# Orders' }, ['src/a.lua'] = { 'return 1' }, ['src/z.lua'] = { 'return 26' }, ['src/long.txt'] = long,
  ['src/signs.lua'] = code, ['src/mod.lua'] = { 'return 1' }, ['src/staged.lua'] = { 'return 1' },
  ['src/t.py'] = { 'class A:', '    def one(self, x, y):', '        return x', '', '    def two(self):', '        return 2', '', '', 'class B:', '    pass' },
  ['deep/d1/d2/d3/d4/d5/d6/f6.txt'] = { '6' }, ['deep/d1/d2/d3/d4/d5/f5.txt'] = { '5' },
} do write(later .. '/' .. name, lines) end
write(other .. '/README.md', { '# Billing' }); write(loose .. '/README.md', { '# Loose' })
for _, repo in ipairs { later, other } do git(repo, 'init', '-q', '-b', 'main'); git(repo, 'add', '.'); git(repo, 'commit', '-q', '-m', 'init') end

case('keys-inside-lists', function()
  local k = child_new { cwd = later, args = { later .. '/src/a.lua' } }
  local function key(keys, expr, msg) press(keys, expr, msg, k) end
  -- J and K scroll the preview, from the search box and from the list.
  local top = "(function() local p = Snacks.picker.get()[1]; return p and p.preview.win:valid() and vim.fn.line('w0', p.preview.win.win) end)()"
  key('  ', '#Snacks.picker.get() == 1', 'files')
  k.input('long')
  k.need(top .. ' == 1 and vim.api.nvim_buf_line_count(Snacks.picker.get()[1].preview.win.buf) == 200', 'preview of the long file')
  key('<Esc>', "vim.fn.mode() == 'n'", 'normal mode in the search box')
  key('J', top .. ' > 1', 'J scrolls the preview down')
  key('K', top .. ' == 1', 'K scrolls the preview up')
  k.lua('vim.api.nvim_set_current_win(Snacks.picker.get()[1].list.win.win)')
  key('J', top .. ' > 1', 'J in the list')
  key('K', top .. ' == 1', 'K in the list')
  k.lua('Snacks.picker.get()[1]:close()')
  k.need('#Snacks.picker.get() == 0', 'files closed')
  -- d in the list of open files closes one of them.
  k.lua("vim.cmd('edit ' .. ... .. '/src/z.lua')", later)
  key(' ,', "#Snacks.picker.get() == 1 and #Snacks.picker.get()[1]:items() == 2 and vim.fn.mode() == 'n'", 'open files')
  key('d', '#vim.fn.getbufinfo({ buflisted = 1 }) == 1 and #Snacks.picker.get() == 1', 'd closes a file and keeps the list')
  k.lua('Snacks.picker.get()[1]:close()')
  k.need('#Snacks.picker.get() == 0', 'open files closed')
  -- L in the tree opens a folder and four levels below it.
  local names = "(function() local s = {}; for _, i in ipairs(Snacks.picker.get()[1]:items()) do s[vim.fs.basename(i.file)] = true end; return s end)()"
  key(' e', "#Snacks.picker.get() == 1 and vim.bo.filetype == 'snacks_picker_list' and " .. names .. '.deep == true', 'tree')
  local at = "(function() local p = Snacks.picker.get()[1]; for i, it in ipairs(p:items()) do if vim.fs.basename(it.file) == '%s' then p.list:view(i); return p:current() == it end end end)()"
  k.need(at:format('deep'), 'cursor on the folder deep')
  key('l', names .. '.d1 == true', 'deep opens')
  k.need(at:format('d1'), 'cursor on the folder d1')
  key('L', names .. "['f5.txt'] == true", 'L opens four levels below')
  ok(k.lua('return ' .. names .. "['f6.txt'] == nil"), 'L stops after four levels')
  k.lua('Snacks.picker.get()[1]:close()')
  -- The window keys stay until Esc, so < repeats without Ctrl-w.
  k.lua("vim.cmd('only | vsplit')")
  local width = k.lua('return vim.api.nvim_win_get_width(0)')
  key('<C-w><Space>', "(function() for _, w in ipairs(vim.api.nvim_list_wins()) do if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'wk' then return true end end return false end)()", 'window keys')
  -- which-key reads one key, runs it, and starts to wait again. A key typed between the two goes to Neovim alone.
  local started = k.lua("return require('which-key.state').state.started")
  for n = 1, 3 do
    key('<LT>', ('vim.api.nvim_win_get_width(0) == %d'):format(width - n), '< again, without Ctrl-w')
    local again = ("(require('which-key.state').state or {}).started ~= nil and require('which-key.state').state.started ~= %.0f"):format(started)
    k.need(again, 'which-key waits for the next key')
    started = k.lua("return require('which-key.state').state.started")
  end
  key('<Esc>', "require('which-key.state').state == nil", 'Esc ends the window keys')
  -- The other Treesitter keys, on classes and methods.
  k.lua("vim.cmd('only | edit ' .. ... .. '/src/t.py')", later)
  k.need("vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil and vim.fn.maparg(']M', 'n') ~= ''", 'Python Treesitter')
  for _, m in ipairs { { ']]', 1, 9 }, { '[[', 9, 1 }, { ']M', 2, 3 }, { '[M', 6, 3 }, { '][', 1, 6 }, { '[]', 9, 6 } } do
    k.lua('vim.api.nvim_win_set_cursor(0, { ..., 0 })', m[2])
    key(m[1], ('vim.api.nvim_win_get_cursor(0)[1] == %d'):format(m[3]), m[1])
  end
  for _, o in ipairs { { 'af', 2, 3 }, { 'if', 3, 3 }, { 'ac', 1, 6 }, { 'ic', 2, 6 } } do
    k.lua('vim.api.nvim_win_set_cursor(0, { 3, 8 })')
    key('v' .. o[1] .. '<Esc>', ("vim.fn.mode() == 'n' and vim.fn.line(\"'<\") == %d and vim.fn.line(\"'>\") == %d"):format(o[2], o[3]), 'v' .. o[1])
  end
  k.lua('vim.api.nvim_win_set_cursor(0, { 2, 18 })')
  key('daa', "vim.api.nvim_get_current_line() == '    def one(self, y):'", 'daa takes the comma too')
  k.lua("vim.cmd('silent undo'); vim.api.nvim_win_set_cursor(0, { 3, 8 })")
  local span = "math.abs(vim.fn.line('.') - vim.fn.line('v')) * 1000 + math.abs(vim.fn.col('.') - vim.fn.col('v'))"
  key('<C-Space>', "vim.fn.mode() == 'v'", 'Ctrl-Space selects')
  local first = k.lua('return ' .. span)
  key('<C-Space>', span .. ' > ' .. first, 'Ctrl-Space grows')
  k.input('<Esc>')
  k.stop()
end)

case('lazygit+repository', function()
  -- Started above the repositories. The stand-in writes down where it starts and with which settings, then waits for Enter.
  local bin, seen = tmp .. '/lgbin', tmp .. '/lazygit-seen'
  write(bin .. '/lazygit', {
    '#!/bin/sh', 'if [ "$1" = -cd ]; then echo /nonexistent; exit; fi',
    'cat "$LG_CONFIG_FILE" > "$SEEN.new"; pwd >> "$SEEN.new"; mv "$SEEN.new" "$SEEN"; read -r _',
  })
  assert(uv.fs_chmod(bin .. '/lazygit', 493))
  local k = child_new { cwd = notes, env = { PATH = bin .. ':' .. vim.env.PATH, SEEN = seen } }
  track('git-lazygit', ' gg')
  press(' gg', "vim.fn.execute('messages'):find('No git repository here', 1, true) ~= nil", 'says that there is no repository', k)
  ok(not k.lua('return _G.Snacks and #Snacks.terminal.list() > 0') and not uv.fs_stat(seen), 'lazygit started outside a repository')

  for _, place in ipairs { shop .. '/src/a.lua', 'oil://' .. shop .. '/src/' } do
    k.lua("vim.cmd('silent edit! ' .. ...)", place)
    k.need(("vim.api.nvim_buf_get_name(0) == %q"):format(place), 'opened ' .. place)
    press(' gg', ('vim.uv.fs_stat(%q) ~= nil'):format(seen), 'lazygit starts from ' .. place, k)
    local got = fn.readfile(seen)
    ok(got[#got] == shop, ('from %s it opened %s'):format(place, got[#got]))
    local settings = table.concat(got, '\n')
    ok(settings:find 'autoFetch: false' and settings:find 'autoForwardBranches: "none"' and settings:find 'method: "never"', 'settings: ' .. settings)
    fn.delete(seen)
    k.input('<CR>')
    k.need(('vim.api.nvim_buf_get_name(0) == %q'):format(place), 'back after lazygit closes')
    press(' e', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(shop), 'tree from ' .. place, k)
    k.lua('Snacks.picker.get()[1]:close()')
    k.need('#Snacks.picker.get() == 0', 'tree closed')
  end
  k.stop()
end)

-- The history that the five Git lists show:
--   "add both"    creates one.lua and two.lua
--   "change one"  changes line 2 of one.lua
--   "change two"  changes two.lua
-- Then line 2 of one.lua is edited and new.lua is created, and neither is committed.
case('git-lists', function()
  local repo = tmp .. '/history'
  local one, two = repo .. '/src/one.lua', repo .. '/src/two.lua'
  local function commit(message) git(repo, 'add', '.'); git(repo, 'commit', '-q', '-m', message) end
  write(one, { 'local a = 1', 'local b = 2' }); write(two, { 'return 2' })
  git(repo, 'init', '-q', '-b', 'main'); commit 'add both'
  write(one, { 'local a = 1', 'local b = 3' }); commit 'change one'
  write(two, { 'return 3' }); commit 'change two'
  write(one, { 'local a = 1', 'local b = 4' }); write(repo .. '/src/new.lua', { 'return 0' })

  local k = child_new { cwd = notes } -- Neovim starts in another folder, as it does in my terminal
  track({ 'git-log-file', 'git-log-line', 'git-log', 'git-diff', 'git-status' })
  for _, key in ipairs { ' gf', ' gL', ' gl', ' gd', ' gs' } do track({}, key) end

  -- What I can read in the list on the screen. The preview beside it does not count.
  k.lua [[
    function _G.list_text()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].filetype == 'snacks_picker_list' then return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n') end
      end
      return ''
    end
    function _G.list_shows(words)
      local text = _G.list_text()
      return vim.iter(words):all(function(word) return text:find(word, 1, true) ~= nil end)
    end
  ]]
  local everything = { 'add both', 'change one', 'change two', 'one.lua', 'two.lua', 'new.lua' }
  local function shows(key, place, wanted)
    press(key, ('list_shows(%s)'):format(vim.inspect(wanted)), 'from ' .. place, k)
    local text = k.lua 'return list_text()'
    for _, word in ipairs(everything) do
      ok(vim.list_contains(wanted, word) or not text:find(word, 1, true), ('%s from %s also shows "%s":\n%s'):format(key, place, word, text))
    end
    k.input '<Esc><Esc>'
    k.need("list_text() == ''", 'list closed')
  end
  local function refuses(key, place, reason)
    k.lua 'vim.cmd("messages clear")'
    press(key, ("vim.fn.execute('messages'):find(%q, 1, true) ~= nil"):format(reason), 'from ' .. place, k)
    ok(k.lua 'return list_text()' == '', key .. ' opened a list from ' .. place)
  end
  local function go(name) k.lua('vim.cmd("silent edit! " .. ...)', name); k.need(('vim.api.nvim_buf_get_name(0) == %q'):format(name), 'opened ' .. name) end

  for _, key in ipairs { ' gf', ' gL', ' gl', ' gd', ' gs' } do refuses(key, 'outside a repository', 'No git repository here') end

  go(one); k.lua 'vim.api.nvim_win_set_cursor(0, { 2, 0 })'
  shows(' gl', 'one.lua', { 'add both', 'change one', 'change two' })
  shows(' gf', 'one.lua', { 'add both', 'change one' })
  shows(' gL', 'line 2', { 'add both', 'change one' })
  shows(' gd', 'one.lua', { 'one.lua' })
  shows(' gs', 'one.lua', { 'one.lua', 'new.lua' })
  k.lua 'vim.api.nvim_win_set_cursor(0, { 1, 0 })'
  shows(' gL', 'line 1', { 'add both' })

  go('oil://' .. repo .. '/src/')
  shows(' gl', 'a folder', { 'add both', 'change one', 'change two' })
  shows(' gs', 'a folder', { 'one.lua', 'new.lua' })
  for _, key in ipairs { ' gf', ' gL' } do refuses(key, 'a folder', 'This window has no file') end
  k.stop()
end)

case('on-its-own', function()
  -- Stand-in formatters that add their own name, so the text shows which ones ran on save.
  local bin = tmp .. '/bin'
  for _, name in ipairs { 'stylua', 'cljfmt', 'terraform', 'biome', 'oxfmt', 'prettier', 'isort', 'black', 'shfmt' } do
    write(bin .. '/' .. name, { '#!/bin/sh', 'cat', 'echo ' .. name })
    assert(uv.fs_chmod(bin .. '/' .. name, 493))
  end
  local p = tmp .. '/projects'
  write(p .. '/biome/biome.json', { '{}' }); write(p .. '/oxfmt/.oxfmtrc.json', { '{}' })
  write(p .. '/prettier/.prettierrc', { '{}' }); write(p .. '/vite/vite.config.ts', { '' })
  local k = child_new { cwd = later, env = { PATH = bin .. ':' .. vim.env.PATH } }
  k.lua("vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false)")
  local save = [[vim.cmd('silent edit ' .. ...); vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'x' }); vim.cmd('silent write!')
    return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), ' ')]]
  for _, f in ipairs {
    { 'biome/x.ts', 'x biome' }, { 'oxfmt/x.ts', 'x oxfmt' }, { 'prettier/x.ts', 'x prettier' }, { 'vite/x.ts', 'x' },
    { 'x.lua', 'x stylua' }, { 'x.clj', 'x cljfmt' }, { 'x.tf', 'x terraform' }, { 'x.hcl', 'x terraform' },
    { 'x.py', 'x isort black' }, { 'x.sh', 'x shfmt' }, { 'x.md', 'x prettier' },
  } do
    local got = k.lua(save, p .. '/' .. f[1])
    ok(got == f[2], ('saving %s gave %q, not %q'):format(f[1], got, f[2]))
  end
  k.lua('vim.g.disable_autoformat = true')
  ok(k.lua(save, p .. '/x.lua') == 'x', 'vim.g.disable_autoformat')
  press(' cf', "vim.fn.execute('messages'):find('Formatted', 1, true) ~= nil", 'cf says so', k)
  write(p .. '/empty.tf', {})
  k.lua("vim.cmd('silent edit ' .. ...)", p .. '/empty.tf')
  ok(k.lua('return vim.bo.filetype') == 'terraform', 'an empty .tf file is Terraform')

  -- The sign column marks changed, added and removed lines, and the number column keeps its gap.
  k.lua("vim.g.disable_autoformat = true; vim.cmd('silent edit ' .. ... .. '/src/signs.lua')", later)
  k.need("MiniDiff.get_buf_data(0) ~= nil and MiniDiff.get_buf_data(0).ref_text ~= nil", 'mini.diff read the index')
  k.lua("vim.api.nvim_buf_set_lines(0, 1, 2, false, { 'local two = 2' }); vim.api.nvim_buf_set_lines(0, 6, 7, false, {}); vim.api.nvim_buf_set_lines(0, -1, -1, false, { 'return 1' })")
  k.need("MiniDiff.get_buf_data(0).summary.n_ranges == 3", 'mini.diff sees 3 places')
  local function line(n) return k.row(k.lua('return vim.fn.screenpos(0, ..., 1).row', n)).text end
  ok(vim.startswith(line(2), '▎') and vim.startswith(line(12), '▎'), 'bar beside changed and added lines: ' .. line(2))
  ok(vim.startswith(line(6), '▁') or vim.startswith(line(7), '▁'), 'mark where a line was removed')
  ok(line(3):find('%d    local line3'), 'gap after the line number: ' .. line(3))

  -- Oil shows the Git state of each file in two columns: staged, then not staged.
  write(later .. '/src/mod.lua', { 'return 2' }); write(later .. '/src/staged.lua', { 'return 2' }); git(later, 'add', 'src/staged.lua')
  write(later .. '/src/new.lua', { 'return 3' }); write(later .. '/src/skip.log', { 'x' })
  k.lua("vim.cmd('silent edit! ' .. ... .. '/src/a.lua')", later)
  press('-', "vim.bo.filetype == 'oil' and (function() vim.cmd.redraw(); for r = 1, vim.o.lines do local t = ''; for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(r, col) end; if t:find('??', 1, true) or t:find('? ?', 1, true) then return true end end end)() == true", 'Oil marks an untracked file', k)
  local function mark(name)
    local at = k.lua("local w = vim.api.nvim_win_get_position(0); for i, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do if l:find(..., 1, true) then return { vim.fn.screenpos(0, i, 1).row, w[2] } end end", name)
    ok(at ~= vim.NIL and at, name .. ' is not listed')
    local text = k.row(at[1]).text
    local first = text:find('[M?!]')
    return first and first < text:find(name, 1, true) and first, text
  end
  local staged, unstaged = mark('staged.lua'), mark('mod.lua')
  ok(staged and unstaged and staged < unstaged, 'staged mark left of the unstaged one')
  ok(mark('new.lua'), 'untracked mark')
  ok(not mark('skip.log'), 'an ignored file has no mark')
  press(' bd', 'vim.bo.filetype ~= "oil"', 'Oil closed', k)

  -- The tree opens at the repository of the file, wherever Neovim started. <Space>E keeps to the folder of the start.
  k.lua("vim.cmd('silent edit! ' .. ... .. '/README.md')", other)
  press(' e', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(other), 'tree of the other repository', k)
  k.lua('Snacks.picker.get()[1]:close()')
  press(' E', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(later), 'tree of the start folder', k)
  k.lua('Snacks.picker.get()[1]:close()')

  -- <Space>ss asks the server where one runs, and shows the variables of Clojure. Without one it reads the syntax tree.
  local source = "#Snacks.picker.get() == 1 and Snacks.picker.get()[1].opts.source == '%s'"
  k.lua("vim.cmd('silent edit ' .. ... .. '/src/t.py')", later)
  press(' ss', source:format('treesitter'), 'symbols without a server', k)
  k.lua('Snacks.picker.get()[1]:close()')
  k.need('#Snacks.picker.get() == 0', 'symbols closed')
  write(later .. '/demo.clj', { '(def price 1)' })
  k.lua("vim.cmd('silent edit ' .. ... .. '/demo.clj')", later)
  local at = { start = { line = 0, character = 0 }, ['end'] = { line = 0, character = 13 } }
  k.lua(MOCK, { documentSymbolProvider = true }, { ['textDocument/documentSymbol'] = { { name = 'price', kind = 13, range = at, selectionRange = at } } })
  k.need("#vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/documentSymbol' }) == 1", 'the server attached')
  press(' ss', source:format('lsp_symbols') .. " and vim.iter(Snacks.picker.get()[1]:items()):any(function(i) return i.name == 'price' end)", 'symbols from the server, with variables', k)
  k.lua('Snacks.picker.get()[1]:close()')
  k.stop()

  -- Saving a theme file repaints the running Neovim.
  local copy = tmp .. '/themed'
  ok(vim.system({ 'cp', '-R', cfg, copy }):wait().code == 0, 'copy the config')
  local t = child_new { config = copy, cwd = later }
  t.need("vim.g.colors_name ~= nil", 'a theme')
  local old = t.lua("return ('#%06X'):format(vim.api.nvim_get_hl(0, { name = 'Normal' }).bg)")
  t.lua([[
    local file, old = ...
    vim.cmd('silent edit ' .. vim.uv.fs_realpath(file))
    for i, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
      local s, e = l:upper():find(old, 1, true)
      if s then vim.api.nvim_buf_set_lines(0, i - 1, i, false, { l:sub(1, s - 1) .. '#123456' .. l:sub(e + 1) }) end
    end
    vim.cmd('silent write')
  ]], copy .. '/lua/themes/celestial.lua', old) -- the theme of a first start
  t.need("vim.api.nvim_get_hl(0, { name = 'Normal' }).bg == 0x123456", 'the saved colour shows')
  t.stop()

  -- When blink.cmp cannot download its matcher, one short line says so and completion still works.
  local b = child_new { cwd = later, args = { '--cmd', "lua package.preload['blink.cmp.fuzzy.download'] = function() return { ensure_downloaded = function(done) done(nil, 'lua') end } end", later .. '/src/signs.lua' } }
  b.input('Goloc')
  b.need("vim.fn.execute('messages'):find('completion is slower', 1, true) ~= nil and require('blink.cmp').is_visible()", 'the warning, and a menu')
  b.stop()
end)

case('next-start', function()
  track('file-session', ' qs'); track({}, ' tt'); track({}, ' tn')
  local state, data = tmp .. '/kept', own_data()
  local function start(...) return child_new { cwd = later, state = state, data = data, args = { ... } } end
  local bg = "vim.api.nvim_get_hl(0, { name = 'Normal' }).bg"
  local a = start(later .. '/src/a.lua')
  a.need('vim.g.colors_name ~= nil', 'a theme')
  local first = a.lua('return ' .. bg)
  -- <Space>tn goes through all four themes and back.
  local seen = { [first] = true }
  for i = 1, 4 do
    local before = a.lua('return ' .. bg)
    press(' tn', bg .. ' ~= ' .. before, '<Space>tn ' .. i, a)
    seen[a.lua('return ' .. bg)] = true
  end
  ok(a.lua('return ' .. bg) == first and vim.tbl_count(seen) == 4, 'four themes in a circle')
  press(' tn', bg .. ' ~= ' .. first, 'another theme', a)
  local chosen = a.lua('return ' .. bg)
  press(' tt', bg .. ' ~= ' .. chosen, 'plain Kanagawa', a)
  local plain = a.lua('return ' .. bg)
  -- What the next start needs: an edit to undo, a file opened often, and two open files. snacks.nvim counts the
  -- visits only from the first time a picker opens, so one opens first.
  press('  ', '#Snacks.picker.get() == 1 and #Snacks.picker.get()[1]:items() > 1', 'files', a)
  a.lua('Snacks.picker.get()[1]:close()')
  a.need('#Snacks.picker.get() == 0', 'files closed')
  a.lua([[
    vim.api.nvim_buf_set_lines(0, 0, 1, false, { 'return 100' }); vim.cmd('silent write')
    for _ = 1, 4 do vim.cmd('silent edit src/z.lua'); vim.cmd('silent edit src/a.lua') end
  ]])
  a.stop()
  local b = start()
  b.need(bg .. ' == ' .. plain, 'the theme of the last start')
  press(' tt', bg .. ' == ' .. chosen, '<Space>tt returns to the theme chosen before', b)
  press('  ', "#Snacks.picker.get() == 1 and ((Snacks.picker.get()[1].list:get(1) or {}).file or ''):find('src/[az]%.lua') ~= nil", 'often opened files first', b)
  b.lua('Snacks.picker.get()[1]:close()')
  b.need('#Snacks.picker.get() == 0', 'files closed')
  b.lua("vim.cmd('silent edit src/signs.lua')")
  press(' qs', "(function() local s = {}; for _, i in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do s[vim.fs.basename(i.name)] = true end; return s['a.lua'] and s['z.lua'] end)() == true", '<Space>qs after a restart', b)
  b.lua("vim.cmd('silent edit src/a.lua')")
  press('uu', "vim.api.nvim_get_current_line() == 'return 1'", 'undo from before the restart', b) -- the save adds a step
  b.lua('vim.cmd("silent edit!")')
  b.stop()
  write(later .. '/src/a.lua', { 'return 1' })
end)

case('what-each-row-shows', function()
  -- Decision record 0013: the same file looks the same wherever Neovim started.
  local function rows(cwd, file)
    local k = child_new { cwd = cwd, args = { file } }
    local top = "(function() vim.cmd.redraw(); local t = ''; for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(1, col) end; return t end)()"
    k.need(top .. ":find('" .. vim.fs.basename(file) .. "', 1, true) ~= nil", 'breadcrumb')
    k.need("vim.fs.root(0, '.git') == nil or (MiniDiff.get_buf_data(0) or {}).ref_text ~= nil", 'mini.diff read the index')
    if vim.startswith(file, later) then k.need(top:gsub('screenstring%(1,', 'screenstring(29,') .. ":find(' main ', 1, true) ~= nil", 'branch in the status bar') end
    return k, k.row(1).text, k.row(29).text
  end
  local file = later .. '/src/a.lua'
  local k1, top1, bar1 = rows(later .. '/src', file)
  local k2, top2, bar2 = rows(tmp, file)
  ok(top1 == top2 and bar1 == bar2, 'from its folder:\n' .. top1 .. '\n' .. bar1 .. '\nfrom above:\n' .. top2 .. '\n' .. bar2)
  ok(top1:find('orders.*a%.lua'), 'repository and file on top: ' .. top1)
  ok(bar1:find('src/a.lua', 1, true) and bar1:find('main', 1, true) and not bar1:find('orders', 1, true), 'path in the repository and branch: ' .. bar1)
  k1.stop()
  -- With one window the line above it names no file. With two, each names its repository and file.
  local function above(win) local at = k2.lua('local w = ...; local p = vim.api.nvim_win_get_position(w); return { p[1] + 1, p[2] + 1, vim.api.nvim_win_get_width(w) }', win); return k2.row(unpack(at)).text end
  k2.lua("vim.cmd('silent edit ' .. ... .. '/README.md')", later)
  local left = k2.lua('return vim.api.nvim_get_current_win()')
  ok(not above(left):find('README', 1, true), 'one window: ' .. above(left))
  press(' |', '#vim.api.nvim_tabpage_list_wins(0) == 2', 'split', k2)
  k2.lua("vim.cmd('silent edit ' .. ... .. '/README.md')", other)
  local right = k2.lua('return vim.api.nvim_get_current_win()')
  ok(above(left):find('orders/README.md', 1, true), 'left line: ' .. above(left))
  ok(above(right):find('billing/README.md', 1, true), 'right line: ' .. above(right))
  k2.lua('vim.cmd("tabnew")')
  ok(k2.row(1).text:find('tab 2 of 2', 1, true), 'tab count: ' .. k2.row(1).text)
  k2.stop()
  local k3, top3 = rows(tmp, loose .. '/README.md')
  ok(top3:find('loose.*README%.md'), 'folder and file outside a repository: ' .. top3)
  k3.stop()
end)

case('contract-completeness', function()
  c.lua('_T.reset()')
  local r = c.lua([[
    local kp, clj, bi, ex, ct, ctl = ...
    local rows = vim.json.decode(table.concat(vim.fn.readfile(kp), '\n'))
    local tags, ALIAS = {}, { ['i"'] = 'iquote', ['a"'] = 'aquote', ['*'] = 'star' }
    for _, l in ipairs(vim.fn.readfile(vim.env.VIMRUNTIME .. '/doc/tags')) do tags[l:match('^([^\t]+)')] = true end
    local function resolve(pat, mode)
      local mm, lhs = pat:match('^(%a):(.+)$')
      mode, lhs = mm or mode, (mm and lhs or pat):gsub('<Ctrl%-', '<C-'):gsub('<Enter>', '<CR>'):gsub('<Backspace>', '<BS>')
      if not vim.tbl_isempty(vim.fn.maparg(lhs, mode, false, true)) then return 'map' end
      local tag = lhs:gsub('^<C%-[wW]>', 'CTRL-W_'):gsub('<C%-(.)>', function(ch) return 'CTRL-' .. ch:upper() end)
      local pre = ({ i = 'i_', x = 'v_', o = '' })[mode] or ''
      for _, cand in ipairs(ALIAS[lhs] and { ALIAS[lhs] } or { pre .. tag, tag }) do if tags[cand] then return 'help' end end
    end
    local unk, unc, extra = {}, {}, {}
    for _, m in ipairs(vim.api.nvim_get_keymap('n')) do
      if m.lhs:sub(1, 1) == ' ' and not ctl[m.lhs] then table.insert(extra, '<Space>' .. m.lhs:sub(2)) end
    end
    local function scan(wc)
      for _, row in ipairs(rows) do
        if (row.lang == 'clojure') == wc then
          local is_map = false
          for _, p in ipairs(row.check or { row.keys }) do local k = resolve(p, row.mode or 'n'); if not k then table.insert(unk, row.id) elseif k == 'map' then is_map = true end end
          if is_map and not bi[row.id] and not ex[row.id] and not ct[row.id] then table.insert(unc, row.id) end
        end
      end
    end
    scan(false); vim.cmd('edit ' .. clj)
    vim.wait(3000, function() return not vim.tbl_isempty(vim.fn.maparg('\\ee', 'n', false, true)) end, 20)
    scan(true); return { unk = unk, unc = unc, extra = extra }
  ]], keys_json, shop .. '/src/demo.clj', BUILTIN, EXTERNAL, CONTRACTED, LEADER)
  ok(#r.unk == 0, 'unknown: ' .. table.concat(r.unk, ', '))
  ok(#r.unc == 0, 'uncontracted cheatsheet: ' .. table.concat(r.unc, ', '))
  ok(#r.extra == 0, 'uncontracted <Space>: ' .. table.concat(r.extra, ', '))
end)

case('install-invariants', function()
  local ts_n = c.lua("local ts=require('nvim-treesitter'); local oi,oa,n=ts.install,vim.treesitter.language.add,0; vim.treesitter.language.add=function(l) return l~='zig' and oa(l) or false end; ts.install=function() n=n+1; return {await=function() end} end; for _=1,2 do local b=vim.api.nvim_create_buf(false,true); vim.bo[b].filetype='zig'; vim.api.nvim_buf_delete(b,{force=true}) end; ts.install,vim.treesitter.language.add=oi,oa; return n")
  ok(ts_n == 1, 'F02')
  local inv, grepo = tmp .. '/inv', tmp .. '/inv/d.git'
  fn.mkdir(grepo, 'p'); fn.writefile({ 'return {}' }, grepo .. '/init.lua')
  git(grepo, 'init', '-q'); git(grepo, 'add', '.'); git(grepo, 'commit', '-q', '-m', 'i')
  local cc, id, is, cx = inv .. '/cfg', inv .. '/d', inv .. '/s', inv .. '/xc'
  vim.system({ 'cp', '-R', cfg, cc }):wait()
  fn.writefile({ "return { url = 'file://" .. grepo .. "', name = 'test-dummy', build = 'echo boom >&2; exit 1' }" }, cc .. '/lua/plugins/_test_dummy.lua')
  for _, d in ipairs { id .. '/nvim', is .. '/nvim', cx } do fn.mkdir(d, 'p') end
  assert(uv.fs_symlink(cc, cx .. '/nvim'))
  ok(vim.system({ 'cp', uv.os_uname().sysname == 'Darwin' and '-cR' or '-a', data_home .. '/nvim/lazy', id .. '/nvim/lazy' }):wait().code == 0, 'cp')
  local fr = vim.system({ vim.v.progpath, '-n', '-i', 'NONE', '--headless', '--cmd', FAKE_CLIPBOARD }, {
    env = { NVIM_INSTALL_PLUGINS = '1', XDG_CONFIG_HOME = cx, XDG_DATA_HOME = id, XDG_STATE_HOME = is, XDG_CACHE_HOME = inv .. '/c' },
  }):wait(60000)
  local lp = is .. '/nvim/plugin-install.log'
  ok(fr.code ~= 0 and uv.fs_stat(lp) and table.concat(fn.readfile(lp), '\n'):find('test-dummy', 1, true), 'F03')

  fn.delete(id .. '/nvim/lazy/test-dummy/.git/index'); fn.writefile({ 'KEEP' }, lp)
  local lkp = id .. '/nvim/plugin-install.lock'
  local lk = fn.jobstart(fn.executable('lockf') == 1 and { 'lockf', '-k', '-t', '0', lkp, 'sleep', '60' } or { 'flock', '-n', lkp, 'sleep', '60' })
  ok(lk > 0 and vim.wait(WAIT, function() return uv.fs_stat(lkp) ~= nil end, 20), 'lock')
  local c2 = child_new {
    config = cc, data = id, state = is, cwd = shop,
    args = { '--cmd', 'lua _G._n={}; local o=vim.notify; vim.notify=function(m,...) table.insert(_G._n,tostring(m)); return o(m,...) end' },
  }
  c2.input('ihello<Esc>')
  c2.need("vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == 'hello'", 'F01: typing works')
  ok(fn.jobwait({ lk }, 0)[1] == -1, 'F01: typing waited until the other installer ended')
  ok(c2.lua("local o=require('lazy.core.config').options; return o.install.missing==false and o.checker.enabled==false"), 'F01/F05')
  c2.need("(function() local a,b=false,false; for _,m in ipairs(_G._n or {}) do if m:find('Installing in the background:',1,true) then a=true end if m:find('Another Neovim is installing plugins',1,true) then b=true end end return a and b end)()", 'F05: both install notices')
  c2.stop(); fn.jobstop(lk)
  ok(uv.fs_stat(lp) and fn.readfile(lp)[1] == 'KEEP', 'F06: the other installer keeps its log')
end)

c.stop(); fn.delete(tmp, 'rf')
print(('nvim_spec: %d passed, %d failed'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
