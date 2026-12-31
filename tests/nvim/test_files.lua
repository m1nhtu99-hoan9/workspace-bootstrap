-- oil.nvim, yazi, conform and the special paths: what a folder, a picker of paths and a save do.
-- This file starts more than one child: the formatter run needs its own PATH of stand-in binaries,
-- and the rows comparison must start Neovim in two different folders.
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

T['Oil owns folders: the bars, the warnings and the keys around it'] = function()
  -- Oil, not the Snacks explorer, owns directory buffers (replace_netrw = false).
  c.lua('vim.cmd("edit " .. ...)', { fx.shop .. '/src' })
  c.need("_T.ft() == 'oil'", 'a folder opens in Oil')
  c.lua '_T.reset()'
  press('-', "_T.ft() == 'oil' and _T.line(1) ~= ''", 'Oil open')
  local e, stl, row = c.lua('return vim.v.errmsg'), c.lua('return vim.o.statusline'), c.row(29)
  h.ok(e == '' and stl:find('MiniStatusline', 1, true) and row.attrs >= 3 and c.lua('return _T.float() and vim.wo.signcolumn == "yes:2"'), 'Oil bar/float')
  c.lua("vim.fn.setreg('+', 'KEEP')")
  press(' fy', "vim.fn.execute('messages'):find('Nothing copied', 1, true) ~= nil and _T.reg() == 'KEEP'", 'fy on Oil warns')
  press('-', ("vim.api.nvim_buf_get_name(0) == %q and _T.line(1) ~= ''"):format('oil://' .. fx.shop .. '/'), 'Oil up')
  press(' bd', "not _T.float() and _T.file() == 'a.lua'", 'bd Oil')
  h.contracts(c, {
    { 'find-breadcrumb', ' ;', '_G._dp == true', "package.loaded['dropbar.api'] = { pick = function() _G._dp = true end }" },
    { 'file-yazi', ' y', '#_G._yz == 1', "_T.reset(); _G._yz={}; package.loaded['yazi']={yazi=function(_,d) table.insert(_G._yz,d or 'f') end}; vim.api.nvim_create_user_command('Yazi',function() table.insert(_G._yz,'c') end,{force=true}); vim.fn.chdir(_T.shop..'/src')" },
    { 'file-yazi-root', ' Y', '#_G._yz == 2 and _G._yz[2] == _T.shop', "require('yazi').yazi=function(_,d) table.insert(_G._yz,d or 'f') end" },
  })
end

T['conform formats on save with the formatter the project asks for'] = function()
  -- Stand-in formatters that add their own name, so the text shows which ones ran on save.
  local bin = fx.sandbox .. '/bin'
  for _, name in ipairs { 'stylua', 'cljfmt', 'terraform', 'biome', 'oxfmt', 'prettier', 'isort', 'black', 'shfmt' } do
    h.write(bin .. '/' .. name, { '#!/bin/sh', 'cat', 'echo ' .. name })
    assert(vim.uv.fs_chmod(bin .. '/' .. name, 493))
  end
  local p = fx.sandbox .. '/projects'
  h.write(p .. '/biome/biome.json', { '{}' })
  h.write(p .. '/oxfmt/.oxfmtrc.json', { '{}' })
  h.write(p .. '/prettier/.prettierrc', { '{}' })
  h.write(p .. '/vite/vite.config.ts', { '' })
  local k = h.new_child { cwd = fx.later, env = { PATH = bin .. ':' .. vim.env.PATH } }
  k.lua("vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false)")
  local save = [[vim.cmd('silent edit ' .. ...); vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'x' }); vim.cmd('silent write!')
    return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), ' ')]]
  for _, f in ipairs {
    { 'biome/x.ts', 'x biome' }, { 'oxfmt/x.ts', 'x oxfmt' }, { 'prettier/x.ts', 'x prettier' }, { 'vite/x.ts', 'x' },
    { 'x.lua', 'x stylua' }, { 'x.clj', 'x cljfmt' }, { 'x.tf', 'x terraform' }, { 'x.hcl', 'x terraform' },
    { 'x.py', 'x isort black' }, { 'x.sh', 'x shfmt' }, { 'x.md', 'x prettier' },
  } do
    local got = k.lua(save, { p .. '/' .. f[1] })
    h.ok(got == f[2], ('saving %s gave %q, not %q'):format(f[1], got, f[2]))
  end
  k.lua('vim.g.disable_autoformat = true')
  h.ok(k.lua(save, { p .. '/x.lua' }) == 'x', 'vim.g.disable_autoformat')
  h.press(k, ' cf', "vim.fn.execute('messages'):find('Formatted', 1, true) ~= nil", 'cf says so')
  k.stop()
end

T['<Space>cf formats the file on demand'] = function()
  if vim.fn.executable 'stylua' ~= 1 then MiniTest.skip 'stylua missing' end
  local f = fx.shop .. '/src/fmt.lua'
  h.write(f, { 'local   z=1' })
  c.lua('vim.cmd("edit " .. ...)', { f })
  press(' cf', "_T.line(1) == 'local z = 1'", 'cf')
  vim.fn.delete(f)
end

T['the same file looks the same wherever Neovim started'] = function()
  -- Decision record 0013: the breadcrumb names the file, the status bar the path and the branch.
  local function rows(cwd, file)
    local k = h.new_child { cwd = cwd, args = { file } }
    local top = "(function() vim.cmd.redraw(); local t = ''; for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(1, col) end; return t end)()"
    k.need(top .. ":find('" .. vim.fs.basename(file) .. "', 1, true) ~= nil", 'breadcrumb')
    k.need("vim.fs.root(0, '.git') == nil or (MiniDiff.get_buf_data(0) or {}).ref_text ~= nil", 'mini.diff read the index')
    if vim.startswith(file, fx.later) then k.need(top:gsub('screenstring%(1,', 'screenstring(29,') .. ":find(' main ', 1, true) ~= nil", 'branch in the status bar') end
    return k, k.row(1).text, k.row(29).text
  end
  local file = fx.later .. '/src/a.lua'
  local k1, top1, bar1 = rows(fx.later .. '/src', file)
  local k2, top2, bar2 = rows(fx.sandbox, file)
  h.ok(top1 == top2 and bar1 == bar2, 'from its folder:\n' .. top1 .. '\n' .. bar1 .. '\nfrom above:\n' .. top2 .. '\n' .. bar2)
  h.ok(top1:find 'orders.*a%.lua', 'repository and file on top: ' .. top1)
  h.ok(bar1:find('src/a.lua', 1, true) and bar1:find('main', 1, true) and not bar1:find('orders', 1, true), 'path in the repository and branch: ' .. bar1)
  k1.stop()
  -- With one window the line above it names no file. With two, each names its repository and file.
  local function above(win)
    local at = k2.lua('local w = ...; local p = vim.api.nvim_win_get_position(w); return { p[1] + 1, p[2] + 1, vim.api.nvim_win_get_width(w) }', { win })
    return k2.row(unpack(at)).text
  end
  k2.lua("vim.cmd('silent edit ' .. ... .. '/README.md')", { fx.later })
  local left = k2.lua 'return vim.api.nvim_get_current_win()'
  h.ok(not above(left):find('README', 1, true), 'one window: ' .. above(left))
  h.press(k2, ' |', '#vim.api.nvim_tabpage_list_wins(0) == 2', 'split')
  k2.lua("vim.cmd('silent edit ' .. ... .. '/README.md')", { fx.other })
  local right = k2.lua 'return vim.api.nvim_get_current_win()'
  h.ok(above(left):find('orders/README.md', 1, true), 'left line: ' .. above(left))
  h.ok(above(right):find('billing/README.md', 1, true), 'right line: ' .. above(right))
  k2.lua 'vim.cmd("tabnew")'
  h.ok(k2.row(1).text:find('tab 2 of 2', 1, true), 'tab count: ' .. k2.row(1).text)
  k2.stop()
end

return T
