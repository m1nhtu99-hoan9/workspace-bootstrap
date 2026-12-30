---@type LazySpec
return {
  'folke/which-key.nvim',
  event = 'VeryLazy',
  ---@type wk.Opts
  opts = {
    preset = 'helix', -- a box in the corner, as in LazyVim, so more of the code stays visible
    -- Names only, no keys. Without them the box says "+3 keymaps", or the Lua call behind one of Neovim's own keys.
    spec = {
      { '<leader>b', group = 'buffer' },
      { '<leader>c', group = 'code', mode = { 'n', 'x' } },
      { '<leader>f', group = 'file/find' },
      { '<leader>g', group = 'git' },
      { '<leader>q', group = 'quit/session' },
      { '<leader>s', group = 'search' },
      { '<leader>t', group = 'theme' },
      { '<leader>w', group = 'windows' },
      { '[', group = 'prev' },
      { ']', group = 'next' },
      { 'gr', group = 'language server' },
      { 'gra', desc = 'Quick fix', mode = { 'n', 'x' } },
      { 'gri', desc = 'Implementations' },
      { 'grn', desc = 'Rename' },
      { 'grr', desc = 'References' },
      { 'grt', desc = 'Type definition' },
      { 'grx', desc = 'Run code lens' },
    },
  },
  keys = {
    {
      '<leader>?',
      function() require('which-key').show { global = false } end,
      desc = 'Buffer Local Keymaps (which-key)',
    },
    -- The LazyVim key. After it, `<` `<` `<` makes a split narrower without Ctrl-w each time.
    {
      '<C-w><Space>',
      function() require('which-key').show { keys = '<C-w>', loop = true } end,
      desc = 'Window keys that stay open until Esc',
    },
  },
}
