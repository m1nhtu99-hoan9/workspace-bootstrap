---@type LazySpec
return {
  -- Edits whole forms, so brackets stay balanced. In Clojure files its `af` and `if` mean the form around the cursor.
  -- https://github.com/julienvincent/nvim-paredit
  { 'julienvincent/nvim-paredit', ft = 'clojure', opts = {} },
  -- Evaluates code in a running nREPL. It finds the port in the `.nrepl-port` file of the project.
  -- https://github.com/Olical/conjure
  {
    'Olical/conjure',
    ft = 'clojure',
    init = function()
      vim.g['conjure#filetypes'] = { 'clojure' }
      -- Without this, Conjure starts its own babashka REPL, and Neovim 0.12 shows E117 when that REPL stops.
      vim.g['conjure#client#clojure#nrepl#connection#auto_repl#enabled'] = false
    end,
  },
}
