-- ============================================================
-- Core Neovim settings, leaders, options
-- https://github.com/nvim-lua/kickstart.nvim/blob/master/init.lua
-- ============================================================
do
  -- Enable faster startup by caching compiled Lua modules
  vim.loader.enable()

  -- Set <space> as the leader key
  -- See `:help mapleader`
  --  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
  -- vim.g.mapleader = ' '
  -- vim.g.maplocalleader = ' '

  -- Set to true if you have a Nerd Font installed and selected in the terminal
  vim.g.have_nerd_font = true

  -- [[ Setting options ]]
  --  See `:help vim.o`
  -- NOTE: You can change these options as you wish!
  --  For more options, you can see `:help option-list`

  do
    -- https://github.com/jakobwesthoff/nvim-from-scratch/blob/series/01/lua/config/options.lua
    vim.opt.expandtab = true -- Convert tabs to spaces
    vim.opt.shiftwidth = 2 -- Amount to indent with << and >>
    vim.opt.tabstop = 2 -- How many spaces are shown per Tab
    vim.opt.softtabstop = 2 -- How many spaces are applied when pressing Tab

    vim.opt.smarttab = true
    vim.opt.smartindent = true
    vim.opt.autoindent = true -- Keep identation from previous line
  end

  do
    -- https://github.com/radleylewis/nvim-lite/blob/b74ba75f6a133b5cd777ffbcb01d48cb0605015e/init.lua
    vim.opt.linebreak = true -- Wrap long lines between words, not in the middle of one
    vim.opt.diffopt:append 'linematch:60' -- In :diffsplit, pair up similar lines in changed blocks of up to 60 lines (default 40)
  end

  -- Make line numbers default
  vim.o.number = true
  -- You can also add relative line numbers, to help with jumping.
  --  Experiment for yourself to see if you like it!
  vim.o.relativenumber = true

  -- Signs, line number, then four empty columns, as in Zed. No line here: a vertical line always means code structure.
  -- A window without line numbers, such as help or a picker list, gets no empty columns.
  vim.o.statuscolumn = "%s%=%l%{&number || &relativenumber ? '    ' : ''}"

  -- Enable mouse mode, can be useful for resizing splits for example!
  vim.o.mouse = 'a'

  -- Don't show the mode, since it's already in the status line
  vim.o.showmode = false

  -- One status line for all splits, as in LazyVim. The line above each split names its file, see lua/plugins/dropbar.lua.
  vim.o.laststatus = 3

  -- Sync clipboard between OS and Neovim.
  --  Schedule the setting after `UiEnter` because it can increase startup-time.
  --  Remove this option if you want your OS clipboard to remain independent.
  --  See `:help 'clipboard'`
  vim.schedule(function() vim.o.clipboard = 'unnamedplus' end)

  -- Enable break indent
  vim.o.breakindent = true

  -- Enable undo/redo changes even after closing and reopening a file
  vim.o.undofile = true

  -- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
  vim.o.ignorecase = true
  vim.o.smartcase = true

  -- Keep signcolumn on by default
  vim.o.signcolumn = 'yes'

  -- Decrease update time
  vim.o.updatetime = 250

  -- Decrease mapped sequence wait time
  vim.o.timeoutlen = 300

  -- Configure how new splits should be opened
  vim.o.splitright = true
  vim.o.splitbelow = true

  -- Sets how neovim will display certain whitespace characters in the editor.
  --  See `:help 'list'`
  --  and `:help 'listchars'`
  --
  --  Notice listchars is set using `vim.opt` instead of `vim.o`
  --  It is very similar to `vim.o` but offers an interface for conveniently interacting with tables.
  --   See `:help lua-options`
  --   and `:help lua-guide-options`
  vim.o.list = true
  vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

  -- Preview substitutions live, as you type!
  vim.o.inccommand = 'split'

  -- Show which line your cursor is on
  vim.o.cursorline = true

  -- Minimal number of screen lines to keep above and below the cursor.
  vim.o.scrolloff = 10
  --- Similarly, keep a number of olines to the left/right of the cursor
  vim.opt.sidescrolloff = 10

  -- if performing an operation that would fail due to unsaved changes in the buffer (like `:q`),
  -- instead raise a dialog asking if you wish to save the current file(s)
  -- See `:help 'confirm'`
  vim.o.confirm = true

  do
    vim.opt.winborder = 'rounded'
  end
end
