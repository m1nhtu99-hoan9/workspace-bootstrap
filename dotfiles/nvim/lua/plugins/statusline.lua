---@type LazySpec
return {
  --"echasnovski/mini.statusline",
  'nvim-mini/mini.statusline',
  -- only upgrade to stable versions
  version = '*',
  config = function()
    local bar = require 'mini.statusline'
    bar.setup {}

    local fileinfo, git, filename = bar.section_fileinfo, bar.section_git, bar.section_filename
    -- The path inside the repository. The top row names the repository, so this looks the same wherever Neovim started.
    ---@param args __statusline_args
    ---@return __statusline_section
    ---@diagnostic disable-next-line: duplicate-set-field
    bar.section_filename = function(args)
      local file = vim.bo.buftype == '' and require('config.buffer').path(0)
      local root = file and vim.fs.root(file, '.git')
      local inside = file and root and vim.fs.relpath(root, file)
      if not inside then return filename(vim.tbl_extend('force', args, { trunc_width = 0 })) end
      return (inside:gsub('%%', '%%%%')) .. '%m%r'
    end
    -- Every file I open is UTF-8 with Unix line ends, so the bar names the encoding only when it is another one.
    ---@param args __statusline_args
    ---@return __statusline_section
    ---@diagnostic disable-next-line: duplicate-set-field
    bar.section_fileinfo = function(args) return (fileinfo(args):gsub('utf%-8%[unix%] ', '')) end
    -- On a narrow screen the file name matters more than a long branch name. The width is the whole screen, not one split.
    ---@param args __statusline_args
    ---@return __statusline_section
    ---@diagnostic disable-next-line: duplicate-set-field
    bar.section_git = function(args) return git(vim.tbl_extend('force', args, { trunc_width = 100 })) end
  end,
}
