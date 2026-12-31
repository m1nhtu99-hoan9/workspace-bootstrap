-- Windows, splits, buffers, zoom and the core leader keys, plus the promise that every key on the
-- cheatsheet opens something (a mapping of this config or Neovim's own key, found in :help).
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

T['windows, buffers and the clipboard'] = function()
  -- Load three buffers (a, b, c) so H (prev) and L (next) land on different files.
  h.contracts(c, {
    { 'file-copy-rel',     ' fy',   '_T.reg() == "src/a.lua"' },
    { 'file-copy-abs',     ' fY',   '_T.reg() == _T.shop .. "/src/a.lua"' },
    { nil,                 '/xylophone<CR>', 'vim.v.hlsearch == 1' },
    { 'find-clear',        '<Esc>', 'vim.v.hlsearch == 0' },
    { 'win-buffer-prev',   'H',     '_T.file() == "a.lua"', 'vim.cmd("badd ".._T.shop.."/src/b.lua"); vim.cmd("badd ".._T.shop.."/src/c.lua"); vim.cmd("edit ".._T.shop.."/src/b.lua")' },
    { 'win-buffer-next',   'L',     '_T.file() == "b.lua"' },
    { nil,                 'L',     '_T.file() == "c.lua"' },
    { 'win-split-right',   ' |',    '_T.wins() == 2 and _T.pos(_T.win())[2] > _T.pos(_G._w1)[2]', 'vim.cmd("edit ".._T.shop.."/src/a.lua"); _G._w1 = _T.win()' },
    { 'win-left',          '<C-h>', '_T.win() == _G._w1', '_G._w2 = _T.win()' },
    { 'win-right',         '<C-l>', '_T.win() == _G._w2' },
    { 'win-split-below',   ' -',    '_T.wins() == 3 and _T.pos(_T.win())[1] > _T.pos(_G._w2)[1]' },
    { 'win-up',            '<C-k>', '_T.win() == _G._w2', '_G._w3 = _T.win()' },
    { 'win-down',          '<C-j>', '_T.win() == _G._w3' },
    { 'win-zoom',          ' wm',   '_T.float()' },
    { nil,                 ' wm',   'not _T.float()' },
    { 'win-buffer-close',  ' bd',   '_T.wins() == 2 and _T.file() ~= "c.lua"', 'vim.cmd.only(); vim.cmd("edit ".._T.shop.."/src/c.lua"); vim.cmd.vsplit()' },
    { 'win-buffer-others', ' bo',   '#vim.fn.getbufinfo({ buflisted = 1 }) == 1', 'vim.cmd.only(); vim.cmd("badd ".._T.shop.."/src/b.lua")' },
  })
end

T['every key on the cheatsheet opens something'] = function()
  local unk = c.lua([[
    local kp, clj = ...
    local rows = vim.json.decode(table.concat(vim.fn.readfile(kp), '\n'))
    local tags, ALIAS = {}, { ['i"'] = 'iquote', ['a"'] = 'aquote', ['*'] = 'star' }
    for _, l in ipairs(vim.fn.readfile(vim.env.VIMRUNTIME .. '/doc/tags')) do tags[l:match('^([^\t]+)')] = true end
    local function resolve(pat, mode)
      local mm, lhs = pat:match('^(%a):(.+)$')
      mode, lhs = mm or mode, (mm and lhs or pat):gsub('<Ctrl%-', '<C-'):gsub('<Enter>', '<CR>'):gsub('<Backspace>', '<BS>')
      if not vim.tbl_isempty(vim.fn.maparg(lhs, mode, false, true)) then return true end
      local tag = lhs:gsub('^<C%-[wW]>', 'CTRL-W_'):gsub('<C%-(.)>', function(ch) return 'CTRL-' .. ch:upper() end)
      local pre = ({ i = 'i_', x = 'v_', o = '' })[mode] or ''
      for _, cand in ipairs(ALIAS[lhs] and { ALIAS[lhs] } or { pre .. tag, tag }) do if tags[cand] then return true end end
    end
    local unk = {}
    local function scan(wc)
      for _, row in ipairs(rows) do
        if (row.lang == 'clojure') == wc then
          for _, p in ipairs(row.check or { row.keys }) do if not resolve(p, row.mode or 'n') then table.insert(unk, row.id) end end
        end
      end
    end
    scan(false); vim.cmd('edit ' .. clj)
    vim.wait(3000, function() return not vim.tbl_isempty(vim.fn.maparg('\\ee', 'n', false, true)) end, 20)
    scan(true); return unk
  ]], { vim.env.CHECK_KEYS_JSON, fx.shop .. '/src/demo.clj' })
  h.ok(#unk == 0, 'unknown: ' .. table.concat(unk, ', '))
end

return T
