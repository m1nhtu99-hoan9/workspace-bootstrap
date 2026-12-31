-- snacks.nvim pickers: every picker opens with its own source and settings, and the keys inside the
-- lists (J, K, d, L, the which-key repeats) work from the search box and from the list.
local h = require 'tests.nvim.helpers'
local MiniTest = require 'mini.test'

local fx, c
local function press(keys, expr, msg) h.press(c, keys, expr, msg) end

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      fx = h.fixtures()
      c = h.new_child { cwd = fx.shop, args = { fx.shop .. '/src/a.lua' } }
      h.setup_t(c, fx.shop)
    end,
    pre_case = function() c.lua '_T.reset()' end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

T['every picker opens with its own source and settings'] = function()
  -- The recent list shows other open files, so one must exist before <Space>fr runs.
  c.lua('vim.cmd("badd " .. ...)', { fx.shop .. '/src/b.lua' })
  c.lua('_T.reset(); vim.fn.chdir(...)', { fx.shop .. '/src' })
  c.input('mAjma')
  c.need("vim.fn.getpos(\"'A\")[2] > 0", 'mark A')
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
    { id = 'file-tree',     key = ' e',  src = 'explorer', cwd = fx.shop, no_git = true },
    {                       key = ' fe', src = 'explorer', cwd = fx.shop, no_git = true },
    { id = 'file-tree-cwd', key = ' E',  src = 'explorer', cwd = fx.shop .. '/src' },
    {                       key = ' fE', src = 'explorer', cwd = fx.shop .. '/src' },
  }
  for _, p in ipairs(PICKERS) do
    local tag = p.id or p.key
    press(p.key, '#Snacks.picker.get() > 0', tag .. ' open')
    local info = c.lua([[
      local pk, ls = Snacks.picker.get()[1], {}
      for _, it in ipairs(pk:items()) do if it.label then table.insert(ls, it.label) end end
      return { src=pk.opts.source, hidden=pk.opts.hidden, mode=vim.api.nvim_get_mode().mode,
        frecency=pk.opts.matcher and pk.opts.matcher.frecency, cwd=pk:cwd(), exclude=pk.opts.exclude, labels=ls }
    ]])
    h.ok(p.src == 'symbols' and (info.src == 'treesitter' or info.src == 'lsp_symbols') or info.src == p.src, tag .. ' src=' .. tostring(info.src))
    if p.hidden then h.ok(info.hidden, tag .. ' hidden') end
    if p.frecency then h.ok(info.frecency, tag .. ' frecency') end
    if p.normal then h.ok(info.mode == 'n', tag .. ' normal') end
    if p.cwd then h.ok(info.cwd == p.cwd, tag .. ' cwd') end
    if p.no_git then h.ok(vim.list_contains(info.exclude or {}, '.git'), tag .. ' .git') end
    if p.mark_a then h.ok(vim.list_contains(info.labels, 'A') and not vim.list_contains(info.labels, 'a'), 'marks A-Z') end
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
  h.contracts(c, {
    { 'find-buffer-keys', ' ?', "_T.has_ft('wk')" },
    { nil,                '<Esc>', "not _T.has_ft('wk')" },
    { 'win-keys',         '<C-w><Space>', "_T.has_ft('wk')" },
    { nil,                '<Esc>', "not _T.has_ft('wk')" },
  })
end

T['the keys inside the lists'] = function()
  -- Its own child, because it counts open buffers: two must be listed, exactly.
  local k = h.new_child { cwd = fx.later, args = { fx.later .. '/src/a.lua' } }
  local function key(keys, expr, msg) h.press(k, keys, expr, msg) end
  -- J and K scroll the preview, from the search box and from the list.
  local top = "(function() local p = Snacks.picker.get()[1]; return p and p.preview.win:valid() and vim.fn.line('w0', p.preview.win.win) end)()"
  key('  ', '#Snacks.picker.get() == 1', 'files')
  k.input 'long'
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
  k.lua("vim.cmd('edit ' .. ... .. '/src/z.lua')", { fx.later })
  key(' ,', "#Snacks.picker.get() == 1 and #Snacks.picker.get()[1]:items() == 2 and vim.fn.mode() == 'n'", 'open files')
  key('d', '#vim.fn.getbufinfo({ buflisted = 1 }) == 1 and #Snacks.picker.get() == 1', 'd closes a file and keeps the list')
  k.lua('Snacks.picker.get()[1]:close()')
  k.need('#Snacks.picker.get() == 0', 'open files closed')
  -- L in the tree opens a folder and four levels below it.
  local names = "(function() local s = {}; for _, i in ipairs(Snacks.picker.get()[1]:items()) do s[vim.fs.basename(i.file)] = true end; return s end)()"
  key(' e', "#Snacks.picker.get() == 1 and vim.bo.filetype == 'snacks_picker_list' and " .. names .. '.deep == true', 'tree')
  local at = "(function() local p = Snacks.picker.get()[1]; for i, it in ipairs(p:items()) do if vim.fs.basename(it.file) == '%s' then p.list:view(i); return p:current() == it end end end)()"
  k.need(at:format 'deep', 'cursor on the folder deep')
  key('l', names .. '.d1 == true', 'deep opens')
  k.need(at:format 'd1', 'cursor on the folder d1')
  key('L', names .. "['f5.txt'] == true", 'L opens four levels below')
  k.lua('Snacks.picker.get()[1]:close()')
  -- The window keys stay until Esc, so < repeats without Ctrl-w.
  k.lua('vim.cmd("only | vsplit")')
  local width = k.lua 'return vim.api.nvim_win_get_width(0)'
  key('<C-w><Space>', "(function() for _, w in ipairs(vim.api.nvim_list_wins()) do if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'wk' then return true end end return false end)()", 'window keys')
  -- which-key reads one key, runs it, and starts to wait again. A key typed between the two goes to Neovim alone.
  local started = k.lua "return require('which-key.state').state.started"
  for n = 1, 3 do
    key('<LT>', ('vim.api.nvim_win_get_width(0) == %d'):format(width - n), '< again, without Ctrl-w')
    local again = ("(require('which-key.state').state or {}).started ~= nil and require('which-key.state').state.started ~= %.0f"):format(started)
    k.need(again, 'which-key waits for the next key')
    started = k.lua "return require('which-key.state').state.started"
  end
  key('<Esc>', "require('which-key.state').state == nil", 'Esc ends the window keys')
  -- The other Treesitter keys, on classes and methods.
  k.lua("vim.cmd('only | edit ' .. ... .. '/src/t.py')", { fx.later })
  k.need("vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil and vim.fn.maparg(']M', 'n') ~= ''", 'Python Treesitter')
  for _, m in ipairs { { ']]', 1, 9 }, { '[[', 9, 1 }, { ']M', 2, 3 }, { '[M', 6, 3 }, { '][', 1, 6 }, { '[]', 9, 6 } } do
    k.lua('vim.api.nvim_win_set_cursor(0, { ..., 0 })', { m[2] })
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
  k.input '<Esc>'
  k.stop()
end

T['the tree opens at the repository of the file, <Space>E at the folder of the start'] = function()
  c.lua("vim.cmd('silent edit! ' .. ... .. '/README.md')", { fx.other })
  press(' e', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(fx.other), 'tree of the other repository')
  c.lua('Snacks.picker.get()[1]:close()')
  press(' E', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(fx.shop), 'tree of the start folder')
  c.lua('Snacks.picker.get()[1]:close()')
end

T["<Space>ss asks the language server, and without one reads the syntax tree"] = function()
  c.lua("vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false); vim.lsp.stop_client(vim.lsp.get_clients(), true)")
  c.need('#vim.lsp.get_clients() == 0', 'real language servers stopped')
  local source = "#Snacks.picker.get() == 1 and Snacks.picker.get()[1].opts.source == '%s'"
  c.lua("vim.cmd('silent edit ' .. ... .. '/src/t.py')", { fx.later })
  press(' ss', source:format 'treesitter', 'symbols without a server')
  c.lua('Snacks.picker.get()[1]:close()')
  c.need('#Snacks.picker.get() == 0', 'symbols closed')
  h.write(fx.later .. '/demo.clj', { '(def price 1)' })
  c.lua("vim.cmd('silent edit ' .. ... .. '/demo.clj')", { fx.later })
  local at = { start = { line = 0, character = 0 }, ['end'] = { line = 0, character = 13 } }
  c.lua(h.mock_lsp, { { documentSymbolProvider = true }, { ['textDocument/documentSymbol'] = { { name = 'price', kind = 13, range = at, selectionRange = at } } } })
  c.need("#vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/documentSymbol' }) == 1", 'the server attached')
  press(' ss', source:format 'lsp_symbols' .. " and vim.iter(Snacks.picker.get()[1]:items()):any(function(i) return i.name == 'price' end)", 'symbols from the server, with variables')
  c.lua('Snacks.picker.get()[1]:close()')
end

return T
