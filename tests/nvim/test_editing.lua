-- Treesitter, completion and Clojure, where two plugins want the same key or a file type can break.
local h = require 'tests.nvim.helpers'

local shop, c

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      shop = h.shop()
      -- A stand-in formatter that adds a line, so the text shows that the save ran it.
      local bin = h.sandbox .. '/bin'
      h.write(bin .. '/stylua', { '#!/bin/sh', 'cat', "echo '-- formatted'" })
      assert(vim.uv.fs_chmod(bin .. '/stylua', 493))
      c = h.new_child { cwd = shop, args = { shop .. '/src/a.lua' }, env = { PATH = bin .. ':' .. vim.env.PATH } }
    end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

local function edit(path) c.lua('vim.cmd("edit! " .. ...)', { path }) end

T['the class and method keys work in Python, although its own file type plugin wants them too'] = function()
  -- The top-level function between the classes tells the two apart: the file type plugin's ]] stops there.
  h.write(shop .. '/src/t.py', { 'class A:', '    def one(self, x, y):', '        return x', '', '    def two(self):', '        return 2', '', '', 'def free():', '    return 3', '', '', 'class B:', '    pass' })
  edit(shop .. '/src/t.py')
  c.need("vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil and vim.fn.maparg(']M', 'n') ~= ''", 'Python Treesitter')
  for _, m in ipairs { { ']]', 1, 13 }, { '[[', 13, 1 }, { ']M', 2, 3 }, { '[M', 6, 3 }, { '][', 1, 6 }, { '[]', 13, 6 } } do
    c.api.nvim_win_set_cursor(0, { m[2], 0 })
    h.press(c, m[1], ('vim.api.nvim_win_get_cursor(0)[1] == %d'):format(m[3]), 'from line ' .. m[2])
  end
end

T['opening help, C# and Mermaid raises no Treesitter error'] = function()
  local err = c.lua([[
    vim.v.errmsg = ''; vim.cmd('help linebreak'); vim.cmd.redraw(); if vim.v.errmsg ~= '' then return vim.v.errmsg end; vim.cmd('bwipeout!')
    for _, l in ipairs { 'vim', 'c_sharp' } do if vim.treesitter.language.add(l) then local g, e = pcall(vim.treesitter.query.get, l, 'rainbow-delimiters'); if not g then return l .. ':' .. tostring(e) end end end
    vim.cmd('edit ' .. ...); vim.cmd.redraw(); if vim.v.errmsg ~= '' then return vim.v.errmsg end
    if vim.treesitter.language.add('mermaid') and vim.treesitter.get_string_parser('flowchart LR\n  a -->|"q"| b\n', 'mermaid'):parse()[1]:root():has_error() then return 'mermaid err' end
    return ''
  ]], { shop .. '/src/a.cs' })
  h.ok(err == '', err)
end

T['a Clojure file gets its editing keys and the REPL log, and starts no REPL by itself'] = function()
  edit(shop .. '/src/demo.clj')
  c.need("not vim.tbl_isempty(vim.fn.maparg('>)', 'n', false, true)) and not vim.tbl_isempty(vim.fn.maparg('\\\\lv', 'n', false, true))", 'Clojure keys')
  h.ok(c.lua_get "vim.g['conjure#client#clojure#nrepl#connection#auto_repl#enabled']" == false, 'Conjure would start a REPL by itself')
  c.api.nvim_win_set_cursor(0, { 2, 1 })
  h.press(c, '>)', "vim.api.nvim_get_current_line() == '(+ 1 2)'", 'the form takes the next word')
  h.press(c, '\\lv', "vim.iter(vim.api.nvim_tabpage_list_wins(0)):any(function(w) return vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(w)):find('conjure-log-', 1, true) ~= nil end)", 'the REPL log')
  c.lua 'vim.cmd("only")'
end

T['Enter takes a word from the menu that a save then formats, and makes a new line once the menu is closed'] = function()
  -- A real server answers when it has read the project, and each answer rebuilds the completion menu.
  c.lua "vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false); vim.lsp.stop_client(vim.lsp.get_clients(), true)"
  c.need('#vim.lsp.get_clients() == 0', 'real language servers stopped')
  edit(shop .. '/src/a.lua')
  c.api.nvim_input 'i<Esc>'
  c.need("(function() vim.api.nvim_exec_autocmds('InsertEnter',{}); return not vim.tbl_isempty(vim.fn.maparg('<C-y>','i',false,true)) end)()", 'blink loaded')
  c.api.nvim_win_set_cursor(0, { 11, 0 })
  local visible, hidden = "require('blink.cmp').is_visible()", "not require('blink.cmp').is_visible()"
  h.press(c, 'o', "vim.fn.mode() == 'i'", 'insert')
  h.press(c, 'xylophone_', visible .. " and #require('blink.cmp.completion.list').items >= 2", 'the menu opens')
  h.press(c, '<CR>', hidden .. " and vim.api.nvim_get_current_line():find('xylophone_[ab]') ~= nil", 'Enter takes a word')
  h.press(c, '<Esc>o', "vim.fn.mode() == 'i'", 'a new line')
  h.press(c, 'xylophone_', visible, 'the menu opens again')
  h.press(c, '<C-e>', hidden, 'the menu closes')
  h.press(c, '<CR>', 'vim.api.nvim_buf_line_count(0) > 13', 'Enter makes a line')
  h.press(c, '<Esc>', "vim.fn.mode() == 'n'", 'normal mode')
  c.lua 'vim.cmd("silent write")'
  local lines = c.api.nvim_buf_get_lines(0, 0, -1, false)
  h.ok(lines[12]:find 'xylophone_[ab]' and lines[#lines] == '-- formatted', 'the save lost the word or did not format: ' .. table.concat(lines, ' | '))
end

return T
