-- Colours each pair of brackets by how deep it is nested. The colours come from the theme, in lua/themes/.
-- Why this one and not blink.pairs: docs/decisions/0005-brackets-and-block-line.md

-- The plugin's queries for Vimscript and C# do not fit the parsers I have. Without these two corrections, help pages and
-- Lua files with `vim.cmd [[ ]]` show an error, and C# has no bracket colours.
-- To check whether a new version of the plugin fixed it: remove `fix_queries`, run `:help linebreak` and open a C# file.
local vim_query = [[
  (list "[" @delimiter "]" @delimiter @sentinel) @container
  (dictionary "{" @delimiter "}" @delimiter @sentinel) @container
  (call_expression "(" @delimiter ")" @delimiter @sentinel) @container
  (parenthesized_expression "(" @delimiter ")" @delimiter @sentinel) @container
]]

---@return nil
local function fix_queries()
  vim.treesitter.query.set('vim', 'rainbow-delimiters', vim_query)
  for _, file in ipairs(vim.api.nvim_get_runtime_file('queries/c_sharp/rainbow-delimiters.scm', false)) do
    local query = vim.fn.readblob(file):gsub('tuple_pattern', 'parenthesized_variable_designation')
    vim.treesitter.query.set('c_sharp', 'rainbow-delimiters', query)
  end
end

---@type LazySpec
return {
  'HiPhish/rainbow-delimiters.nvim',
  version = '*',
  ---@module 'rainbow-delimiters'
  ---@type rainbow_delimiters.config
  opts = {
    highlight = {
      'RainbowDelimiterBlue',
      'RainbowDelimiterRed',
      'RainbowDelimiterOrange',
      'RainbowDelimiterGreen',
    },
  },
  config = function(_, opts)
    fix_queries()
    require('rainbow-delimiters.setup').setup(opts)
  end,
}
