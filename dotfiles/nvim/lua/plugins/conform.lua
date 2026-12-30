---@type conform.FiletypeFormatter
local typescript = { 'biome', 'oxfmt', 'configured_prettier', stop_after_first = true, lsp_format = 'never' }

---@type LazySpec
return {
  -- Formatting: Conform.nvim configuration
  'stevearc/conform.nvim',
  event = { 'BufWritePre' },
  cmd = { 'ConformInfo' },
  keys = {
    {
      '<leader>cf',
      function()
        ---@param err? string
        ---@param did_edit? boolean
        local function report(err, did_edit)
          if not err and did_edit then vim.notify('Formatted', vim.log.levels.INFO) end
        end
        require('conform').format({ async = true }, report)
      end,
      mode = { 'n', 'v' },
      desc = 'Format',
    },
  },
  ---@module "conform"
  ---@type conform.setupOpts
  opts = {
    formatters_by_ft = {
      -- Clojure and EDN. Do not use zprint: on macOS that name belongs to a system tool.
      clojure = { 'cljfmt' },

      -- HCL. `terraform fmt` reads from stdin here, so it also formats plain .hcl files.
      terraform = { 'terraform_fmt' },
      ['terraform-vars'] = { 'terraform_fmt' },
      hcl = { 'terraform_fmt' },
      -- Go
      go = { 'goimports', 'gofmt' },

      -- Lua
      lua = { 'stylua' },

      -- Web technologies
      javascript = { 'prettier' },
      javascriptreact = { 'prettier' },
      typescript = typescript,
      typescriptreact = typescript,
      json = { 'prettier' },
      jsonc = { 'prettier' },
      yaml = { 'prettier' },
      markdown = { 'prettier' },
      html = { 'prettier' },
      css = { 'prettier' },
      scss = { 'prettier' },

      -- Python
      python = { 'isort', 'black' },
      -- Shell
      sh = { 'shfmt' },
      bash = { 'shfmt' },

      -- Other
      rust = { 'rustfmt' },
      zig = { 'zigfmt' },
    },
    formatters = {
      configured_prettier = { inherit = 'prettier', require_cwd = true },
      biome = { require_cwd = true },
      oxfmt = {
        require_cwd = true,
        -- A Vite config alone does not opt the project into Oxfmt.
        cwd = function(_, ctx) return vim.fs.root(ctx.dirname, { '.oxfmtrc.json', '.oxfmtrc.jsonc', 'oxfmt.config.ts', 'oxfmt.config.mts' }) end,
      },
    },
    default_format_opts = {
      lsp_format = 'fallback',
    },
    ---@param buf integer
    ---@return conform.FormatOpts?
    format_on_save = function(buf)
      if not vim.g.disable_autoformat and not vim.b[buf].disable_autoformat then return { timeout_ms = 3000 } end -- as LazyVim, so a slow formatter still finishes
    end,
  },
  init = function()
    -- local function toggle(scope, name)
    --     scope.disable_autoformat = not scope.disable_autoformat
    --     local state = scope.disable_autoformat and "disabled" or "enabled"
    --     vim.notify("Format on save " .. state .. " (" .. name .. ")")
    -- end
    -- vim.keymap.set("n", "<leader>uf", function()
    --     toggle(vim.b, "buffer")
    -- end, { desc = "Toggle Format on Save (Buffer)" })
    -- vim.keymap.set("n", "<leader>uF", function()
    --     toggle(vim.g, "global")
    -- end, { desc = "Toggle Format on Save (Global)" })
    -- vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
  end,
}
