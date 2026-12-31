-- Boot: what a Neovim with this config looks like right after it started, and what survives a restart.
-- Only this file may start more than one child Neovim: a restart is a boot question (see helpers.lua).
local h = require 'tests.nvim.helpers'
local MiniTest = require 'mini.test'

local fx, c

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

T["the child has Thomas's config, not an empty Neovim"] = function()
  -- `child.start()` always passes --clean. Without the -u and rtp^ arguments in helpers.lua the child
  -- has 97 keymaps, no plugins and no theme, and tests of an empty Neovim would pass.
  h.ok(c.lua_get 'vim.g.colors_name' ~= nil, 'no theme loaded')
  h.ok(not vim.tbl_isempty(c.api.nvim_exec_lua([[return vim.fn.maparg('-', 'n', false, true)]], {})), "'-' is not Oil")
end

T['bare Neovim, then - opens Oil without an error'] = function()
  -- Opening the directory earlier hides the first-keypress error.
  local k = h.new_child { cwd = fx.shop }
  k.api.nvim_input '-'
  local opened = k.wait("vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ''")
  local err = k.lua('vim.cmd.redraw(); return vim.v.errmsg')
  k.stop()
  h.ok(opened, 'bare nvim then - opens Oil')
  h.ok(err == '', 'bare nvim then -: ' .. err)
end

T['startup shows the status bar, uses the clipboard and blocks nothing'] = function()
  c.need("vim.o.statusline:find('MiniStatusline', 1, true) ~= nil", 'MiniStatusline')
  c.need("vim.o.clipboard == 'unnamedplus'", 'the system clipboard is in use')
  h.ok(c.lua("return vim.fn['provider#clipboard#Executable']()") == 'test', 'the suite would overwrite the real clipboard')
  local m, e, row = c.lua('return vim.api.nvim_get_mode()'), c.lua('return vim.v.errmsg'), c.row(29)
  h.ok(e == '' and not m.blocking and m.mode == 'n' and row.text:find('src/a.lua', 1, true) and row.attrs >= 3, 'boot: ' .. e)
end

T['nvim started on a folder opens Oil, not the file tree'] = function()
  local k = h.new_child { cwd = fx.shop, args = { fx.shop } }
  local in_oil = k.wait("vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ''")
  k.stop()
  h.ok(in_oil, 'nvim . opens Oil')
end

return T
