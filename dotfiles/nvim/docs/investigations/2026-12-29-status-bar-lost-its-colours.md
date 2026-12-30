# The status bar lost its colours: 29 December 2026

| What I see | Cause | Fix or recovery | Status |
|---|---|---|---|
| After Oil, the bar has no coloured mode box or branch, only something like `dotfiles/nvim/AGENTS.md [+]    44,114  All`. | A statusline expression failed; Neovim replaced the custom option with its default. | Save buffers and restart with the fixed config, or restore the bar as described below. | Reproduced on Neovim 0.13.0. |
| `-` stops with `statusline.lua:20: assertion failed!`, then Oil reports `E565`. | An Oil buffer name was treated as a file path before Oil set its buffer type. | `lua/config/buffer.lua` rejects URL buffer names, and the bar handles a missing relative path. In `main` since pull request 2. | Reproduced on the config before the fix, inside a repository and not outside. The fixed config kept the bar. |

## Recognise and recover

A missing branch alone can be normal ([ADR 0011](../decisions/0011-git-branch-in-the-status-bar.md)). A missing mode box too is the useful sign. Read `:messages` for the first assertion, then `:verbose set statusline?` for the option now in use. Keep the first traceback. The custom expression contains `MiniStatusline`; the default does not.

Press Enter to dismiss errors, close Oil with `<Ctrl-c>`, and return to a file. Then run:

```vim
:lua require('mini.statusline').setup({})
```

The command restored the mode box, branch and colours in the reproduced failure. A redraw with `:redraw!` did not help. The old code stays. Restart after syncing the fixed config, even if the command restored the colours and branch, because the running editor still holds the old filename function.

## Why the error outlives Oil

Before Oil sets `buftype`, the buffer already has a URL name, `oil:///folder`. For that URL, the repository lookup with `vim.fs.root` returned the starting folder's repository. The relative-path lookup with `vim.fs.relpath` returned nil. So the old assertion failed. The error handler in Neovim 0.13.0's [`statusline.c`](https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/statusline.c#L2163-L2171) resets a failed bar option to its default to avoid redraw loops. A theme change cannot repair the replaced expression.

The earlier checks used a folder outside a repository and Oil buffers that had finished loading. Neither exposed the transition. The regression check now includes URL names before `buftype` changes. A cause-at-first-look check would have kept the first traceback and compared the option before and after `-`.

## What is known about the original window

A read-only check of the open editors found the affected editor started at 22:40:32, before the fix at 22:43:33. Its statusline was the default, and `config.buffer` was not loaded. A 22:52:51 editor had the fix and custom bar; a 15:09 editor without the fix still had the custom bar. Attribution to the Oil error remains an inference from the affected editor's start folder and error screenshot.

Independent terminal runs reproduced both outcomes on the old config: a persistent default bar and a surviving custom bar. Why the same error does not always reset the option remains open. The fixed config kept the custom bar through the tested keys.
