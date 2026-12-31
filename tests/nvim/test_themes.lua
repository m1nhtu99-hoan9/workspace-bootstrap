-- Themes are tuned by hand. This file holds what they are tuned for: every colour stays readable on every background
-- it sits on, and no theme shows the colours of another. That a restart keeps the chosen theme is in test_boot.lua.
local h = require 'tests.nvim.helpers'

local c

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      local shop = h.shop()
      c = h.new_child { cwd = shop, args = { shop .. '/src/a.lua' } }
    end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

T['every theme keeps its text readable and its marks distinct'] = function()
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
  h.ok(res == '', res)
end

T['<Space>tn shows four different themes and comes back to the first'] = function()
  -- One shared Kanagawa cache, or a setup() that merges into the theme before, would repeat a colour.
  local bg = "vim.api.nvim_get_hl(0, { name = 'Normal' }).bg"
  local first = c.lua_get(bg)
  local seen = { [first] = true }
  for i = 1, 4 do
    h.press(c, ' tn', bg .. ' ~= ' .. c.lua_get(bg), 'theme ' .. i)
    seen[c.lua_get(bg)] = true
  end
  h.ok(c.lua_get(bg) == first and vim.tbl_count(seen) == 4, 'four themes in a circle')
end

return T
