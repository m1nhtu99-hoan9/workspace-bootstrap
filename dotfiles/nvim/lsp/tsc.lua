---@type vim.lsp.Config
return {
  cmd = { 'tsc-lsp', '--lsp', '--stdio' },
  filetypes = { 'typescript', 'typescriptreact' },
  -- A workspace lockfile keeps packages on one server even when each package has a tsconfig.
  root_markers = { { 'package-lock.json', 'bun.lock', 'bun.lockb', 'pnpm-lock.yaml', 'yarn.lock' }, 'tsconfig.json', 'package.json', '.git' },
}
