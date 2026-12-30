vim.keymap.set('n', '-', '<cmd>Oil --float<CR>', { desc = 'Open Oil file browser (float)' })

---Copies the path of the current file to the system clipboard and shows what was copied.
---@param modifier string how to shorten the path, see `:help filename-modifiers`
---@return nil
local function copy_path(modifier)
  local name = require('config.buffer').path(0)
  if not name or vim.bo.buftype == 'nofile' then
    vim.notify('Nothing copied: this window has no file', vim.log.levels.WARN)
    return
  end
  local path = vim.fn.fnamemodify(name, modifier)
  vim.fn.setreg('+', path)
  vim.notify('Copied ' .. path)
end

-- LazyVim has no key for this, and leaves both of these free. ':.' keeps the full path of a file outside the working directory.
vim.keymap.set('n', '<leader>fy', function() copy_path ':.' end, { desc = 'Copy relative file path' })
vim.keymap.set('n', '<leader>fY', function() copy_path ':p' end, { desc = 'Copy absolute file path' })

-- The LazyVim keys for open files (buffers) and splits. In the file tree, H, L, Ctrl-j and Ctrl-k keep the tree's own meaning.
vim.keymap.set('n', '<S-h>', '<cmd>bprevious<cr>', { desc = 'Previous open file' })
vim.keymap.set('n', '<S-l>', '<cmd>bnext<cr>', { desc = 'Next open file' })
vim.keymap.set('n', '<leader>|', '<C-w>v', { desc = 'Split right' })
vim.keymap.set('n', '<leader>-', '<C-w>s', { desc = 'Split below' })
vim.keymap.set('n', '<C-h>', '<C-w>h', { desc = 'Go to the left split' })
vim.keymap.set('n', '<C-j>', '<C-w>j', { desc = 'Go to the split below' })
vim.keymap.set('n', '<C-k>', '<C-w>k', { desc = 'Go to the split above' })
vim.keymap.set('n', '<C-l>', '<C-w>l', { desc = 'Go to the right split' })
-- Ctrl-l is Neovim's own key to clear the search highlight, so <Esc> does that now, as in LazyVim.
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<cr>', { desc = 'Clear the search highlight' })
