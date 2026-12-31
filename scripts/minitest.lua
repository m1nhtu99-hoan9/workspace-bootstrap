-- Starts one mini.test file in this headless Neovim. tools/check.py runs it once per file:
--   CHECK_SPEC=<file> CHECK_REPO=<repo> CHECK_DATA_HOME=<installed plugins> \
--   nvim --headless --noplugin -u scripts/minitest.lua
-- The cwd is the repository root, so test files can require('tests.nvim.helpers') from here.
-- mini.test is pinned in dotfiles/nvim/lazy-lock.json; CHECK_DATA_HOME holds its install.
local repo = assert(vim.env.CHECK_REPO, 'CHECK_REPO not set')
-- So that require('tests.nvim.helpers') works wherever this Neovim was started.
package.path = repo .. '/?.lua;' .. package.path
vim.opt.rtp:prepend(assert(vim.env.CHECK_DATA_HOME, 'CHECK_DATA_HOME not set') .. '/nvim/lazy/mini.test')

local MiniTest = require 'mini.test'
MiniTest.setup { execute = { reporter = MiniTest.gen_reporter.stdout { group_depth = 2 } } }

-- A file that fails to load (a syntax error, a file without a test set) is red, not a silent pass.
-- Files that load report through the reporter, which quits with the exit code of their cases.
local spec = assert(vim.env.CHECK_SPEC, 'CHECK_SPEC not set')
local ok, err = xpcall(MiniTest.run_file, debug.traceback, spec)
if not ok then
  io.stdout:write(('FAIL  could not load %s\n%s\n'):format(spec, err))
  vim.cmd 'cquit 1'
end
