# 0007: Language servers with `vim.lsp`, without `nvim-lspconfig` or Mason

- Status: Accepted, 2026-12-28
- Scope: `lsp/`, `lua/config/lsp.lua`, and how the server programs get on my machine

## Decision

Keep what runs today. Neovim's own `vim.lsp` starts three servers, each one has a short file in `lsp/`, and `mise` installs the programs. I add neither [`nvim-lspconfig`](https://github.com/neovim/nvim-lspconfig/tree/d74c816c4917a3b752adb68b24f82c3900088705) nor [Mason](https://github.com/mason-org/mason.nvim/tree/2a6940af80375532e5e9e7c1f2fc6319a1b7a69d).

## Three jobs that are easy to mix up

```mermaid
flowchart LR
  installer["1. Installer: mise or Mason"] -->|"puts the program on the disk"| program["lua-language-server"]
  recipe["2. Recipe: lsp/lua_ls.lua"] -->|"says how to start it, and for which files"| client["3. Client: vim.lsp"]
  client -->|"starts it and asks for symbols, errors, definitions"| program
```

| Job | What I use | The alternative |
|---|---|---|
| 1. Install the program | `mise` | Mason |
| 2. Say how to start it | my files in `lsp/` | `nvim-lspconfig`, a collection of such files |
| 3. Talk to it | `vim.lsp`, part of Neovim | none that I need |

So Mason does not compete with `vim.lsp`. It competes with `mise`.

## Why no `nvim-lspconfig`

I first thought that `vim.lsp` replaces the plugin. That is half true:

- **The old way is going away.** `require('lspconfig')` is [deprecated](https://github.com/neovim/nvim-lspconfig/issues/3693) and will become an error. Many guides still show it.
- **The plugin itself stays.** It is now a collection of recipes for `vim.lsp`, in the same format as my `lsp/` folder.

My three recipes are about seven lines each, so a plugin with 434 of them saves me little. When I need a new server, I can copy its one file from there.

`vim.lsp` is not free of breaking changes either. In 0.12, `semantic_tokens.start()` was renamed to `enable()`, and 0.13 changed the folder in which a server starts. The gain is that I read one list of changes, `:help news`, and not two.

## Why no Mason

| | `mise` | Mason |
|---|---|---|
| Where the programs work | everywhere: terminal, Neovim, agents, scripts | in Neovim, unless I add its folder to my `PATH` |
| Versions | written in one file with all my other tools | in Neovim's data folder |
| Finding a new tool | I must know its name, see the catalogue below | `:Mason` shows a list to browse |
| One more plugin | no | yes |

The first row decides it. The checks in `AGENTS.md` run `lua-language-server` and `stylua` in a terminal. With Mason I would need both tools twice. Mason also puts its folder first in Neovim's `PATH`, so the editor and the terminal could use different versions of the same formatter.

**Mason's list is still useful to me.** I can use [Mason's online list](https://mason-registry.dev/registry/list) as a catalogue without installing Mason. When I find a tool there, or a tutorial says "install this with Mason", I run `mise use -g <tool>`. A language server also needs a small file in `lsp/` and its name in `lua/config/lsp.lua`.

## What I assume, and how to check it again

| Assumption | How I know | Check again |
|---|---|---|
| `mise` can install every server I use | all three and both formatters are installed that way | `mise ls` |
| The recipe format stays the same for `nvim-lspconfig` and `vim.lsp` | its README, read on 2026-12-28 | read "Config priority" there |
| My recipes are good enough | symbols, errors and definitions work in Lua, Clojure and Terraform | `:checkhealth vim.lsp` |

## When I would change my mind

- **Add `nvim-lspconfig`** when I use more than about eight servers, or one whose recipe needs real code.
- **Add Mason** when I need a tool that `mise` cannot install, or when I use this config on a machine without `mise`.

Both are easy to add and to remove. Files in `after/lsp/` win over the recipes of the plugin.
