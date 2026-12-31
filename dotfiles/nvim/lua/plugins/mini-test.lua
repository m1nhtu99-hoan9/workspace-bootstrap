-- The test framework for tests/nvim/test_*.lua. `tools/check.py --only nvim` starts a headless
-- Neovim on scripts/minitest.lua, which puts this plugin on the runtime path by hand.
-- Never loaded at start: nothing in this config needs it.

---@type LazySpec
return {
  'nvim-mini/mini.test',
  -- only upgrade to stable versions
  version = '*',
  lazy = true,
}
