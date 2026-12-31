-- snacks.nvim pickers where they depend on something else: the repository of the open file, and the language server.
local h = require 'tests.nvim.helpers'

local shop, billing, c

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      shop, billing = h.shop(), h.repo('billing', { ['README.md'] = { '# Billing' } })
      c = h.new_child { cwd = shop, args = { shop .. '/src/a.lua' } }
    end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

local function close()
  c.lua 'Snacks.picker.get()[1]:close()'
  c.need('#Snacks.picker.get() == 0', 'picker closed')
end

T['<Space>e opens the tree of the repository of the file, <Space>E of the folder where Neovim started'] = function()
  local cwd = '#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'
  c.lua('vim.cmd("edit " .. ...)', { billing .. '/README.md' })
  h.press(c, ' e', cwd:format(billing), 'tree of the other repository')
  close()
  h.press(c, ' E', cwd:format(shop), 'tree of the start folder')
  close()
end

-- A language server inside the child, which answers from a table.
local SERVER = [[
  local capabilities, answers = ...
  vim.lsp.start({ name = 'mock', cmd = function(dispatch) return {
    request = function(method, _, reply)
      if method == 'initialize' then reply(nil, { capabilities = capabilities })
      else vim.schedule(function() reply(nil, answers[method]) end) end
      return true, 1
    end,
    notify = function() end, is_closing = function() return false end, terminate = function() dispatch.on_exit(0, 0) end,
  } end })
]]

T['<Space>ss asks the language server, and without one reads the syntax tree'] = function()
  c.lua "vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false); vim.lsp.stop_client(vim.lsp.get_clients(), true)"
  c.need('#vim.lsp.get_clients() == 0', 'real language servers stopped')
  local source = "#Snacks.picker.get() == 1 and Snacks.picker.get()[1].opts.source == '%s'"
  h.write(shop .. '/src/t.py', { 'class A:', '    pass' })
  c.lua('vim.cmd("edit " .. ...)', { shop .. '/src/t.py' })
  h.press(c, ' ss', source:format 'treesitter', 'symbols without a server')
  close()
  c.lua('vim.cmd("edit " .. ...)', { shop .. '/src/demo.clj' })
  local at = { start = { line = 0, character = 0 }, ['end'] = { line = 0, character = 8 } }
  -- Kind 13 is a variable. `def` is one for clojure-lsp, and the picker hides variables by default.
  c.lua(SERVER, { { documentSymbolProvider = true }, { ['textDocument/documentSymbol'] = { { name = 'price', kind = 13, range = at, selectionRange = at } } } })
  c.need("#vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/documentSymbol' }) == 1", 'the server attached')
  h.press(c, ' ss', source:format 'lsp_symbols' .. " and vim.iter(Snacks.picker.get()[1]:items()):any(function(i) return i.name == 'price' end)", 'symbols from the server')
  close()
end

return T
