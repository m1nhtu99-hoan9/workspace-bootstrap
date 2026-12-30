-- The settings for this config live in .luarc.json, so the command-line check uses the same ones.
---@type vim.lsp.Config
return {
  cmd = { 'lua-language-server' },
  filetypes = { 'lua' },
  root_markers = { '.luarc.json', '.stylua.toml', 'stylua.toml', '.git' },
}
