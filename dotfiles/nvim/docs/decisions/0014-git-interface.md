# 0014: Use lazygit through Snacks as the Git interface

- Status: Accepted by me on 2026-12-30, on the condition that `<Space>gg` cannot create a repository around all my projects
- Scope: a full Git interface beside Neovim

## Recommendation

Use lazygit, opened from Neovim with `<Space>gg`. Snacks can already open it in a floating window, so it adds one program and no plugin. In both tools an agent staged one change out of two and committed only that one, with real keys in a terminal:

| Tool | Keys, without the message | Count |
|---|---|---|
| lazygit | `Enter`, `Space`, `Esc`, `c`, `Enter` | 5 |
| Neogit, cursor already on the file | `Tab`, `j`, `s`, `c`, `c`, `Esc`, `Control-c`, `Control-c` | 8 |

Neogit opens the message in Neovim, ready to type, so no key is needed to start writing.

"Neogit feels slower" is only partly true. Neogit takes longer to open the first time and to stage a file. After that it reopens faster than lazygit in the float. Nobody tested whether a person feels the difference.

## Goals and origin

- Asked: stage hunks, commit, amend, fixup, rebase, branches, log, conflicts and push.
- Asked: test the speed anecdote instead of repeating it.
- Asked: open the current file's repository from a non-Git parent folder.
- Inferred: reuse Snacks, preserve the existing Git marks and branch bar, and avoid difficult chords while learning Vim.

## What was compared

Read: [lazygit v0.69.0](https://github.com/jesseduffield/lazygit/tree/v0.69.0) and [Neogit at cb3e8f74](https://github.com/NeogitOrg/neogit/tree/cb3e8f74556f816341d5f4525aad596d228d52bd). Both document the requested Git operations. Neogit uses Neovim buffers and popup menus. Lazygit uses a terminal interface, also usable outside Neovim. Neogit no longer requires Plenary at this commit; Diffview adds a conflict editor, and Snacks supplies selection menus.

Tested on the same small local clone and large Neovim clone: respectively 189 files with 23 commits, and 3,942 files with 39,220 commits. Dirty cases changed 100 and 1,000 tracked files. Each cell has 10 runs. Values are median/worst milliseconds; small comes before large.

| Operation | Neither | lazygit standalone | lazygit in Snacks | Neogit |
|---|---|---|---|---|
| Clean status, cold | No full interface | 1205/1251; 1231/1267 | 200/209; 214/267 | 301/340; 362/492 |
| Clean status, warm | Same | 1198/1213; 1223/1251 | 184/193; 200/261 | 21/22; 23/28 |
| Dirty status, cold | Same | 1203/1240; 1216/1224 | 205/250; 215/242 | 325/408; 396/472 |
| Dirty status, warm | Same | 1201/1222; 1213/1232 | 189/232; 206/237 | 95/116; 37/66 |
| Stage file, dirty | CLI needed | 16/24; 17/19 | 15/25; 17/19 | 82/115; 144/177 |
| Open log, dirty | CLI needed | 55/55; 56/58 | 6/7; 8/8 | 64/82; 155/172 |

Cold means first application/module call, not an empty OS cache. Warm means reopen after quitting the interface; Neogit keeps loaded modules. Neovim startup is excluded. Status detection required the real HEAD and populated status. Staging required refreshed staged content and a checked index. Neogit's staged section could be below the viewport.

Log timing is not equal work: lazygit already loads history in status, while Neogit opens a separate log view. Standalone ran in a pseudo-terminal without terminal-query replies. The extra startup delay may be terminal negotiation, not Git work (inferred). Polling and different float sizes also limit precision. Auto-fetch and update checks were off.

## What it costs

Read: lazygit automatically fetches by default and can fast-forward other main branches. Repository-local and parent `.lazygit.yml` files can change commands. Both tools invoke Git, including configured hooks on write operations. Neither is a sandbox for an untrusted repository. Both disable external diff by default in the inspected diff paths, but text conversion remains a concern.

Tested: explicit file-root options opened the correct repository from its parent. Bare Snacks instead offered to create a repository. The first snippet in this record did the same when I started Neovim above my repositories, and it did not find the repository from Oil. The key now looks up the folder that Oil shows, and outside a repository it shows a message and starts nothing. Unsaved edits stayed modified and absent from disk status in both tools. After an external checkout, explicit `:checktime` loaded the new contents. Automatic reload was not proven.

Amend, fixup, conflicts, push and Celestial appearance were not tested. The key test used plain Neovim with Neogit, not my config. Docs describe theme support; no real-terminal visual verdict is claimed. Lazygit has recent releases; Neogit has recent commits despite older release listings.

## Assumptions and checks

| Assumption | Basis | Check again |
|---|---|---|
| Reusing Snacks beats adding another interface | Inferred | Use `<Space>gg` for two weeks. If a separate program beside Neovim feels wrong, try Neogit. |
| First-open speed matters more than reopen speed | Unconfirmed | Compare both during daily use; prefer Neogit if its faster reopen and buffer interface matter more. |

## Configuration

mise installs the pinned version:

```sh
mise use -g github:jesseduffield/lazygit@0.69.0
```

The key and the lazygit options are in `lua/plugins/snacks.lua`. Automatic fetch, automatic branch updates and the update question are off. `repo` in `lua/config/buffer.lua` finds the repository, also for `<Space>e` and `<Space>Y`, which had the same fault in Oil. `tools/check.py` in my dotfiles repository starts Neovim outside a repository and presses the keys there, from a file and from Oil.

## How to undo

Remove `open_git`, its key and the `lazygit` options from `lua/plugins/snacks.lua`, then run `mise unuse -g github:jesseduffield/lazygit`. It takes a few minutes. Existing Git marks and the branch bar remain.
