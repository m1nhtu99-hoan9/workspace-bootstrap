-- ════════════════════════════════════════════════════════════════════════════
-- Persistence (session management)
-- ════════════════════════════════════════════════════════════════════════════
---@type LazySpec
return {
  'folke/persistence.nvim',
  event = 'BufReadPre',
  opts = {},
  -- The LazyVim key. LazyVim and this plugin have the same author, folke, so I expect key and plugin to stay in step.
  keys = {
    {
      '<leader>qs',
      function() require('persistence').load() end,
      desc = 'Session: restore the last one of this folder',
    },
  },
}
