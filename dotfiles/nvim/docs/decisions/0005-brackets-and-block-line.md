# 0005: Bracket colours and the line of the current block

- Status: Accepted, 2026-12-28
- Scope: brackets coloured by depth, and the violet line beside the current block, in `lua/plugins/rainbow-delimiters.lua`, `lua/plugins/snacks.lua` and `lua/themes/`

## Decision

- **Brackets:** use [`rainbow-delimiters.nvim`](https://github.com/HiPhish/rainbow-delimiters.nvim/tree/b81d594e82b6ca1530797bdcfd16a1219250a2d8), with four colours that repeat: blue, rose, copper, mint.
- **Violet line:** use the indent guides of [`snacks.nvim`](https://github.com/folke/snacks.nvim/blob/e620d0144be6c3fba16026e94a98d4a56d56f1d1/lua/snacks/indent.lua), which I already have for the picker. They replace `indent-blankline.nvim`, so the number of plugins stays the same.
- **Line characters:** the violet line is `╎`, the other guides stay `▎`. I wanted the dashed look of `nvim-lite`: it is calmer than the thick solid bar and still shows which block I am in. `╎` sits in the middle of its cell and `▎` at the left edge, so the violet line is half a cell to the right of the faint guides.

## Context

In Clojure the violet line never lit up. `indent-blankline.nvim` looks for blocks by the names that a language's parser gives them, and it ships no such names for Clojure or Terraform. Clojure also ends many forms with a row such as `)})}))`, where I cannot see which bracket closes what.

## Options

An agent built four combinations on a copy of this config and tested them with the same files. A second agent judged them without knowing which was which. The agents reported these results:

| Combination | Extra plugins | Result |
|---|---|---|
| **`rainbow-delimiters` + `snacks` guides** | 0 | Chosen. Each nested Clojure form gets its own violet line. |
| `rainbow-delimiters` + `indent-blankline` | 1 | Works after I list the Clojure and Terraform names by hand. Second place. |
| `blink.pairs` + `indent-blankline` | 2 | No bracket colours in Terraform. |
| `rainbow-delimiters` + `blink.indent` | 1 | Missed the line for a nested Clojure map, and drew up to 12 guides side by side. |

## Settings that are not obvious

- **`field_blocks` contains `value`.** The Clojure parser gives every nested form the name `value`. Without this setting, the violet line always marks the whole top-level form.
- **No gold and no violet brackets.** A Clojure bracket sits right before a gold function name, and violet means "the current block". `tools/check.py` in my dotfiles repository fails when a bracket colour comes too close to either one.
- **Two corrected queries.** The plugin's queries for Vimscript and C# do not fit the parsers I have with Neovim 0.13. `:help linebreak` and Lua files with `vim.cmd [[ ]]` showed an error, and C# had no bracket colours. `rainbow-delimiters.lua` corrects both when the plugin loads. The plugin's main branch had the same mistakes on 2026-12-28.
- **No keys.** The guides work without the `scope` module of `snacks.nvim`, which would add `ii`, `ai`, `[i` and `]i`.

## What it costs

- **Large files open slower.** With this change, a 3,000-line Clojure file opens in about 230 ms instead of 70, and a 300-line one in about 90 instead of 70. An empty start is unchanged. These are medians of 8 runs on my Mac, without a window.
- **The line follows the row, not the column.** On a row with several forms, it marks the form that starts the row.
- **In Terraform** the line follows the indentation and not the syntax, so a badly indented block can get the wrong line. `terraform fmt` on save keeps the indentation right.

## How to undo it

Restore `lua/plugins/indent-blankline.lua` from git, remove the `indent` block in `snacks.lua` and delete `rainbow-delimiters.lua`. To drop only the bracket colours, delete `rainbow-delimiters.lua`. Then run `:Lazy clean`.

To get the solid violet line back, change `scope.char` in `snacks.lua` from `╎` to `▎`.
