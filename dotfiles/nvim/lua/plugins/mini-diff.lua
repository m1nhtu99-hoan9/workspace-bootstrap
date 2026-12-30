-- Marks changed lines against the git index. The overlay colours come from lua/themes/palette.lua.
-- Why this one and not gitsigns.nvim: docs/decisions/0002-git-marks-with-mini-diff.md

---@type LazySpec
return {
  'nvim-mini/mini.diff',
  -- only upgrade to stable versions
  version = '*',
  event = { 'BufReadPost', 'BufNewFile' },
  keys = {
    { '<leader>go', function() require('mini.diff').toggle_overlay(0) end, desc = 'Git: toggle diff overlay' },
  },
  opts = {
    view = {
      -- The default colours the line numbers, because they are on. I want a bar on the left, as in VSCode.
      style = 'sign',
      signs = { add = '▎', change = '▎', delete = '▁' },
    },
  },
}
