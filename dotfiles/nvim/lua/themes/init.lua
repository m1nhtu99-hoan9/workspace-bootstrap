-- Theme switcher on top of kanagawa.nvim.
-- A theme is lua/themes/<name>.lua, which returns a KanagawaConfig, plus a one-line colors/<name>.lua.
-- Kanagawa's compiled cache stays off: every theme would share one cache file, and it does not load faster.

local M = {}

M.names = { 'kanagawa', 'celestial', 'mayukai', 'velvet' }

local plain = 'kanagawa'
local default = 'celestial'

-- The choice for the next start: the theme to load, then the custom theme that toggle returns to.
local state_file = vim.fn.stdpath 'state' .. '/theme'

-- Each Neovim keeps its own choice, so two open windows can show different themes.
---@type string?, string
local current, custom = nil, default

---@type KanagawaConfig?
local defaults

-- Called by colors/<name>.lua. Use :colorscheme <name> everywhere else, because it also refreshes other plugins.
---@param name string
function M.load(name)
  local kanagawa = require 'kanagawa'
  -- kanagawa.setup() merges into the previous config, so a theme would keep colours of the one before it.
  ---@type KanagawaConfig
  local base = defaults or vim.deepcopy(kanagawa.config)
  defaults = base
  package.loaded['themes.' .. name] = nil
  package.loaded['themes.palette'] = nil
  kanagawa.config = vim.tbl_deep_extend('force', base, require('themes.' .. name))
  kanagawa.load 'wave'

  if name ~= plain then custom = name end
  if name ~= current then vim.fn.writefile({ name, custom }, state_file) end
  current = name
end

function M.toggle() vim.cmd.colorscheme(current == plain and custom or plain) end

function M.next()
  local index = vim.fn.index(M.names, current) + 1
  vim.cmd.colorscheme(M.names[index % #M.names + 1])
  vim.notify('Theme: ' .. current)
end

function M.setup()
  vim.keymap.set('n', '<leader>tt', M.toggle, { desc = 'Theme: toggle plain Kanagawa' })
  vim.keymap.set('n', '<leader>tn', M.next, { desc = 'Theme: next' })
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = vim.api.nvim_create_augroup('theme-reload', {}),
    pattern = vim.uv.fs_realpath(vim.fn.stdpath 'config') .. '/lua/themes/*.lua',
    desc = 'Reload the theme when one of its files is saved',
    callback = function() vim.cmd.colorscheme(current) end,
  })

  local ok, saved = pcall(vim.fn.readfile, state_file)
  ---@param name? string
  ---@return string
  local function known(name) return vim.list_contains(M.names, name) and name or default end
  current = ok and known(saved[1]) or default
  custom = ok and known(saved[2]) or default
  vim.cmd.colorscheme(current)
end

return M
