local M = {}

---The path of a buffer's file, or nil when its name is not a path.
---Oil, Git and terminal buffers have names such as oil:///folder. For such a name `vim.fs.root` does not fail: it looks
---from the folder where Neovim started, so it names the wrong repository. 'buftype' does not help, because Oil sets it late.
---@param buf integer
---@return string?
function M.path(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name ~= '' and not name:find '^%a[%w+.-]*://' then return name end
end

---The repository of a buffer: of its file, or of the folder that Oil shows. Any other buffer, such as the empty one at
---the start, counts as the folder where Neovim started. Nil when that place is in no repository.
---@param buf integer
---@return string?
function M.repo(buf)
  local is_oil = vim.api.nvim_buf_get_name(buf):find '^oil://'
  local place = is_oil and require('oil').get_current_dir(buf) or M.path(buf) or vim.fn.getcwd()
  return vim.fs.root(place, '.git')
end

return M
