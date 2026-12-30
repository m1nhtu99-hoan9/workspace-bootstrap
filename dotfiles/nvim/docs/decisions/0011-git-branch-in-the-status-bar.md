# 0011: Put the git branch in the status bar

- Status: In use since 2026-12-29. I said yes to `mini-git` in chat, and I have not reviewed this record yet
- Scope: git branch information in the Neovim status bar

## Decision

I use `nvim-mini/mini-git` to give my status bar the current branch. Changed-line marks stay with `mini.diff`. The bar shows the branch name, or a short commit number when I checked out a commit and not a branch. During a merge it adds the word `merge`.

The branch is hidden when the whole screen is narrower than 100 columns, outside a repository, and in a repository without a first commit. The width of one split does not matter, because one bar serves all splits. I also get the command `:Git` with the plugin.

If the mode box and colours disappear too, check for a [failed statusline expression](../investigations/2026-12-29-status-bar-lost-its-colours.md) before changing the branch plugin. The note gives recovery steps for the Oil error on the old config.

## Options

| Option | Why it fits | Cost |
|---|---|---|
| `mini-git` | Gives `mini.statusline` the branch name without replacing the existing bar. | Adds a plugin and its `:Git` command. |
| `gitsigns.nvim` | Can provide the branch name. | Rejected for line marks in [ADR 0002](0002-git-marks-with-mini-diff.md); branch support alone does not justify changing that choice. |
| `lualine.nvim` | Includes a statusline and branch display; LazyVim, craftzdog and nvim-lite use it. | Replaces the whole bar and its hand-tuned theme colours. |
| Read `.git/HEAD` in config code | Avoids a plugin. | Config code would need to handle worktrees, merges and detached heads. |

## What I assumed, and how I know

| Assumption | How I know | Check again |
|---|---|---|
| The branch belongs in the bar I have. | It already shows the file details and the `mini.diff` counts, and I want to keep them. | Open two splits and read the one status bar. |
| The bar shows the states I need. | On Neovim 0.13.0 it showed a branch, the new branch after a checkout, a short commit number, and `e1a2540\|merge` during a merge. | Repeat each case in a small repository. |
| The widths count the whole screen. | I set the screen to 90 and 110 columns: the branch showed only at 110. It stayed in a 65-column split of a wide screen. | Run `:set columns=90`, then read the bar. |
| The startup cost is acceptable. | In a trial copy, headless startup was about 40 ms before and after, the median of seven runs. This excludes work loaded later. | Repeat the seven runs if startup feels slow. |
| `:Git` can stand in for blame. | `:Git blame -- %` opened the blame of one file in a new tab. I have not tried other `:Git` commands. | Use it on a real project for a week. |

## How to check the choice again

Open Neovim in a repository with a first commit and read the branch. Check out another branch, then a commit, then start a merge. The branch stays hidden outside a repository, in an empty repository, and on a screen narrower than 100 columns.

## How to undo it

Revert the commit that adds `mini-git` and its statusline component, then sync the config. `mini.diff` remains in place for changed-line marks. The bar returns to its previous contents.
