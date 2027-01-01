-- Windows and buffers where plugins meet, the promise that every key on the cheatsheet opens something
-- (a mapping of this config, or Neovim's own key, found in :help), and the other direction: every live
-- <Space> key is on the cheatsheet or on the allowlist below.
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

T['<Space>bd closes the file and keeps the split'] = function()
  c.lua('vim.cmd("only | edit " .. ... .. "/src/c.lua"); vim.cmd.vsplit()', { shop })
  h.press(c, ' bd', "#vim.api.nvim_tabpage_list_wins(0) == 2 and vim.fn.expand('%:t') ~= 'c.lua'", 'the split stays')
end

T['<Space>bd asks before it closes a file with unsaved changes'] = function()
  c.lua('vim.cmd("only | edit " .. ... .. "/src/a.lua")', { shop })
  c.api.nvim_buf_set_lines(0, 0, 1, false, { 'local unsaved = true' })
  local buf = c.api.nvim_get_current_buf()
  -- A headless Neovim answers every question with its default, so the question is recorded and answered Cancel here.
  c.lua 'vim.fn.confirm = function(question) _G.asked = question; return 3 end'
  h.press(c, ' bd', '_G.asked ~= nil', '<Space>bd closed an unsaved file without asking')
  c.need(('vim.api.nvim_buf_is_loaded(%d) and vim.bo[%d].modified'):format(buf, buf), 'Cancel keeps the unsaved text')
  c.lua 'vim.fn.confirm = nil'
end

T['every key on the cheatsheet opens something'] = function()
  c.lua('vim.cmd("only | edit! " .. ... .. "/src/a.lua")', { shop }) -- the selection keys exist only in a code file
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
    scan(false); vim.cmd('edit! ' .. clj)
    vim.wait(3000, function() return not vim.tbl_isempty(vim.fn.maparg('\\ee', 'n', false, true)) end, 20)
    scan(true); return unk
  ]], { vim.env.CHECK_KEYS_JSON, shop .. '/src/demo.clj' })
  h.ok(#unk == 0, 'unknown: ' .. table.concat(unk, ', '))
end

T['every live <Space> key is on the cheatsheet or on the allowlist'] = function()
  c.lua('vim.cmd("only | edit! " .. ... .. "/src/a.lua")', { shop })
  local res = c.lua([[
    local kp = ...
    local rows = vim.json.decode(table.concat(vim.fn.readfile(kp), '\n'))
    -- keytrans names the pipe key <Bar>; the sheet writes the character itself.
    local norm = function(k) return (k:gsub('<Bar>', '|')) end
    local sheet = {}
    for _, row in ipairs(rows) do
      if (row.keys or ''):find('^<Space>') then sheet[norm(row.keys)] = true end
    end
    -- A which-key group prefix is not a key: which-key holds it to open its menu, so nothing runs on it.
    -- The leader itself (<Space>) is one of these triggers, and so is every group below it.
    local function is_key(m)
      if type(m.desc) == 'string' and m.desc:find('which-key-trigger', 1, true) == 1 then return false end
      local r = vim.fn.keytrans(m.rhs or '')
      return (r ~= '' and r ~= '<Nop>') or m.callback ~= nil
    end
    local live = {}
    for _, maps in ipairs({ vim.api.nvim_get_keymap('n'), vim.api.nvim_buf_get_keymap(0, 'n') }) do
      for _, m in ipairs(maps) do
        local k = norm(vim.fn.keytrans(m.lhs))
        if k:find('^<Space>') and is_key(m) then live[k] = true end
      end
    end
    -- Live keys that stay off the sheet on purpose. One reason each; a gone key fails the test.
    local allow = {
      ['<Space>A'] = 'the backwards direction of the swap on the sheet (<Space>a)',
      ['<Space>ss'] = 'picks a symbol in this file; the sheet covers the jumps it lists',
      ['<Space>fE'] = 'alias of <Space>E on the sheet',
      ['<Space>fe'] = 'alias of <Space>e on the sheet',
      ['<Space>tn'] = 'theme taste key, not a daily lookup',
      ['<Space>tt'] = 'theme taste key, not a daily lookup',
    }
    local unk, stale = {}, {}
    for k in pairs(live) do if not sheet[k] and not allow[k] then unk[#unk + 1] = k end end
    for k in pairs(allow) do if not live[k] then stale[#stale + 1] = k end end
    return { unk = unk, stale = stale }
  ]], { vim.env.CHECK_KEYS_JSON })
  h.ok(#res.unk == 0 and #res.stale == 0,
    'not on the sheet or allowlist: ' .. table.concat(res.unk, ', ') .. '; allowlisted but gone: ' .. table.concat(res.stale, ', '))
end

return T
