-- Gives the status bar the git branch. lua/plugins/statusline.lua shows it, and mini.diff counts the changed lines.

---Turns `main ( M)` into `main`, because mini.diff already shows whether the file changed. A merge stays: `main|merge`.
---@param event vim.api.keyset.create_autocmd.callback_args
---@return nil
local function show_branch(event)
  local summary = vim.b[event.buf].minigit_summary_string or ''
  vim.b[event.buf].minigit_summary_string = (summary:gsub(' %(..%)$', ''))
end

---@type LazySpec
return {
  'nvim-mini/mini-git',
  main = 'mini.git',
  -- only upgrade to stable versions
  version = '*',
  event = { 'BufReadPost', 'BufNewFile' },
  cmd = 'Git',
  init = function() vim.api.nvim_create_autocmd('User', { pattern = 'MiniGitUpdated', callback = show_branch }) end,
  opts = {},
}
