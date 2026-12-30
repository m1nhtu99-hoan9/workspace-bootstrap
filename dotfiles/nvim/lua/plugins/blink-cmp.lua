-- Completion while I type. Why blink.cmp, these keys and these sources: docs/decisions/0004-completion-with-blink.md

-- blink.cmp downloads its fast fuzzy matcher the first time it starts. When the download fails, its own warnings are
-- two long lines, and Neovim stops at "Press ENTER" until I press it. So this checks the download first, says it in one
-- short line, and then starts blink.cmp, which falls back to its slower Lua matcher.
---@param _ LazyPlugin
---@param opts blink.cmp.Config
---@return nil
local function setup(_, opts)
  local config = require 'blink.cmp.config'
  config.merge_with(opts) -- the check reads `fuzzy` from the options
  require('blink.cmp.fuzzy.download').ensure_downloaded(function(_, matcher)
    if matcher ~= 'rust' then
      config.fuzzy.implementation = 'lua' -- so that setup() does not try a second download
      vim.notify('blink.cmp: the fast matcher did not download, so completion is slower. Restart Neovim to try again.', vim.log.levels.WARN)
    end
    require('blink.cmp').setup(opts)
  end)
end

---@type LazySpec
return {
  'saghen/blink.cmp',
  -- A 1.x release tag comes with a prebuilt fuzzy matcher, so no Rust is needed. `*` would move to 2.0, which changes options.
  version = '1.*',
  -- When the checkout of the tag fails on a slow network, the folder stays on the branch it cloned. `main` is version 2,
  -- which stops with an error at the first key. The `v1` branch keeps working, with the slower matcher.
  branch = 'v1',
  -- Loads late, so it adds nothing to the start time and never downloads in the second Neovim that installs plugins.
  event = { 'InsertEnter', 'CmdlineEnter' },
  ---@module 'blink.cmp'
  ---@type blink.cmp.Config
  opts = {
    -- The LazyVim keys: <CR> or <C-y> accepts. <C-e> closes the menu, and <CR> makes a new line again.
    keymap = { preset = 'enter', ['<C-y>'] = { 'select_and_accept' } },
    completion = { documentation = { auto_show = true, auto_show_delay_ms = 200 } },
    signature = { enabled = true },
    sources = {
      -- No `snippets`: without a snippet collection it has nothing to offer. Servers still send their own snippets.
      default = { 'lsp', 'path', 'buffer' },
      -- In prose, words from the buffer would open the menu at every word, and <CR> would accept one.
      per_filetype = { markdown = { 'path' }, text = { 'path' }, gitcommit = {} },
    },
    fuzzy = { implementation = 'prefer_rust' }, -- no warning of its own: setup() above says it in one line
  },
  config = setup,
}
