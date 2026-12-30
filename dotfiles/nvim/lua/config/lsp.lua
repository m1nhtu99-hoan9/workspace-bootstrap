-- Language servers. Each one has a file in lsp/, and mise installs the programs (see README.md).

-- Servers also send colours, which would replace the Treesitter colours that my themes are tuned for.
vim.lsp.semantic_tokens.enable(false)

vim.lsp.enable { 'lua_ls', 'clojure_lsp', 'terraformls', 'tsc' }

-- gd is Vim's text search inside one file. Where a server runs, it asks the server instead, as in LazyVim.
-- One result opens at once. Several open in a picker, where Ctrl-] would take the first one without asking.
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp-keys', {}),
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method 'textDocument/definition' then
      vim.keymap.set('n', 'gd', function() Snacks.picker.lsp_definitions() end, { buffer = event.buf, desc = 'Go to the definition' })
    end
  end,
})
