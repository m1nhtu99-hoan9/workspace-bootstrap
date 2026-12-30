-- Yazi shows a parent folder, this folder and a preview side by side, to see how a project is built.
-- Oil keeps `-` and stays the place to rename and move files. `brew install yazi` installs the program.

---@type LazySpec
return {
  'mikavilpas/yazi.nvim',
  -- only upgrade to stable versions
  version = '*',
  -- yazi.nvim asks for this itself, but lazy.nvim forgets that after I go back to an older config and return.
  dependencies = { 'nvim-lua/plenary.nvim' },
  -- The plugin suggests <leader>-, which is my key to split below. y is for yazi.
  keys = {
    { '<leader>y', '<cmd>Yazi<cr>', desc = 'Yazi (this file)' },
    { '<leader>Y', function() require('yazi').yazi(nil, require('config.buffer').repo(0) or vim.uv.cwd()) end, desc = 'Yazi (root dir)' },
  },
  ---@module 'yazi'
  ---@type YaziConfig | {}
  opts = {
    open_for_directories = false, -- oil.nvim opens folders
    integrations = { grep_in_directory = 'snacks.picker', grep_in_selected_files = 'snacks.picker' },
  },
}
