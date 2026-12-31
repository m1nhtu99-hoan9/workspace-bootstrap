-- mini.diff, mini-git, lazygit and Oil with them: the hunk keys, the marks, the lists and the repository each key uses.
local h = require 'tests.nvim.helpers'
local MiniTest = require 'mini.test'

local fx, c, seen

local T = MiniTest.new_set {
  hooks = {
    pre_once = function()
      fx = h.fixtures()
      -- Stand-in lazygit: it writes down where it starts and with which settings, then waits for Enter.
      local bin = fx.sandbox .. '/lgbin'
      seen = fx.sandbox .. '/lazygit-seen'
      h.write(bin .. '/lazygit', {
        '#!/bin/sh', 'if [ "$1" = -cd ]; then echo /nonexistent; exit; fi',
        'cat "$LG_CONFIG_FILE" > "$SEEN.new"; pwd >> "$SEEN.new"; mv "$SEEN.new" "$SEEN"; read -r _',
      })
      assert(vim.uv.fs_chmod(bin .. '/lazygit', 493))
      c = h.new_child { cwd = fx.shop, args = { fx.shop .. '/src/a.lua' }, env = { PATH = bin .. ':' .. vim.env.PATH, SEEN = seen } }
      h.setup_t(c, fx.shop)
      -- A reload before mini.diff has read the index switches its marks off for that buffer.
      c.need('(MiniDiff.get_buf_data(0) or {}).ref_text ~= nil', 'mini.diff read the index')
    end,
    pre_case = function() c.lua '_T.reset()' end,
    post_once = function()
      if c then c.stop() end
    end,
  },
}

local function go(name)
  c.lua('vim.cmd("silent edit! " .. ...)', { name })
  c.need(('vim.api.nvim_buf_get_name(0) == %q'):format(name), 'opened ' .. name)
end

T['the hunk keys walk, show, reset and stage the changes'] = function()
  c.lua("vim.api.nvim_buf_set_lines(0,2,3,false,{'  local xylophone_alpha = alpha + 1'}); vim.api.nvim_buf_set_lines(0,8,9,false,{'  return x * y + 1'})")
  c.need('MiniDiff.get_buf_data(0) ~= nil and MiniDiff.get_buf_data(0).summary.n_ranges == 2', 'mini.diff marks 2 changed places')
  h.contracts(c, {
    { 'git-next',    ']h',   '_T.row() == 3', '_T.go(1)' },
    { 'git-last',    ']H',   '_T.row() == 9' },
    { 'git-prev',    '[h',   '_T.row() == 3' },
    { nil,           ']H',   '_T.row() == 9' },
    { 'git-first',   '[H',   '_T.row() == 3' },
    { 'git-overlay', ' go',  'MiniDiff.get_buf_data(0).overlay == true' },
    { nil,           ' go',  'MiniDiff.get_buf_data(0).overlay == false' },
    { 'git-reset',   'gHgh', "_T.line(9) == '  return x * y'", '_T.go(9)' },
    { 'git-stage',   'ghgh', 'MiniDiff.get_buf_data(0).summary.n_ranges == 0', '_T.go(3)' },
  })
  h.ok(h.git(fx.shop, 'diff', '--cached'):find 'alpha %+ 1' ~= nil, 'staged')
  h.git(fx.shop, 'reset', '-q', 'HEAD', '--', 'src/a.lua')
end

T['the sign column marks changed, added and removed lines'] = function()
  c.lua("vim.g.disable_autoformat = true; vim.cmd('silent edit ' .. ... .. '/src/signs.lua')", { fx.later })
  c.need('MiniDiff.get_buf_data(0) ~= nil and MiniDiff.get_buf_data(0).ref_text ~= nil', 'mini.diff read the index')
  c.lua("vim.api.nvim_buf_set_lines(0, 1, 2, false, { 'local two = 2' }); vim.api.nvim_buf_set_lines(0, 6, 7, false, {}); vim.api.nvim_buf_set_lines(0, -1, -1, false, { 'return 1' })")
  c.need('MiniDiff.get_buf_data(0).summary.n_ranges == 3', 'mini.diff sees 3 places')
  local function line(n) return c.row(c.lua('return vim.fn.screenpos(0, ..., 1).row', { n })).text end
  h.ok(vim.startswith(line(2), '▎') and vim.startswith(line(12), '▎'), 'bar beside changed and added lines: ' .. line(2))
  h.ok(vim.startswith(line(6), '▁') or vim.startswith(line(7), '▁'), 'mark where a line was removed')
  c.lua 'vim.cmd("silent edit!")'
end

T['Oil shows the staged and the unstaged state of each file'] = function()
  h.write(fx.later .. '/src/mod.lua', { 'return 2' })
  h.write(fx.later .. '/src/staged.lua', { 'return 2' })
  h.git(fx.later, 'add', 'src/staged.lua')
  h.write(fx.later .. '/src/new.lua', { 'return 3' })
  h.write(fx.later .. '/src/skip.log', { 'x' })
  go(fx.later .. '/src/a.lua')
  h.press(c, '-', "vim.bo.filetype == 'oil' and (function() vim.cmd.redraw(); for r = 1, vim.o.lines do local t = ''; for col = 1, vim.o.columns do t = t .. vim.fn.screenstring(r, col) end; if t:find('??', 1, true) or t:find('? ?', 1, true) then return true end end end)() == true", 'Oil marks an untracked file')
  local function mark(name)
    local at = c.lua("local w = vim.api.nvim_win_get_position(0); for i, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do if l:find(..., 1, true) then return { vim.fn.screenpos(0, i, 1).row, w[2] } end end", { name })
    h.ok(at ~= vim.NIL and at, name .. ' is not listed')
    local text = c.row(at[1]).text
    local first = text:find '[M?!]'
    return first and first < text:find(name, 1, true) and first, text
  end
  local staged, unstaged = mark 'staged.lua', mark 'mod.lua'
  h.ok(staged and unstaged and staged < unstaged, 'staged mark left of the unstaged one')
  h.ok(mark 'new.lua', 'untracked mark')
  h.ok(not mark 'skip.log', 'an ignored file has no mark')
  h.press(c, ' bd', 'vim.bo.filetype ~= "oil"', 'Oil closed')
end

T['lazygit and the tree use the repository of the file or Oil folder, and refuse outside one'] = function()
  c.lua('vim.fn.chdir(...)', { fx.notes })
  c.lua 'vim.cmd("enew"); vim.cmd("messages clear")'
  h.press(c, ' gg', "vim.fn.execute('messages'):find('No git repository here', 1, true) ~= nil", 'says that there is no repository')
  h.ok(not c.lua 'return #Snacks.terminal.list() > 0' and not vim.uv.fs_stat(seen), 'lazygit started outside a repository')
  for _, place in ipairs { fx.shop .. '/src/a.lua', 'oil://' .. fx.shop .. '/src/' } do
    go(place)
    h.press(c, ' gg', ('vim.uv.fs_stat(%q) ~= nil'):format(seen), 'lazygit starts from ' .. place)
    local got = vim.fn.readfile(seen)
    h.ok(got[#got] == fx.shop, ('from %s it opened %s'):format(place, got[#got]))
    local settings = table.concat(got, '\n')
    h.ok(settings:find 'autoFetch: false' and settings:find 'autoForwardBranches: "none"' and settings:find 'method: "never"', 'settings: ' .. settings)
    vim.fn.delete(seen)
    c.input '<CR>'
    c.need(('vim.api.nvim_buf_get_name(0) == %q'):format(place), 'back after lazygit closes')
    h.press(c, ' e', ('#Snacks.picker.get() == 1 and Snacks.picker.get()[1]:cwd() == %q'):format(fx.shop), 'tree from ' .. place)
    c.lua 'Snacks.picker.get()[1]:close()'
    c.need('#Snacks.picker.get() == 0', 'tree closed')
  end
end

-- The history that the five Git lists show: "add both" creates one.lua and two.lua, "change one" changes line 2 of
-- one.lua, "change two" changes two.lua. Then line 2 of one.lua is edited and new.lua is created, uncommitted.
T['the five Git lists show the history of the place they are opened from'] = function()
  local repo = fx.sandbox .. '/history'
  local one, two = repo .. '/src/one.lua', repo .. '/src/two.lua'
  local function commit(message) h.git(repo, 'add', '.'); h.git(repo, 'commit', '-q', '-m', message) end
  h.write(one, { 'local a = 1', 'local b = 2' })
  h.write(two, { 'return 2' })
  h.git(repo, 'init', '-q', '-b', 'main'); commit 'add both'
  h.write(one, { 'local a = 1', 'local b = 3' }); commit 'change one'
  h.write(two, { 'return 3' }); commit 'change two'
  h.write(one, { 'local a = 1', 'local b = 4' })
  h.write(repo .. '/src/new.lua', { 'return 0' })
  c.lua('vim.fn.chdir(...)', { fx.notes }) -- Neovim started in another folder, as it does in my terminal
  c.lua 'vim.cmd("enew")'
  -- What I can read in the list on the screen. The preview beside it does not count.
  c.lua [[
    function _G.list_text()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].filetype == 'snacks_picker_list' then return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n') end
      end
      return ''
    end
    function _G.list_shows(words)
      local text = _G.list_text()
      return vim.iter(words):all(function(word) return text:find(word, 1, true) ~= nil end)
    end
  ]]
  local everything = { 'add both', 'change one', 'change two', 'one.lua', 'two.lua', 'new.lua' }
  local function shows(key, place, wanted)
    h.press(c, key, ('list_shows(%s)'):format(vim.inspect(wanted)), 'from ' .. place)
    local text = c.lua 'return list_text()'
    for _, word in ipairs(everything) do
      h.ok(vim.list_contains(wanted, word) or not text:find(word, 1, true), ('%s from %s also shows "%s":\n%s'):format(key, place, word, text))
    end
    c.input '<Esc><Esc>'
    c.need("list_text() == ''", 'list closed')
  end
  local function refuses(key, place, reason)
    c.lua 'vim.cmd("messages clear")'
    h.press(c, key, ("vim.fn.execute('messages'):find(%q, 1, true) ~= nil"):format(reason), 'from ' .. place)
    h.ok(c.lua 'return list_text()' == '', key .. ' opened a list from ' .. place)
  end
  for _, key in ipairs { ' gf', ' gL', ' gl', ' gd', ' gs' } do refuses(key, 'outside a repository', 'No git repository here') end
  go(one)
  c.lua 'vim.api.nvim_win_set_cursor(0, { 2, 0 })'
  shows(' gl', 'one.lua', { 'add both', 'change one', 'change two' })
  shows(' gf', 'one.lua', { 'add both', 'change one' })
  shows(' gL', 'line 2', { 'add both', 'change one' })
  shows(' gd', 'one.lua', { 'one.lua' })
  shows(' gs', 'one.lua', { 'one.lua', 'new.lua' })
  c.lua 'vim.api.nvim_win_set_cursor(0, { 1, 0 })'
  shows(' gL', 'line 1', { 'add both' })
  go('oil://' .. repo .. '/src/')
  shows(' gl', 'a folder', { 'add both', 'change one', 'change two' })
  shows(' gs', 'a folder', { 'one.lua', 'new.lua' })
  for _, key in ipairs { ' gf', ' gL' } do refuses(key, 'a folder', 'This window has no file') end
end

return T
