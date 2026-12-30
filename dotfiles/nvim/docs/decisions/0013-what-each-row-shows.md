# 0013: What each row shows

- Status: Accepted, 2026-12-29. I said yes in chat to the repository name on top, and to keeping the command row
- Scope: `lua/plugins/dropbar.lua` and `lua/plugins/statusline.lua`

I often work on one feature in several repositories with similar file names and long paths. I want to see which file I am in, wherever I started Neovim.

| Row | What it shows |
|---|---|
| Breadcrumb at the top | The repository, the file name, and the heading or symbol around the cursor. With several tabs, also the tab count. |
| Line above each split | The repository and the file name, such as `service-a/README.md` |
| One status bar for all splits | The path inside the repository, the git branch, `[+]` for unsaved edits, and line and column counts. A leading `<` means that the start of the path did not fit. |
| Command row | `:` and `/`, partial keys, `recording @a`, and messages |

Outside a repository, the breadcrumb shows the folder and the file, and the status bar shows the path as Neovim opened it or the full path. For the full path of any file, press `1<Ctrl-g>`, which is Neovim's own key. A long path then waits for Enter.

## Why the repository is on top

The old breadcrumb started at the folder where Neovim was. The same file showed only its name when I started in its folder, and the repository too when I started above it. `:cd` and restoring a session changed it as well.

The status bar has no room for the repository. With an illustrative branch named `feat/example-123-retry-webhooks` and 105 columns, about 36 columns are left for the path. `service-a/…/create-event.handler.ts` needs 40.

Illustrative layout comparison in 36 columns across multi-repository paths:

| Layout | Repository visible | Files that look the same as another |
|---|---|---|
| Full path, start cut off | 7% | 0.4% to 0.6% |
| Repository, `…`, file name | 100% | 26% to 31% |
| Repository, one letter for each folder that does not fit, file name | 100% | 22% to 23% |
| Repository and file on top, path below | 100% | 0.6% or less |

I also tried the full path on top. At 105 columns it cut letters from the folders, the file name and the heading.

What it costs: `<Space>;` offers the repository, the file and the symbols, and no longer each folder between them. In a split, a long repository name in the top row can be cut, but the line above the split still shows it. Two worktrees of one repository show their folder names.

## Why the command row stays

I tried Neovim without a reserved command row. I first ruled out the row-free layout because the macro indicator and partial count disappeared. I had only tested their default placement. With `cmdheight=0`, `%S` in the status bar, and the recording register beside the mode, I saw both at 144 and 105 columns. I kept seeing the recording register after switching splits. This option does not need `ui2` or another plugin.

I saw the unsaved-quit question, the failed save, and all 30 lines of the long error in both layouts. A failed save asked for Enter in both. Without the reserved row, `:echo 5` and a one-line error also asked for Enter. Typing `:` covered the status bar.

Without the row, I saw a plain `:w` message, the copy notice from `<Space>fy`, the install notice, and the no-result message from `gd`, each over the status bar. Format on save wrote formatted code, but its write message did not appear. I lost the `search hit BOTTOM` cue. When I forced a redraw 0.35 seconds after a notice, the notice was gone between 0.17 and 0.42 seconds after the key press. With the reserved row, the same notice was still visible after one second.

I keep the row. Without it I lose the search wrap cue, the write message after format on save, and notices that a redraw erases, and more messages wait for Enter. I win one line of text. I may try again when I know this setup better.

## Check again and undo

Open the same file from its own folder and from the folder above all repositories. The top row and the status bar must look the same. Then open two files with the same name from two repositories in two splits, and read the line above each.

Start Neovim inside a repository, press `-` to open Oil, then close Oil and open a file. There must be no assertion or `E565`, and the mode box and colours must remain. Repeat outside a repository. Run `tools/check.py --only nvim` in my dotfiles repository to cover URL names before Oil sets its buffer type. The [lost-colours investigation](../investigations/2026-12-29-status-bar-lost-its-colours.md) explains why checking only a loaded Oil window missed the failure.

To undo it, put `dropbar.lua` and `statusline.lua` back to the version before this record, and restart.
