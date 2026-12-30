# 0008: Stay on `lazy.nvim` for now, not `vim.pack`

- Status: Accepted, 2026-12-28
- Scope: what installs and loads plugins, in `lua/config/lazy.lua` and `lua/plugins/`

## Decision

Stay on [`lazy.nvim`](https://github.com/folke/lazy.nvim). The argument of [ADR 0007](0007-language-servers-with-vim-lsp.md), fewer parties that can break my config, is also true here. But this move costs much more, and today it would bring back a problem that I just fixed.

## What decides it: a slow download blocks typing again

I tested `vim.pack` of Neovim 0.13 with a plugin whose download takes 6 seconds. Neovim started after 7. Its manual says the same: `vim.pack.add()` "waits for all to finish before continuing next code execution".

My `lazy.lua` avoids exactly that: a second Neovim without a window installs the plugin while I type. The [investigation](../investigations/2026-12-27-neovim-stopped-me-from-typing.md) tells why I care.

## The two side by side

| | `lazy.nvim` | `vim.pack` |
|---|---|---|
| Comes with Neovim | no | yes |
| Lock file | yes | yes |
| Review of updates before they apply | in `:Lazy` | in a normal buffer: `:write` accepts, `:quit` rejects |
| Load a plugin only when I need it | built in, 7 of my 19 plugins wait at start | I write it myself |
| Build steps after an install | one `build` line | I write an autocommand |
| A download does not block typing | yes, with my own code | no |

## What the move would cost

- 15 plugin files to rewrite. They use `opts`, `keys`, `event`, `version` and `build`, which are ideas of `lazy.nvim`.
- `lazy.lua` to write again: 122 lines, and most of them handle failed or parallel installs.
- To test again: every key in the README, the four themes, and the install cases with a slow network, a failed download, a killed install and two Neovims at once.

The gain is one plugin less. Start time is no reason: it is about 25 ms today, measured without a window.

## What I assume, and how to check it again

| Assumption | How I know | Check again |
|---|---|---|
| `lazy.nvim` is maintained | version 11.17.6 came out on 2026-12-24 | its release page |
| `vim.pack.add()` blocks | my test, and the manual of 0.13 | `:help vim.pack.add()` after each Neovim upgrade |

## When I would change my mind

Any one of these is enough to look again:

- `vim.pack` can install without blocking.
- `lazy.nvim` gets no release for a year, or a new Neovim breaks it.
- I start a config from zero.

**A cheap step before a real move:** try `vim.pack` in a separate config with three plugins, started with `NVIM_APPNAME=nvim-pack nvim`. My config stays as it is, and I learn whether I like the daily use.
