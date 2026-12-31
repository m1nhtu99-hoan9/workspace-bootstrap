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
local spec = assert(vim.env.CHECK_SPEC, 'CHECK_SPEC not set')
-- A file that fails to load (a syntax error, no test set) or has no cases is red, not a silent pass.
-- Otherwise the reporter quits with the exit code of the cases.
local reporter = MiniTest.gen_reporter.stdout { group_depth = 2 }
local start = reporter.start
---@param cases table[]
reporter.start = function(cases)
  if #cases == 0 then
    io.stdout:write(('FAIL  %s has no test cases\n'):format(spec))
    vim.cmd 'cquit 1'
  end
  start(cases)
end
MiniTest.setup { execute = { reporter = reporter } }
local ok, err = xpcall(MiniTest.run_file, debug.traceback, spec)
if not ok then
  io.stdout:write(('FAIL  could not load %s\n%s\n'):format(spec, err))
  vim.cmd 'cquit 1'
end
