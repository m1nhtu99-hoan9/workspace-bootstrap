-- Git where plugins meet: Oil with its marks and lazygit, the tree, and the repository that each Git key uses.
local h = require 'tests.nvim.helpers'

local shop, orders, notes, seen, c

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      shop = h.shop()
      orders = h.repo('orders', { ['.gitignore'] = { '*.log' }, ['src/a.lua'] = { 'return 1' }, ['src/mod.lua'] = { 'return 1' } })
      notes = h.sandbox .. '/notes' -- no repository
      vim.fn.mkdir(notes, 'p')
      -- Stand-in lazygit: it writes down where it starts and with which settings, then waits for Enter.
      local bin = h.sandbox .. '/lgbin'
      seen = h.sandbox .. '/lazygit-seen'
      h.write(bin .. '/lazygit', {
        '#!/bin/sh', 'if [ "$1" = -cd ]; then echo /nonexistent; exit; fi',
        'cat "$LG_CONFIG_FILE" > "$SEEN.new"; pwd >> "$SEEN.new"; mv "$SEEN.new" "$SEEN"; read -r _',
      })
      assert(vim.uv.fs_chmod(bin .. '/lazygit', 493))
      c = h.new_child { cwd = notes, env = { PATH = bin .. ':' .. vim.env.PATH, SEEN = seen } }
    end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

local function go(name)
  c.lua('vim.cmd("silent edit! " .. ...)', { name })
  c.need(('vim.api.nvim_buf_get_name(0) == %q'):format(name), 'opened ' .. name)
end

T['Oil marks changed and new files, and leaves ignored ones unmarked'] = function()
  h.write(orders .. '/src/mod.lua', { 'return 2' })
  h.write(orders .. '/src/new.lua', { 'return 3' })
  h.write(orders .. '/src/skip.log', { 'x' })
  go(orders .. '/src/a.lua')
  h.press(c, '-', "vim.bo.filetype == 'oil' and (function() vim.cmd.redraw(); for r = 1, vim.o.lines do local t = ''; for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(r, col) end; if t:find('??', 1, true) or t:find('? ?', 1, true) then return true end end end)() == true", 'Oil marks an untracked file')
  local function marked(name)
    return c.lua([[
      vim.cmd.redraw()
      for i, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
        if l:find(..., 1, true) then
          local r, t = vim.fn.screenpos(0, i, 1).row, ''
          for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(r, col) end
          return t:sub(1, t:find(..., 1, true)):find('[M?!]') ~= nil
        end
      end
      error(... .. ' is not listed')
    ]], { name })
  end
  h.ok(marked 'mod.lua', 'no mark on the changed file')
  h.ok(marked 'new.lua', 'no mark on the new file')
  h.ok(not marked 'skip.log', 'an ignored file has a mark')
  h.press(c, ' bd', 'vim.bo.filetype ~= "oil"', 'Oil closed')
end

T['lazygit and the tree use the repository of the file or Oil folder, and lazygit refuses outside one'] = function()
  c.lua 'vim.cmd("enew"); vim.cmd("messages clear")'
  h.press(c, ' gg', "vim.fn.execute('messages'):find('No git repository here', 1, true) ~= nil", 'says that there is no repository')
  h.ok(not c.lua_get '#Snacks.terminal.list() > 0' and not vim.uv.fs_stat(seen), 'lazygit started outside a repository')
  for _, place in ipairs { shop .. '/src/a.lua', 'oil://' .. shop .. '/src/' } do
    go(place)
    h.press(c, ' gg', ('vim.uv.fs_stat(%q) ~= nil'):format(seen), 'lazygit starts from ' .. place)
    local got = vim.fn.readfile(seen)
    h.ok(got[#got] == shop, ('from %s it opened %s'):format(place, got[#got]))
    local settings = table.concat(got, '\n')
    h.ok(settings:find 'autoFetch: false' and settings:find 'autoForwardBranches: "none"' and settings:find 'method: "never"', 'settings: ' .. settings)
    vim.fn.delete(seen)
    c.api.nvim_input '<CR>'
    c.need(('vim.api.nvim_buf_get_name(0) == %q'):format(place), 'back after lazygit closes')
    h.press(c, ' e', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(shop), 'tree from ' .. place)
    c.lua 'Snacks.picker.get()[1]:close()'
    c.need('#Snacks.picker.get() == 0', 'tree closed')
  end
end

-- History: "add both" creates one.lua and two.lua, "change one" changes one.lua, "change two" changes two.lua.
-- Then one.lua is edited and new.lua is created, uncommitted. Neovim started in a folder outside the repository.
T['each Git list shows the history of the place it is opened from'] = function()
  local repo = h.repo('history', { ['src/one.lua'] = { 'local a = 1', 'local b = 2' }, ['src/two.lua'] = { 'return 2' } })
  local one = repo .. '/src/one.lua'
  local function commit(message) h.git(repo, 'commit', '-q', '-a', '-m', message) end
  h.git(repo, 'commit', '-q', '--amend', '-m', 'add both')
  h.write(one, { 'local a = 1', 'local b = 3' }); commit 'change one'
  h.write(repo .. '/src/two.lua', { 'return 3' }); commit 'change two'
  h.write(one, { 'local a = 1', 'local b = 4' })
  h.write(repo .. '/src/new.lua', { 'return 0' })
  -- What I can read in the list on the screen. The preview beside it does not count.
  c.lua [[
    function _G.list_text()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].filetype == 'snacks_picker_list' then return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n') end
      end
      return ''
    end
    function _G.list_shows(words) local t = _G.list_text(); return vim.iter(words):all(function(w) return t:find(w, 1, true) ~= nil end) end
  ]]
  local everything = { 'add both', 'change one', 'change two', 'one.lua', 'two.lua', 'new.lua' }
  local function shows(key, place, wanted)
    h.press(c, key, ('list_shows(%s)'):format(vim.inspect(wanted)), 'from ' .. place)
    local text = c.lua_get 'list_text()'
    for _, word in ipairs(everything) do
      h.ok(vim.list_contains(wanted, word) or not text:find(word, 1, true), ('%s from %s also shows "%s":\n%s'):format(key, place, word, text))
    end
    c.api.nvim_input '<Esc><Esc>'
    c.need("list_text() == ''", 'list closed')
  end
  local function refuses(key, place, reason)
    c.lua 'vim.cmd("messages clear")'
    h.press(c, key, ("vim.fn.execute('messages'):find(%q, 1, true) ~= nil"):format(reason), 'from ' .. place)
    h.ok(c.lua_get 'list_text()' == '', key .. ' opened a list from ' .. place)
  end
  c.lua 'vim.cmd("enew")'
  for _, key in ipairs { ' gf', ' gL', ' gl', ' gd', ' gs' } do refuses(key, 'outside a repository', 'No git repository here') end
  go(one)
  c.lua 'vim.api.nvim_win_set_cursor(0, { 2, 0 })'
  shows(' gl', 'one.lua', { 'add both', 'change one', 'change two' })
  shows(' gf', 'one.lua', { 'add both', 'change one' })
  shows(' gL', 'line 2', { 'add both', 'change one' })
  shows(' gd', 'one.lua', { 'one.lua' })
  shows(' gs', 'one.lua', { 'one.lua', 'new.lua' })
  go('oil://' .. repo .. '/src/')
  shows(' gl', 'a folder', { 'add both', 'change one', 'change two' })
  for _, key in ipairs { ' gf', ' gL' } do refuses(key, 'a folder', 'This window has no file') end
end

return T
