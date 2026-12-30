-- Treesitter setup for the `main` branch of both plugins. On `main`, `setup` ignores `ensure_installed`
-- and `highlight`, so the code here installs parsers, starts each buffer and maps the keys.
-- If a parser build fails, run `tree-sitter --version`. A missing command means: brew install tree-sitter-cli.
--
-- Upstream docs for Neovim 0.12.5 and the `main` branch:
-- Node selection with `an` and `in` (`:help v_an`):
--   https://github.com/neovim/neovim/blob/v0.12.5/runtime/doc/treesitter.txt#L610-L624
-- Where Neovim defines `an` and `in`:
--   https://github.com/neovim/neovim/blob/v0.12.5/runtime/lua/vim/_core/defaults.lua#L470-L484
-- Release note for incremental selection:
--   https://github.com/neovim/neovim/blob/v0.12.5/runtime/doc/news.txt#L409
-- The `main` branch is an incompatible rewrite:
--   https://github.com/nvim-treesitter/nvim-treesitter/blob/e5761b293d91875585ff3d96b60fb9d7d778d30a/README.md?plain=1#L13
-- Old `master` option `incremental_selection`, which older guides show:
--   https://github.com/nvim-treesitter/nvim-treesitter/blob/cf12346a3414fa1b06af75c79faebe7f76df080a/README.md?plain=1#L549-L565

-- stylua: ignore
---@type string[]
local parsers = {
  'c', 'c_sharp', 'clojure', 'cpp', 'css', 'csv', 'diff', 'dockerfile', 'editorconfig', 'eex', 'elixir',
  'go', 'graphql', 'hcl', 'heex', 'html', 'java', 'javascript', 'lean', 'lua', 'markdown', 'mermaid',
  'proto', 'python', 'rust', 'templ', 'tsv', 'tsx', 'typescript', 'vim', 'vimdoc', 'zsh'
}

---@param buf integer
---@param filetype string
local function start(buf, filetype)
  local lang = vim.treesitter.language.get_lang(filetype)
  if not (lang and vim.treesitter.language.add(lang)) then return end
  vim.treesitter.start(buf, lang)
  if vim.treesitter.query.get(lang, 'indents') then vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end

  -- Only file buffers get the keys below, because <CR> must still run a command in the `q:` window.
  if vim.bo[buf].buftype ~= '' then return end
  -- Neovim 0.12 selects syntax nodes with `an` and `in`, so each key is only an alias.
  -- <C-Space> and <BS> are the LazyVim keys. <CR> does the same, because macOS can take Ctrl+Space for itself.
  -- See docs/decisions/0001-selection-keys-follow-lazyvim.md
  for _, grow in ipairs { '<C-Space>', '<CR>' } do
    vim.keymap.set('n', grow, 'van', { buffer = buf, remap = true, desc = 'Start node selection' })
    vim.keymap.set('x', grow, 'an', { buffer = buf, remap = true, desc = 'Grow to parent node' })
  end
  vim.keymap.set('x', '<BS>', 'in', { buffer = buf, remap = true, desc = 'Shrink to child node' })
end

---@type table<string, string>
local select_keys = {
  aa = '@parameter.outer',
  ia = '@parameter.inner',
  af = '@function.outer',
  ['if'] = '@function.inner',
  ac = '@class.outer',
  ic = '@class.inner',
}

---@type table<string, table<string, string>>
local move_keys = {
  goto_next_start = { [']m'] = '@function.outer', [']]'] = '@class.outer' },
  goto_next_end = { [']M'] = '@function.outer', [']['] = '@class.outer' },
  goto_previous_start = { ['[m'] = '@function.outer', ['[['] = '@class.outer' },
  goto_previous_end = { ['[M'] = '@function.outer', ['[]'] = '@class.outer' },
}

---@type LazySpec
return {
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    build = ':TSUpdate',
    config = function()
      local group = vim.api.nvim_create_augroup('user.treesitter', { clear = true })
      -- The default Mermaid parser fails on an arrow with a quoted label, a -->|"text"| b, and then colours words inside
      -- the label as keywords. This fork can read it. It is new (December 2026), so it stays on one fixed commit.
      -- Delete this block when nvim-treesitter itself can read such a label.
      vim.api.nvim_create_autocmd('User', {
        group = group,
        pattern = 'TSUpdate',
        callback = function()
          local mermaid = require('nvim-treesitter.parsers').mermaid.install_info
          mermaid.url = 'https://github.com/grammar-grove/tree-sitter-mermaid'
          mermaid.revision = 'bd6ca68fa9fcd92a562d54e1b3f77bd07a7f44f0'
        end,
      })
      -- One request for each parser. A second request while the first still runs would block typing for up to a minute.
      ---@type table<string, async.Task>
      local installs = {}
      local startup_install = require('nvim-treesitter').install(parsers)
      for _, lang in ipairs(parsers) do
        installs[lang] = startup_install
      end
      -- Terraform files use the `hcl` parser, because the `terraform` parser does not build with Xcode 26.6 and the
      -- macOS 27.3 SDK. The cost: `var`, `local` and `module` get no colour of their own.
      vim.treesitter.language.register('hcl', { 'terraform', 'terraform-vars' })
      -- Neovim reads an empty .tf file as TinyFugue.
      vim.filetype.add { extension = { tf = 'terraform' } }
      vim.api.nvim_create_autocmd('FileType', {
        group = group,
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(args.match)
          local function attach()
            if vim.api.nvim_buf_is_valid(args.buf) then start(args.buf, args.match) end
          end
          -- The `main` branch has no `auto_install`, so a known language is installed when first opened.
          if lang and require('nvim-treesitter.parsers')[lang] and not vim.treesitter.language.add(lang) then
            installs[lang] = installs[lang] or require('nvim-treesitter').install(lang)
            installs[lang]:await(vim.schedule_wrap(attach))
          else
            attach()
          end
        end,
      })
    end,
  },
  {
    'nvim-treesitter/nvim-treesitter-textobjects',
    branch = 'main',
    dependencies = { 'nvim-treesitter/nvim-treesitter' },
    -- The Python, Rust and Vim ftplugins map ]] or ]m per buffer, which would hide the keys set in `config`.
    init = function()
      vim.g.no_python_maps = true
      vim.g.no_rust_maps = true
      vim.g.no_vim_maps = true
    end,
    config = function()
      ---@type TSTextObjects.UserConfig
      local opts = { select = { lookahead = true }, move = { set_jumps = true } }
      require('nvim-treesitter-textobjects').setup(opts)

      local select = require 'nvim-treesitter-textobjects.select'
      for lhs, capture in pairs(select_keys) do
        vim.keymap.set({ 'x', 'o' }, lhs, function() select.select_textobject(capture, 'textobjects') end, { desc = 'Select ' .. capture })
      end

      local move = require 'nvim-treesitter-textobjects.move'
      for method, keys in pairs(move_keys) do
        for lhs, capture in pairs(keys) do
          vim.keymap.set({ 'n', 'x', 'o' }, lhs, function() move[method](capture, 'textobjects') end, { desc = method .. ' ' .. capture })
        end
      end

      local swap = require 'nvim-treesitter-textobjects.swap'
      vim.keymap.set('n', '<leader>a', function() swap.swap_next '@parameter.inner' end, { desc = 'Swap with next parameter' })
      vim.keymap.set('n', '<leader>A', function() swap.swap_previous '@parameter.inner' end, { desc = 'Swap with previous parameter' })
    end,
  },
}
