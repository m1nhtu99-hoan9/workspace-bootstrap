-- Marks each file in Oil with its git status, in the two letters of `git status --short`: staged, then not staged.

-- The colours of the bars in mini.diff: green is new, blue is changed, red is gone. The groups come from Kanagawa, so
-- every theme has them.
---@type table<string, string>
local colours = {
  Added = 'diffAdded',
  Copied = 'diffAdded',
  Untracked = 'diffAdded',
  Modified = 'diffChanged',
  Renamed = 'diffChanged',
  TypeChanged = 'diffChanged',
  Deleted = 'diffRemoved',
  Unmerged = 'diffRemoved',
}

---@type LazySpec
return {
  'refractalize/oil-git-status.nvim',
  dependencies = { 'stevearc/oil.nvim' },
  lazy = false, -- Oil is not lazy either, and `nvim .` opens it at once
  opts = {
    -- When true, a repository without a first commit gets no marks, and a staged rename looks like an ignored file.
    show_ignored = false,
  },
  config = function(_, opts)
    for status, group in pairs(colours) do
      for _, column in ipairs { 'Index', 'WorkingTree' } do
        -- `default` makes the link come back after a theme switch, which clears all colours.
        vim.api.nvim_set_hl(0, 'OilGitStatus' .. column .. status, { link = group, default = true })
      end
    end
    require('oil-git-status').setup(opts)
  end,
}
