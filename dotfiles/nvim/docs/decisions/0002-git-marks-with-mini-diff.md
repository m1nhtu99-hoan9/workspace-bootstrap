# 0002: Git marks with mini.diff

- Status: Accepted, 2026-12-26
- Scope: marks for changed lines in the file I am editing, in `lua/plugins/mini-diff.lua` and `lua/themes/palette.lua`

## Decision

Use [`mini.diff`](https://github.com/nvim-mini/mini.diff/blob/92385df93f81a0934e50c03615865041bc074b28/README.md) to mark new, changed and deleted lines on the left edge, as VSCode does. `<Space>go` shows the whole diff inside the file.

From `mini.diff` I get no git blame and no branch name. [ADR 0011](0011-git-branch-in-the-status-bar.md) adds the branch to the status bar, and with it the command `:Git blame -- %`. When I need blame, I run a command.

## Context

I first liked [`gitsigns.nvim`](https://github.com/lewis6991/gitsigns.nvim/blob/af9d944f1975414b5642cc189fb80af65f04d547/README.md), because its coloured bar looks like VSCode. Then a video, [You've Been Missing This in Neovim](https://www.youtube.com/watch?v=9ACSuoU-1ao), showed `mini.diff` with the same bar and an overlay of the whole diff.

I thought that `mini.diff` had more features. That is wrong. The READMEs of both plugins, at the commits linked above, say:

| I want to | `mini.diff` | `gitsigns.nvim` |
|---|---|---|
| See a coloured bar for changed lines | yes | yes |
| Jump between changes | yes, `[h` and `]h` | yes |
| Stage or reset one change | yes, `gh` and `gH` | yes |
| Unstage a change | no | yes |
| See staged changes with their own mark | no | yes |
| See the diff of the **whole file** in place and keep editing | yes, one key | one change at a time |
| Stage with an operator that `.` repeats | yes | not mentioned in its README |
| See who changed a line (blame) | no | yes |

I still choose `mini.diff`, for three reasons:

1. The overlay shows every change in the file at once. I read more and more code that an agent wrote, so reading a diff is the main job.
2. My statusline already comes from the same author, and it shows the counts of `mini.diff` without any setup.
3. It is the smaller tool, and I am still learning the basics.

LazyVim has `gitsigns.nvim` as its default and offers [`mini.diff` as an extra](https://github.com/LazyVim/LazyVim/blob/83468be35062d06896c233d90d2f1c1cd24d84f3/lua/lazyvim/plugins/extras/editor/mini-diff.lua). I took the key `<Space>go` and the bar `▎` from that extra, because my keys follow LazyVim ([ADR 0001](0001-selection-keys-follow-lazyvim.md)).

## Colours

Colour is the risky part, because my themes are tuned by hand. The marks use colours that each theme already had: `ok` for new, `info` for changed and `error` for deleted. Violet stays free for the line that marks the current block.

The default overlay had two problems in my theme Celestial. The old version of a changed line was the brightest text on the screen, so it looked like live code. The changed word had a fill that was almost invisible. `palette.lua` now follows one rule in all three of my themes:

- **Green background:** the line is new.
- **Red background, no syntax colours:** the text is no longer in the file.
- **Underline:** the words that changed.

The theme case of `tools/check.py` in my dotfiles repository measures this for each theme. Measured on 2026-12-26:

| Check | Celestial | Mayukai | Velvet | Minimum |
|---|---|---|---|---|
| Contrast of old text on its red background | 7.65 | 5.66 | 7.73 | 4.5 |
| Contrast of the weakest mark against the editor | 6.36 | 5.21 | 7.64 | 3.0 |
| Difference between the two closest marks (OKLab distance) | 0.12 | 0.14 | 0.13 | 0.1 |

New and changed lines have the same bar and differ only in colour. A deletion has its own shape, `▁`. The plain Kanagawa theme keeps the colours of its author.

## Consequences

- **The marks compare with the git index, not with the last commit.** When I stage a change, its mark disappears.
- **`gh` really stages.** `mini.diff` cannot unstage. Use `git restore --staged <file>`.
- **`gH` throws my change away.** `u` brings it back.
- A file outside a git repository gets no marks. This config folder is such a place: it is a copy, and the repository is somewhere else.
- When a deletion sits right below a changed line, only the changed mark shows. The overlay shows both.
- For blame, run `:!git blame -L 12,12 %` with the line number you want.

## How it was checked

In Neovim 0.12.5, with `mini.diff` 0.19.0, in a small git repository: jumping, staging and resetting with key presses, a file outside git, all four themes, and a capture of a real terminal with and without the overlay.

## Revisit when

- I look up blame more than a few times a week. Then try `gitsigns.nvim` for blame only, with its signs off, or in place of `mini.diff`.
- I miss unstaging inside Neovim.
