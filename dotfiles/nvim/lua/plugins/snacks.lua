-- Fuzzy picker, file explorer, lazygit, and indent guides with a violet line for the current block. The rest of snacks.nvim
-- stays off. Why: docs/decisions/0003-find-code-with-snacks-picker.md, 0005-brackets-and-block-line.md, 0009-file-tree.md,
-- 0012-open-files-tabs-and-marks.md and 0014-git-interface.md

---Lists the functions, classes and blocks of this file. Without a language server it falls back to Treesitter.
---@return nil
local function file_symbols()
  local clients = vim.lsp.get_clients { bufnr = 0, method = 'textDocument/documentSymbol' }
  if #clients > 0 then
    Snacks.picker.lsp_symbols()
  else
    Snacks.picker.treesitter()
  end
end

---Closes the open file and keeps its split. In an Oil window it closes Oil, because the float would stay behind.
---@return nil
local function close_file()
  if vim.bo.filetype == 'oil' then
    require('oil').close()
  else
    Snacks.bufdelete()
  end
end

---Lists the marks A to Z, which work across files. The small letters and Neovim's own marks stay out.
---@return nil
local function file_marks()
  Snacks.picker.marks {
    ['local'] = false,
    ---@param item snacks.picker.finder.Item
    ---@return snacks.picker.finder.Item|false
    transform = function(item) return item.label and item.label:match '^[A-Z]$' and item or false end,
  }
end

---Returns the git root for the current file or Oil folder, or the working directory when outside git.
---@return string
local function project_root() return require('config.buffer').repo(0) or assert(vim.uv.cwd()) end

---Returns a key handler that runs `open` with the repository of the current file or Oil folder, or warns outside one.
---Outside a repository lazygit offers to create one around all projects, and the git pickers fail.
---@param open fun(repo: string): nil
---@return fun(): nil
local function in_repo(open)
  return function()
    local repo = require('config.buffer').repo(0)
    if repo then
      open(repo)
    else
      vim.notify('No git repository here. Open a file from one, then try again.', vim.log.levels.WARN)
    end
  end
end

---Returns a key handler that runs `open` only when the current window holds a file inside a repository.
---@param open fun(repo: string): nil
---@return fun(): nil
local function in_repo_file(open)
  return in_repo(function(repo)
    local name = require('config.buffer').path(0)
    if name and vim.bo.buftype ~= 'nofile' then
      open(repo)
    else
      vim.notify('This window has no file. Open a file, then try again.', vim.log.levels.WARN)
    end
  end)
end

---Unfolds the directory under the cursor up to four levels deep, capped so large trees stay responsive.
---@param picker snacks.Picker
---@param item? snacks.picker.Item
---@return nil
local function expand_levels(picker, item)
  if not item then return end
  local tree = require 'snacks.explorer.tree'
  local actions = require 'snacks.explorer.actions'
  local opts = picker.opts --[[@as snacks.picker.explorer.Config]]
  local start = tree:find(tree:dir(item.file))
  local filter = tree:filter {
    hidden = opts.hidden,
    ignored = opts.ignored,
    exclude = opts.exclude,
    include = opts.include,
  }
  local max_depth, max_dirs = 4, 100
  local opened = 0

  ---@param node snacks.picker.explorer.Node
  ---@param depth integer
  ---@return nil
  local function open_dir(node, depth)
    if depth > max_depth or opened >= max_dirs or not node.dir then return end
    node.open = true
    tree:expand(node)
    opened = opened + 1
    for _, child in pairs(node.children) do
      if child.dir and filter(child) then open_dir(child, depth + 1) end
    end
  end

  open_dir(start, 0)
  actions.update(picker, { target = start.path, refresh = true })
end

---@type table<string, string>
local preview_keys = { J = 'preview_scroll_down', K = 'preview_scroll_up' }
---@type table<string, string>
local buffer_keys = { d = 'bufdelete' }
---@type table<string, string>
local explorer_keys = { L = 'explorer_expand_levels' }

---@type LazySpec
return {
  'folke/snacks.nvim',
  -- only upgrade to stable versions
  version = '*',
  lazy = false, -- the picker counts how often I open a file, so it must run from the start
  ---@module 'snacks'
  ---@type snacks.Config
  opts = {
    explorer = {
      replace_netrw = false, -- oil.nvim still owns directory buffers and `-`
    },
    lazygit = {
      config = {
        git = { autoFetch = false, autoForwardBranches = 'none' }, -- it changes branches only when I ask
        update = { method = 'never' }, -- mise pins the version
      },
    },
    indent = {
      indent = { char = '▎' },
      animate = { enabled = false },
      scope = {
        char = '╎',
        -- The Clojure parser labels every nested form `value`. Without it here, the line always marks the top-level form.
        treesitter = { field_blocks = { 'local_declaration', 'value' } },
        -- In prose the line would mark a paragraph or a blank line under a heading, and look like a cursor.
        filter = function(buf) return vim.bo[buf].buftype == '' and not vim.list_contains({ 'markdown', 'text' }, vim.bo[buf].filetype) end,
      },
    },
    picker = {
      layout = { preset = 'ivy', cycle = false },
      matcher = { frecency = true }, -- files I open often come first
      win = { input = { keys = preview_keys }, list = { keys = preview_keys } },
      sources = {
        explorer = {
          hidden = true,
          exclude = { '.git' }, -- hide .git folders when browsing a parent folder above several repos
          matcher = { fuzzy = true }, -- fuzzy search inside the tree while keeping parent folders
          actions = { explorer_expand_levels = expand_levels },
          win = { list = { keys = explorer_keys } },
        },
        files = {
          hidden = true,
          debug = { scores = true }, -- the number on the left is why a file comes first
          matcher = { sort_empty = true }, -- files I open often come first before I type, too
        },
        grep = { hidden = true },
        buffers = {
          on_show = function() vim.cmd.stopinsert() end, -- start in normal mode, so j, k and d work at once
          win = { input = { keys = buffer_keys }, list = { keys = buffer_keys } },
        },
        -- `def` is a variable for clojure-lsp, and the default filter hides variables.
        lsp_symbols = { filter = { clojure = true } },
      },
    },
  },
  -- The LazyVim keys, plus gO, which is Neovim's own key for the symbols of a file.
  keys = {
    { '<leader><space>', function() Snacks.picker.files() end, desc = 'Find files' },
    { '<leader>,', function() Snacks.picker.buffers() end, desc = 'Open buffers' },
    { '<leader>bd', close_file, desc = 'Close this file, keep the split' },
    { '<leader>bo', function() Snacks.bufdelete.other() end, desc = 'Close the other files' },
    { '<leader>wm', function() Snacks.zen.zoom() end, desc = 'This split in full size, and back' },
    { '<leader>/', function() Snacks.picker.grep() end, desc = 'Search text in all files' },
    { '<leader>e', function() Snacks.explorer { cwd = project_root() } end, desc = 'Explorer (root dir)' },
    { '<leader>fe', function() Snacks.explorer { cwd = project_root() } end, desc = 'Explorer (root dir)' },
    { '<leader>gg', in_repo(function(repo) Snacks.lazygit { cwd = repo } end), desc = 'Lazygit (this repository)' },
    { '<leader>gd', in_repo(function(repo) Snacks.picker.git_diff { cwd = repo } end), desc = 'Git diff (hunks)' },
    { '<leader>gf', in_repo_file(function(repo) Snacks.picker.git_log_file { cwd = repo } end), desc = 'Git log (this file)' },
    { '<leader>gL', in_repo_file(function(repo) Snacks.picker.git_log_line { cwd = repo } end), desc = 'Git log (this line)' },
    { '<leader>gl', in_repo(function(repo) Snacks.picker.git_log { cwd = repo } end), desc = 'Git log (this repository)' },
    { '<leader>gs', in_repo(function(repo) Snacks.picker.git_status { cwd = repo } end), desc = 'Git status' },
    { '<leader>E', function() Snacks.explorer { cwd = vim.uv.cwd() } end, desc = 'Explorer (cwd)' },
    { '<leader>fE', function() Snacks.explorer { cwd = vim.uv.cwd() } end, desc = 'Explorer (cwd)' },
    { '<leader>fr', function() Snacks.picker.recent() end, desc = 'Recent files' },
    { '<leader>sk', function() Snacks.picker.keymaps() end, desc = 'Search keymaps' },
    { '<leader>sm', file_marks, desc = 'Marks A to Z' },
    { '<leader>sR', function() Snacks.picker.resume() end, desc = 'Reopen the last search' },
    { '<leader>ss', file_symbols, desc = 'Symbols in this file' },
    { 'gO', file_symbols, desc = 'Symbols in this file' },
  },
}
