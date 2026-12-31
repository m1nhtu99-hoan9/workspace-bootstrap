-- Boot and restart. Only this file may start many child Neovims (see helpers.lua).
local h = require 'tests.nvim.helpers'

local shop, c

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      shop = h.shop()
      c = h.new_child { cwd = shop, args = { shop .. '/src/a.lua' } }
    end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

T["the tests run Thomas's config, not an empty Neovim"] = function()
  -- Without the -u and rtp^ arguments in helpers.lua every other test would test an empty Neovim.
  h.ok(c.lua_get 'vim.g.colors_name == "kanagawa"', 'no theme loaded')
  h.ok(c.lua_get("vim.fn.maparg('-', 'n')"):find 'Oil', "'-' does not open Oil")
end

T['a start blocks no typing, shows no error and leaves the real clipboard alone'] = function()
  h.ok(not c.is_blocked(), 'a prompt blocks typing')
  h.ok(c.v.errmsg == '', 'boot: ' .. c.v.errmsg)
  h.ok(c.lua_get "vim.fn['provider#clipboard#Executable']()" == 'test', 'the tests would overwrite the real clipboard')
end

T['- as the very first key opens Oil without an error'] = function()
  -- Opening a folder earlier would hide the first-keypress error of lazy loading.
  local k = h.new_child { cwd = shop }
  h.press(k, '-', "vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ''", 'Oil opens')
  h.ok(k.v.errmsg == '', 'bare nvim then -: ' .. k.v.errmsg)
  k.stop()
end

T['nvim started on a folder opens Oil, not the file tree'] = function()
  local k = h.new_child { cwd = shop, args = { shop } }
  k.need("vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= ''", 'nvim <folder> opens Oil')
  k.stop()
end

T['the next start keeps the theme I chose, and <Space>tt still returns to it'] = function()
  local state = h.sandbox .. '/kept-state'
  local bg = "vim.api.nvim_get_hl(0, { name = 'Normal' }).bg"
  local a = h.new_child { cwd = shop, state = state }
  h.press(a, ' tn', bg .. ' ~= ' .. a.lua_get(bg), 'another theme')
  local chosen = a.lua_get(bg)
  h.press(a, ' tt', bg .. ' ~= ' .. chosen, 'plain Kanagawa')
  local plain = a.lua_get(bg)
  a.stop()
  local b = h.new_child { cwd = shop, state = state }
  b.need(bg .. ' == ' .. plain, 'the theme of the last start')
  h.press(b, ' tt', bg .. ' == ' .. chosen, 'back to the theme chosen before')
  b.stop()
end

return T
