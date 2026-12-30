-- The colours live in lua/themes/. <leader>tt goes to plain Kanagawa and back, <leader>tn shows the next theme.
---@type LazySpec
return {
  'rebelot/kanagawa.nvim',
  lazy = false,
  priority = 1000, -- load the colours before the other plugins read them
  config = function() require('themes').setup() end,
}
