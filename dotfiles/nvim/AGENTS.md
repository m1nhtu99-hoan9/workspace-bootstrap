# Rules for agents in this Neovim config

I am still learning Lua and Neovim, so the types are how I read this code. Treat the first section as strict.

## Type comments are required

Use LuaLS annotations: three dashes, directly above the code.

- **Every function with a name** gets one `---@param` for each parameter and a `---@return` when it returns a value. This includes `local function`, `function M.x` and `x = function`.
- **A short callback** passed straight to another function needs no types, because the outer function gives them. If it is longer than a few lines, give it a name and types.
- **Every plugin file** starts its table with `---@type LazySpec`. Give `opts` the plugin's own type, for example `---@type conform.setupOpts`.
- **Tables and variables** get `---@type` when the value does not show the type, for example an empty table or a value that can be `nil`.
- **A table that several files share** gets a `---@class` with one `---@field` for each field. `lua/themes/palette.lua` is the example to copy.
- Never use `any` to silence a warning. Find the real type in the plugin's source, in `~/.local/share/nvim/lazy/`.

```lua
---Finds the theme to load at start.
---@param name? string the saved choice, nil on the first start
---@return string
local function known(name) return vim.list_contains(M.names, name) and name or default end
```

## Before you say it is done

Run these from this folder. All three must pass:

```sh
nvim -l scripts/check-types.lua                       # functions without type comments
lua-language-server --check=. --checklevel=Warning    # wrong or unknown types
stylua --check .
```

Then open a real file in Neovim and press the keys you changed. A clean start proves only that the config loads.

## Other rules

- One plugin for each file in `lua/plugins/`. Language servers are in `lsp/`, and `lua/config/lsp.lua` turns them on.
- Keys follow LazyVim. Check that a key is free with `<Space>sk` before you use it.
- I use a Mac. Say Control, Option and Command, never Alt or Windows. Check that macOS does not take the key first: `<Ctrl-Space>` switches my keyboard, and only the left Option key works as Alt in Ghostty.
- A choice between two tools gets a short decision record in `docs/decisions/`. It lists what we assumed, how we knew it and how to check it again. A small pick gets only a comment with the reason, next to the code. The keys I use go in `README.md` and in the cheatsheet data of `apps/dotfiles-cheatsheet/src/data/` in the repository, which has its own rules in `apps/dotfiles-cheatsheet/AGENTS.md`. If the key has a story there, check that it is still true, and run the cheatsheet check in the separate dotfiles repository if present.
- Before you chase a bug, read `docs/decisions/` and `docs/investigations/`. The cause may be an assumption that is no longer true.
- My themes are tuned by hand. A plugin that draws something new must be checked in Celestial, in a real terminal.
- Never install or update plugins while I have Neovim open without telling me. Two installers delete each other's downloads.
- This folder is a copy. The git history is in my dotfiles repository, whose `dotfiles/README.md` says how to sync.
