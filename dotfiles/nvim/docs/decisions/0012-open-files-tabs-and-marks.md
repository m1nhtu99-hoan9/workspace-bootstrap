# 0012: Move between open files, splits and marks without Vim tabs

- Status: Accepted, 2026-12-29. I said yes to the four keys in chat
- Scope: keys for closing open files, zooming a split and listing A to Z marks, in `lua/plugins/snacks.lua`

## Decision

Keep open files (buffers), splits and native marks, and skip Vim tabs. Add four LazyVim keys ([ADR 0001](0001-selection-keys-follow-lazyvim.md)) on top of `snacks.nvim`, with zero new plugins:

- Press `<Space>bd` to close the current file and keep its split, using [`bufdelete`](https://github.com/folke/snacks.nvim/blob/e620d0144be6c3fba16026e94a98d4a56d56f1d1/lua/snacks/bufdelete.lua). Inside an Oil window, the same key closes Oil so the floating frame does not stay behind.
- Press `<Space>bo` to close every other open file. Unsaved files ask before closing, and pressing `c` keeps the edits.
- Press `<Space>wm` to view one split at full size as a floating window, using [`zen.zoom`](https://github.com/folke/snacks.nvim/blob/e620d0144be6c3fba16026e94a98d4a56d56f1d1/lua/snacks/zen.lua). Press `<Space>wm` again to return to the exact split widths.
- Press `<Space>sm` to list only my global A to Z marks.

Leave three things out. Skip `<Space><Tab>` keys for Vim tabs because `herdr` already gives me tabs. Skip `<Space>bb` because native `<Ctrl-6>` flips back and forth in two keys instead of three. Keep `<Ctrl-d>` in `<Space>,` as `list_scroll_down`, because `d` and `<Ctrl-x>` already close a file there.

## Options

Four sources shaped the options: the video [How I navigate code in Neovim](https://www.youtube.com/watch?v=NkQnPuidxWY), the author's [current Snacks config](https://github.com/adibhanna/nvim/blob/1655660b1e58c7016634848f324f5afc1d31b44e/lua/plugins/snacks.lua), [LazyVim's keymaps](https://github.com/LazyVim/LazyVim/blob/ee68b782f4fd480280fa45961088bac96b3b3b33/lua/lazyvim/config/keymaps.lua), and another setup's [A to Z marks](https://github.com/disrupted/dotfiles/blob/52c54bff898da80477b64518890d3e45dbbbdbaf/.config/nvim/lua/conf/marks.lua) and [per-project tabs](https://github.com/disrupted/dotfiles/blob/52c54bff898da80477b64518890d3e45dbbbdbaf/.config/nvim/lua/conf/snacks/project_tabs.lua). I tested every column in the table in Neovim 0.13.0 on two five-file git repositories, and tested the combined keys on a copy of my config. The `project_tabs.lua` wrapper was only read, never installed.

| Need | Today (tested) | Proposed keys (tested) | Vim tabs + `:tcd` (tested) | Marks A to Z (tested) |
|---|---|---|---|---|
| Flip to previous file and back | `<Ctrl-6>` twice (4 keys) | Same (`<Ctrl-6>`, 4 keys) | `<Space><Tab>[` and `]` across tabs only | Not a mark job |
| Close one file, keep two splits | `<Space>,`, `d`, `<Esc>` (4 keys) | `<Space>bd` (3 keys, asks if dirty) | `<Space><Tab>d` closes the whole tab | Same as today |
| Close every other open file | Manual loop in `<Space>,` | `<Space>bo` (3 keys, asks if dirty) | `<Space><Tab>o` hides dirty files silently | Cannot close files |
| Zoom one split and restore widths | `<Ctrl-w>\|` and `<Ctrl-w>_` leave slivers | `<Space>wm` twice (restores 109 and 50) | `:tab split`, then `<Space><Tab>d` (14 keys) | Same as today |
| Return to 3 exact spots after restart | `mA`, then `` `A `` | Same, and `<Space>sm` lists the marks | Needs `<Space>qs` every time | Same as today |
| Two repos in one Neovim | `<Space>e` follows file; `<Space><Space>` and `<Space>/` keep start cwd | Same as today | `:tcd` scopes files, grep and explorer | Same as today |

Why not Vim tabs? Tabs in Neovim do not isolate open files, and live tests surfaced four real traps:

1. Pressing `<Space><Tab>o` (`:tabonly`) closes other tabs silently even when another tab holds unsaved changes. The modified file stays hidden in `:ls` with no warning until I quit.
2. Pressing `H` or `L` in tab 2 pulls files from tab 1 into tab 2 because `:bprevious` and `:bnext` share one global buffer list.
3. My top bar ([ADR 0003](0003-find-code-with-snacks-picker.md)) replaces tab names with `tab 2 of 2`, so I cannot pick a tab by name. Switching back into a tab focused on the explorer also left the top bar stuck on the other tab's file and doubled the tree entries.
4. Quitting Neovim while in a `:tcd` tab saves the `persistence.nvim` session under the second repository's folder instead of the starting one.

Native marks (`mA` to `mZ` and `` `A `` to `` `Z ``) already work today and survive a restart via `shada` for files outside `/tmp/` and `/private/`. Adding `<Space>sm` is the least important part of this proposal and only adds a filtered list.

## What it costs

- How these keys feel on my fingers was not tested. Every result came from scripted key presses and terminal captures, not daily typing.
- Closing one file when only two files fill two splits puts the remaining file in both splits. The window stays open because `bufdelete` swaps in another buffer instead of closing the split.
- Pressing `<Space>wm` shows the zoomed split as a floating window over the other splits rather than resizing them.
- Global marks share 26 letters across all repositories in one `shada` file, and default `shada` (`r/tmp/,r/private/`) drops marks inside temporary folders.
- Searching only one repository needs a Neovim that started there.

## What I assumed, and when to revisit

| Assumption | Basis | How to check again | Revisit when |
|---|---|---|---|
| `<Ctrl-6>` works cleanly on my Mac | Tested via terminal send-keys; finger feel not tested | Press Control+6 twice between two files in daily use | Add `<Space>bb` if Control+6 feels awkward or Ghostty catches it |
| I want search to cover all repositories | I said on 2026-12-29 that I usually start one Neovim above them all | Count how often a search shows too much from other repositories over two weeks | Add keys that search only the current repository if it happens often |
| 26 shared marks are enough without per-project `shada` | Read in `disrupted/dotfiles`, not tested over weeks | Open `<Space>sm` after two weeks of use | Split `shadafile` per root if old projects clutter the list |
| Closing Oil on `<Space>bd` does not break normal files | Tested in an Oil float and in code splits | Press `<Space>bd` in Oil and in code after a `snacks.nvim` update | Delete the `close_file` helper if `snacks.nvim` handles Oil floats natively |

## How to undo it

Remove `close_file`, `file_marks` and the four keys (`<leader>bd`, `<leader>bo`, `<leader>wm`, `<leader>sm`) from `lua/plugins/snacks.lua`, then remove their notes from `README.md` and from the Neovim sheet in `apps/dotfiles-cheatsheet/src/data/sheets/nvim.ts` (run `bun run manifest` there). Because zero plugins were added, `:Lazy clean` is not needed.

## Where search looks

`<Space><Space>` and `<Space>/` keep searching the folder where I started Neovim. I usually start one Neovim above all my repositories, so they search all of them, which I want for a feature that touches several. `<Space>e` opens the tree of the current file's repository, and `<Space>E` the tree of the starting folder.
