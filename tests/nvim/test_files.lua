-- oil.nvim, conform and the names of files: what a folder, a save and the status lines do.
-- One test starts two more children, because it compares Neovim started in two folders.
local h = require 'tests.nvim.helpers'

local shop, c

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      shop = h.shop()
      -- Stand-in formatters that add their own name, so the text shows which one ran on save.
      local bin = h.sandbox .. '/bin'
      for _, name in ipairs { 'biome', 'oxfmt', 'prettier' } do
        h.write(bin .. '/' .. name, { '#!/bin/sh', 'cat', 'echo ' .. name })
        assert(vim.uv.fs_chmod(bin .. '/' .. name, 493))
      end
      c = h.new_child { cwd = shop, args = { shop .. '/src/a.lua' }, env = { PATH = bin .. ':' .. vim.env.PATH } }
    end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

local function edit(path) c.lua('vim.cmd("edit! " .. ...)', { path }) end
local float = "vim.api.nvim_win_get_config(0).relative ~= ''"
local oil_open = "vim.bo.filetype == 'oil' and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= '' and " .. float

T['a folder opens in Oil with the status bar in colour, and <Space>bd closes the Oil window'] = function()
  edit(shop .. '/src')
  c.need("vim.bo.filetype == 'oil'", 'a folder opens in Oil, not in the file tree')
  edit(shop .. '/src/a.lua')
  h.press(c, '-', oil_open, 'Oil opens')
  local colours = c.lua [[
    vim.cmd.redraw(); local seen = {}
    for col = 1, vim.o.columns do seen[vim.fn.screenattr(29, col)] = true end
    return vim.tbl_count(seen)
  ]]
  h.ok(c.lua_get("vim.o.statusline:find('MiniStatusline', 1, true) ~= nil") and colours >= 3, 'no coloured status bar while Oil is open')
  h.press(c, ' bd', "not (" .. float .. ") and vim.fn.expand('%:t') == 'a.lua'", 'Oil closes')
end

T['<Space>fy in Oil copies nothing and keeps what is in the clipboard'] = function()
  edit(shop .. '/src/a.lua')
  h.press(c, '-', oil_open, 'Oil opens')
  c.lua "vim.fn.setreg('+', 'KEEP')"
  h.press(c, ' fy', "vim.fn.execute('messages'):find('Nothing copied', 1, true) ~= nil and vim.fn.getreg('+') == 'KEEP'", 'fy on Oil warns')
  c.lua "require('oil').close()"
end

T['a save formats only with the formatter the project chose, and not at all when formatting is off'] = function()
  c.lua "vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false)"
  local p = h.sandbox .. '/projects'
  h.write(p .. '/biome/biome.json', { '{}' })
  h.write(p .. '/oxfmt/.oxfmtrc.json', { '{}' })
  h.write(p .. '/prettier/.prettierrc', { '{}' })
  h.write(p .. '/vite/vite.config.ts', { '' })
  local function save(file)
    return c.lua([[vim.cmd('silent edit! ' .. ...); vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'x' }); vim.cmd('silent write!')
      return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), ' ')]], { p .. '/' .. file })
  end
  for file, want in pairs { ['biome/x.ts'] = 'x biome', ['oxfmt/x.ts'] = 'x oxfmt', ['prettier/x.ts'] = 'x prettier', ['vite/x.ts'] = 'x' } do
    local got = save(file)
    h.ok(got == want, ('saving %s gave %q, not %q'):format(file, got, want))
  end
  c.lua 'vim.g.disable_autoformat = true'
  h.ok(save 'prettier/x.ts' == 'x', 'vim.g.disable_autoformat does not stop the formatter')
  c.lua 'vim.g.disable_autoformat = false'
end

---The text on one screen row, or on the part of it that one window covers.
local function row(k, r, from, width)
  return k.lua([[
    local r, from, width = ...; vim.cmd.redraw(); local t = {}
    from = from or 1
    for col = from, from + (width or vim.o.columns) - 1 do t[#t + 1] = vim.fn.screenstring(r, col) end
    return table.concat(t)
  ]], { r, from, width })
end

T['the same file shows the same names wherever Neovim started, and each split names its repository'] = function()
  -- Decision record 0013: the line on top names the file, the status bar its path and branch.
  local orders = h.repo('orders', { ['README.md'] = { '# Orders' }, ['src/a.lua'] = { 'return 1' } })
  local billing = h.repo('billing', { ['README.md'] = { '# Billing' } })
  local function rows(cwd)
    local k = h.new_child { cwd = cwd, args = { orders .. '/src/a.lua' } }
    -- A language server adds its mark to the status bar when it is ready, which is a different moment in each child.
    k.lua "vim.lsp.enable({ 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }, false); vim.lsp.stop_client(vim.lsp.get_clients(), true)"
    k.need('#vim.lsp.get_clients() == 0', 'real language servers stopped')
    local text = "(function() vim.cmd.redraw(); local t = ''; for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(%d, col) end; return t end)()"
    k.need(text:format(1) .. ":find('a.lua', 1, true) ~= nil", 'breadcrumb')
    k.need(text:format(29) .. ":find(' main ', 1, true) ~= nil", 'branch in the status bar')
    k.need('vim.b.minidiff_summary_string ~= nil', 'the change count of mini.diff, which the status bar shows')
    return k, row(k, 1), row(k, 29)
  end
  local k1, top1, bar1 = rows(orders .. '/src')
  local k2, top2, bar2 = rows(h.sandbox)
  h.ok(top1 == top2 and bar1 == bar2, 'from its folder:\n' .. top1 .. '\n' .. bar1 .. '\nfrom above:\n' .. top2 .. '\n' .. bar2)
  h.ok(top1:find 'orders.*a%.lua', 'repository and file on top: ' .. top1)
  h.ok(bar1:find('src/a.lua', 1, true) and not bar1:find('orders', 1, true), 'path in the repository: ' .. bar1)
  k1.stop()
  local function above(win)
    local at = k2.lua('local w = ...; local p = vim.api.nvim_win_get_position(w); return { p[1] + 1, p[2] + 1, vim.api.nvim_win_get_width(w) }', { win })
    return row(k2, unpack(at))
  end
  k2.lua('vim.cmd("edit " .. ... .. "/README.md")', { orders })
  local left = k2.api.nvim_get_current_win()
  h.press(k2, ' |', '#vim.api.nvim_tabpage_list_wins(0) == 2', 'split')
  k2.lua('vim.cmd("edit " .. ... .. "/README.md")', { billing })
  local right = k2.api.nvim_get_current_win()
  h.ok(above(left):find('orders/README.md', 1, true), 'left line: ' .. above(left))
  h.ok(above(right):find('billing/README.md', 1, true), 'right line: ' .. above(right))
  k2.stop()
end

return T
