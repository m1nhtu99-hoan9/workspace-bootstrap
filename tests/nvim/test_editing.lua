-- nvim-treesitter, blink.cmp, the language server and Clojure: the keys that move, swap and select by syntax,
-- the completion menu, and what a .clj file adds.
local h = require 'tests.nvim.helpers'
local MiniTest = require 'mini.test'

local fx, c
local function press(keys, expr, msg) h.press(c, keys, expr, msg) end
local function servers_off()
  c.lua "vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false); vim.lsp.stop_client(vim.lsp.get_clients(), true)"
  c.need('#vim.lsp.get_clients() == 0', 'real language servers stopped')
end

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

T['Treesitter keys move, swap, change and grow the selection'] = function()
  c.need('vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil', 'Treesitter colours Lua')
  h.contracts(c, {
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
  })
  c.input '<Esc>'
  local err = c.lua([[
    local cs = ...
    vim.v.errmsg = ''; vim.cmd('help linebreak'); vim.cmd.redraw(); if vim.v.errmsg ~= '' then return vim.v.errmsg end; vim.cmd('bwipeout!')
    for _, l in ipairs { 'vim', 'c_sharp' } do if vim.treesitter.language.add(l) then local g, e = pcall(vim.treesitter.query.get, l, 'rainbow-delimiters'); if not g then return l .. ':' .. tostring(e) end end end
    vim.cmd('edit ' .. cs); vim.cmd.redraw(); if vim.v.errmsg ~= '' then return vim.v.errmsg end
    if vim.treesitter.language.add('mermaid') and vim.treesitter.get_string_parser('flowchart LR\n  a -->|"q"| b\n', 'mermaid'):parse()[1]:root():has_error() then return 'mermaid err' end
    return ''
  ]], { fx.shop .. '/src/a.cs' })
  h.ok(err == '', err)
end

T['a Clojure file gets slurp, barf and the REPL log, and starts no REPL by itself'] = function()
  c.lua('vim.cmd("edit " .. ...)', { fx.shop .. '/src/demo.clj' })
  c.need("not vim.tbl_isempty(vim.fn.maparg('>)', 'n', false, true)) and not vim.tbl_isempty(vim.fn.maparg('\\\\lv', 'n', false, true))", 'Clojure keys')
  h.ok(c.lua "return vim.g['conjure#client#clojure#nrepl#connection#auto_repl#enabled']" == false, 'auto_repl')
  h.contracts(c, {
    { 'clj-slurp', '>)',    "_T.line(2) == '(+ 1 2)'", '_T.go(2, 1)' },
    { 'clj-barf',  '<LT>)', "_T.line(2) == '(+ 1) 2'" },
    { 'clj-log',   '\\lv',  "_T.has_buf('conjure-log-')" },
  })
end

T['completion takes and leaves words with Enter, Ctrl-y, Ctrl-n and Ctrl-e, and offers only paths in prose'] = function()
  -- A real server answers when it has read the project, and each answer rebuilds the completion menu.
  h.ok(c.lua "return vim.lsp.is_enabled('lua_ls') and vim.lsp.is_enabled('clojure_lsp') and vim.lsp.is_enabled('terraformls') and vim.lsp.is_enabled('tsc')", 'a language server is off')
  h.ok(not c.lua 'return vim.lsp.semantic_tokens.is_enabled()', 'semantic tokens are on')
  servers_off()
  c.input 'i<Esc>'
  c.need("(function() vim.api.nvim_exec_autocmds('InsertEnter',{}); return not vim.tbl_isempty(vim.fn.maparg('<C-y>','i',false,true)) end)()", 'blink loaded')
  c.lua '_T.go(11)'
  local visible, hidden = "require('blink.cmp').is_visible()", "not require('blink.cmp').is_visible()"
  local function took(n) return ("%s and _T.line(%d):find('xylophone_', 1, true) ~= nil and vim.trim(_T.line(%d)) ~= 'xylophone_'"):format(hidden, n, n) end
  press('o', "vim.fn.mode() == 'i'", 'blink open 1')
  press('xylophone_', visible .. " and #require('blink.cmp.completion.list').items >= 2", 'blink menu')
  press('<CR>', took(12), 'blink CR')
  press('<Esc>', "vim.fn.mode() == 'n'", 'blink esc 1')
  press('o', "vim.fn.mode() == 'i'", 'blink open 2')
  press('xylophone_', visible, 'blink reopen')
  press('<C-n>', "require('blink.cmp.completion.list').selected_item_idx == 2 or " .. hidden, 'blink C-n')
  press('<C-y>', took(13), 'blink C-y')
  press('<Esc>', "vim.fn.mode() == 'n'", 'blink esc 2')
  press('o', "vim.fn.mode() == 'i'", 'blink open 3')
  press('xylophone_', visible, 'blink reopen 2')
  local n0 = c.lua 'return vim.api.nvim_buf_line_count(0)'
  press('<C-e>', hidden, 'blink C-e')
  press('<CR>', ('vim.api.nvim_buf_line_count(0) > %d'):format(n0), 'blink CR newline')
  c.input '<Esc>'
  local prose = c.lua [[
    vim.cmd('enew'); vim.bo.filetype = 'markdown'
    local ids = require('blink.cmp.sources.lib').get_enabled_provider_ids('default')
    vim.cmd('bwipeout!'); return table.concat(ids, ' ')
  ]]
  h.ok(prose == 'path', 'Markdown completes paths only, not words: ' .. prose)
end

T['gd asks the language server when one is attached'] = function()
  c.lua 'Snacks.picker.lsp_definitions = function() _G._gd = true end'
  c.lua(h.mock_lsp, { { definitionProvider = true } })
  c.need("vim.fn.maparg('gd', 'n', false, true).buffer == 1", 'gd is mapped when a server attaches')
  press('gd', '_G._gd == true', 'gd asks the server')
end

return T
