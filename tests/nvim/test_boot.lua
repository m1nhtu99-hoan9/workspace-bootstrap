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

T['the next start keeps the theme, the often opened files, the session and the undo history'] = function()
  local state, data = fx.sandbox .. '/kept-state', fx.sandbox .. '/kept-data'
  local function start(...) return h.new_child { cwd = fx.later, state = state, data = data, args = { ... } } end
  local bg = "vim.api.nvim_get_hl(0, { name = 'Normal' }).bg"
  local a = start(fx.later .. '/src/a.lua')
  a.need('vim.g.colors_name ~= nil', 'a theme')
  local first = a.lua('return ' .. bg)
  -- <Space>tn goes through all four themes and back.
  local seen = { [first] = true }
  for i = 1, 4 do
    local before = a.lua('return ' .. bg)
    h.press(a, ' tn', bg .. ' ~= ' .. before, '<Space>tn ' .. i)
    seen[a.lua('return ' .. bg)] = true
  end
  h.ok(a.lua('return ' .. bg) == first and vim.tbl_count(seen) == 4, 'four themes in a circle')
  h.press(a, ' tn', bg .. ' ~= ' .. first, 'another theme')
  local chosen = a.lua('return ' .. bg)
  h.press(a, ' tt', bg .. ' ~= ' .. chosen, 'plain Kanagawa')
  local plain = a.lua('return ' .. bg)
  -- What the next start needs: an edit to undo, a file opened often, and two open files. snacks.nvim counts the
  -- visits only from the first time a picker opens, so one opens first.
  h.press(a, '  ', '#Snacks.picker.get() == 1 and #Snacks.picker.get()[1]:items() > 1', 'files')
  a.lua('Snacks.picker.get()[1]:close()')
  a.need('#Snacks.picker.get() == 0', 'files closed')
  a.lua([[
    vim.api.nvim_buf_set_lines(0, 0, 1, false, { 'return 100' }); vim.cmd('silent write')
    for _ = 1, 4 do vim.cmd('silent edit src/z.lua'); vim.cmd('silent edit src/a.lua') end
  ]])
  a.stop()
  local b = start()
  b.need(bg .. ' == ' .. plain, 'the theme of the last start')
  h.press(b, ' tt', bg .. ' == ' .. chosen, '<Space>tt returns to the theme chosen before')
  h.press(b, '  ', "#Snacks.picker.get() == 1 and ((Snacks.picker.get()[1].list:get(1) or {}).file or ''):find('src/[az]%.lua') ~= nil", 'often opened files first')
  b.lua('Snacks.picker.get()[1]:close()')
  b.need('#Snacks.picker.get() == 0', 'files closed')
  b.lua("vim.cmd('silent edit src/signs.lua')")
  h.press(b, ' qs', "(function() local s = {}; for _, i in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do s[vim.fs.basename(i.name)] = true end; return s['a.lua'] and s['z.lua'] end)() == true", '<Space>qs after a restart')
  b.lua("vim.cmd('silent edit src/a.lua')")
  h.press(b, 'uu', "vim.api.nvim_get_current_line() == 'return 1'", 'undo from before the restart') -- the save adds a step
  b.lua('vim.cmd("silent edit!")')
  b.stop()
  h.write(fx.later .. '/src/a.lua', { 'return 1' })
end

return T
