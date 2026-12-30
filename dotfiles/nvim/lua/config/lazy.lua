-- Clone lazy.nvim on the first launch.
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
local first_launch = not vim.uv.fs_stat(lazypath)
if first_launch then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { 'Failed to clone lazy.nvim:\n', 'ErrorMsg' },
      { out, 'WarningMsg' },
      { '\nPress any key to exit...' },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Neovim expands <leader> when a key is mapped, so both leaders are set before any plugin loads.
vim.g.mapleader = ' '
vim.g.maplocalleader = '\\'

require 'config.options'

-- By default lazy.nvim downloads a new plugin before I can type, which looks like a hang when the network is slow.
-- So this Neovim skips a plugin that is not on disk yet, and a second Neovim without a window installs it.
-- The first launch still waits, because nothing works without the plugins.
local may_wait = first_launch or vim.env.NVIM_INSTALL_PLUGINS == '1'
local missing = {} ---@type table<string, boolean> plugin names

---@param plugin LazyPlugin
---@return boolean
local function is_ready(plugin)
  -- lazy.nvim keeps this marker file beside a plugin while it downloads. An interrupted download leaves the marker, or a
  -- folder without the file list of git (the index).
  local marker = plugin.dir .. '.cloning'
  if vim.uv.fs_stat(plugin.dir .. '/.git/index') and not vim.uv.fs_stat(marker) then return true end
  if may_wait then
    -- With the marker, lazy.nvim deletes a broken folder and downloads the plugin again.
    if vim.uv.fs_stat(plugin.dir) then vim.fn.writefile({}, marker) end
  else
    missing[plugin.name] = true
  end
  return may_wait
end

local log_file = vim.fn.stdpath 'state' .. '/plugin-install.log'

-- Runs in the second Neovim. A plugin folder can exist after a failed checkout or build, so this asks lazy.nvim for the
-- result of each task. The first line of the log is the list of failed plugins.
---@return nil
local function report_and_quit()
  local failed, details = {}, {} ---@type string[], string[]
  for _, plugin in ipairs(require('lazy').plugins()) do
    for _, task in ipairs(plugin._.tasks or {}) do
      if task:has_errors() then
        if failed[#failed] ~= plugin.name then failed[#failed + 1] = plugin.name end
        vim.list_extend(details, { '', '## ' .. plugin.name .. ': ' .. task.name })
        vim.list_extend(details, vim.split(task:output(), '\n'))
      end
    end
  end
  if #failed == 0 then vim.cmd 'quitall!' end
  vim.fn.writefile(vim.list_extend({ table.concat(failed, ', ') }, details), log_file)
  vim.cmd 'cquit 1'
end

---@param result vim.SystemCompleted
---@return nil
local function show_result(result)
  if result.code == 0 and result.signal == 0 then
    vim.notify 'Plugins installed. Restart Neovim to use them.'
    return
  end
  if result.code == 75 then -- the lock is taken, see install_missing
    vim.notify 'Another Neovim is installing plugins. Restart this one when that is done.'
    return
  end
  local has_log, log = pcall(vim.fn.readfile, log_file, '', 1)
  local reason = has_log and log[1] .. '\nDetails: ' .. log_file or 'the installer stopped early'
  vim.notify('Plugin install failed: ' .. reason .. '\nThe next start tries again.', vim.log.levels.ERROR)
end

---@return nil
local function install_missing()
  if vim.tbl_isempty(missing) then return end
  vim.notify('Installing in the background: ' .. table.concat(vim.tbl_keys(missing), ', '))
  -- Two installers delete each other's half-finished downloads, so lockf (macOS) or flock (Linux) lets only one run and
  -- gives the second one exit code 75. The kernel frees the lock when the installer ends, also after a crash.
  local lock = vim.fn.stdpath 'data' .. '/plugin-install.lock'
  local command = vim.fn.executable 'lockf' == 1 and { 'lockf', '-k', '-s', '-t', '0', lock, vim.v.progpath, '--headless' }
    or { 'flock', '-n', '-E', '75', lock, vim.v.progpath, '--headless' }
  vim.system(command, { env = { NVIM_INSTALL_PLUGINS = '1' } }, vim.schedule_wrap(show_result))
end

---@type LazyConfig
local lazy_opts = {
  spec = {
    -- without this, nothing in "../plugins" takes effect
    { import = 'plugins' },
  },
  defaults = { cond = is_ready },
  install = { missing = may_wait, colorscheme = { 'kanagawa-wave' } },
  headless = { process = false }, -- when true, lazy.nvim forgets that a git or build command failed
  git = { timeout = 300 }, -- seconds; the default of 120 is too short for a slow network
  -- The checker downloads from every plugin in the background, in every open Neovim. `:Lazy check` does it when I ask.
  checker = { enabled = false },
  performance = {
    rtp = {
      disabled_plugins = {
        'tutor',
      },
    },
  },
}
-- Only the installer that holds the lock may remove the old log, because all Neovims share this file.
if vim.env.NVIM_INSTALL_PLUGINS == '1' then vim.fn.delete(log_file) end
require('lazy').setup(lazy_opts)
if vim.env.NVIM_INSTALL_PLUGINS == '1' then report_and_quit() end
vim.api.nvim_create_autocmd('User', { pattern = 'VeryLazy', once = true, callback = install_missing })

require 'config.keymaps'
require 'config.lsp'
