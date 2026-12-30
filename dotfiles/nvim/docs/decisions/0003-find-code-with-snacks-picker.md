# 0003: Find code with the Snacks picker and a breadcrumb

- Status: Accepted, 2026-12-27
- Scope: finding files, buffers, text and symbols, in `lua/plugins/snacks.lua`, `lua/plugins/dropbar.lua`, `lua/config/lsp.lua` and `lsp/`

## Decision

- **Picker:** [`snacks.nvim`](https://github.com/folke/snacks.nvim/tree/v2.32.0), with only its picker switched on.
- **Breadcrumb:** [`dropbar.nvim`](https://github.com/Bekaboo/dropbar.nvim/tree/v14.3.1).
- **Symbols:** from a language server for Lua, Clojure and Terraform, and from Treesitter for every other language.

## Context

Two videos gave me the idea.

[Why I Moved from Telescope to Snacks Picker](https://www.youtube.com/watch?v=7hEWG3GP6m0) compares it with `fzf-lua`. I took these parts:

| From the video | In my config |
|---|---|
| Files I open often come first | `matcher.frecency`, and `matcher.sort_empty` for the file list before I type |
| The buffer list starts in normal mode, and `d` closes a buffer | `sources.buffers` |
| The list sits at the bottom with a preview on the right, and does not jump back to the top | the `ivy` layout, `cycle = false` |
| `J` and `K` scroll the preview | the same, but only in normal mode, so I can still type capital letters |

The author says that `fzf-lua` had no such ranking and no easy way to start in normal mode when he recorded it. I have not checked whether that is still true.

[How I navigate code in Neovim](https://www.youtube.com/watch?v=NkQnPuidxWY) shows a list of all symbols in a file, and a breadcrumb. The breadcrumb in the video comes from `nvim-navic` and code from LunarVim. The author's [current config](https://github.com/adibhanna/nvim/tree/1655660b1e58c7016634848f324f5afc1d31b44e) no longer has one, so there was nothing to copy.

## Options for the breadcrumb

| Option | For | Against |
|---|---|---|
| `nvim-navic` | the one in the video | needs a language server for every language, and I have to draw the bar myself |
| **`dropbar.nvim`** | uses a language server, or Treesitter when there is none; draws the bar and can jump | one more plugin |

## Why language servers

I tested both sources of symbols on small files:

| Language | Treesitter | Language server |
|---|---|---|
| Lua, Python, TypeScript | works | works for Lua; the other two are not set up |
| Clojure | finds nothing | works |
| Terraform | finds nothing | works |

I need Clojure and Terraform now, so they get a server. Python and TypeScript can wait.

## How the parts fit

Which source of symbols feeds the symbol list and the breadcrumb, when I open a file:

```mermaid
flowchart LR
  file["Open file"] -->|"a server is set up for this language"| server["Language server"]
  file -->|"no server"| tree["Treesitter parser"]
  server -->|"list of symbols"| both["Symbol list: gO<br/>Breadcrumb: top bar"]
  tree -->|"list of symbols, empty for Clojure and Terraform"| both
```

Not shown: file and text search, which need neither source, and Markdown, where the breadcrumb reads the headings itself.

The two features choose on their own. `file_symbols` in `lua/plugins/snacks.lua` asks whether a server is attached. `dropbar.nvim` asks the server first and takes Treesitter when the answer is empty. So the list and the breadcrumb can disagree for a moment while a server starts.

## What I assumed

If something here breaks, or an agent has to search for a cause, start with this table. Each row was true on 2026-12-27, unless it says otherwise.

| Assumption | How I know | How to check again | If it is wrong |
|---|---|---|---|
| Treesitter gives no symbols for Clojure and Terraform | observed on small files | in a `.clj` or `.tf` file, run `:lua Snacks.picker.treesitter()` | that language no longer needs a server for this |
| My themes look right only without the colours of the servers | the themes were tuned on Treesitter colours; I did not compare both on screen | set `semantic_tokens.enable(true)` in `lua/config/lsp.lua` and look | keep the server colours and delete that line |
| The picker must run from the start to learn which files I open | read in its code: it counts when a file appears in a window | `frecency.lua` in `snacks.nvim` | load it on the first key press, for a faster start |
| `gO` belongs to Neovim, so a plugin will not take it | read in the code of Neovim 0.13.0 | `:help gO`, `:verbose nmap gO` | use `<Space>ss` only |
| The picker is fast enough | tried only in small repositories | time `<Space>/` in a large repository | compare with `fzf-lua` |
| `fzf-lua` cannot rank files by use | reported by the video, never checked | read its README | compare the two again, because this was a main reason |
| A row above the code is worth the space | I asked for room around the line, 2026-12-28 | count how often I miss a line of code on a small screen | set `showtabline` to 0 and put the breadcrumb back in the window bar |

## Consequences

- **My colours stay.** Servers also send colours, which would replace the Treesitter colours that my themes are tuned for. `lua/config/lsp.lua` switches that off.
- **More warnings.** A `W` or `E` at the left edge comes from a language server. When a line has a git mark too, the git mark wins.
- Keys follow LazyVim ([ADR 0001](0001-selection-keys-follow-lazyvim.md)). `gO` is an extra: it is Neovim's own key for the symbols of a file, and it is shorter than `<Space>ss`.
- The breadcrumb takes the top row, where Neovim normally lists tabs, and each window gets a row with only a faint line. A window bar is one row high, so text and line in the same bar would touch. The cost: one more row, and a counter such as `tab 2 of 2` in place of the tab names.
- With splits, the breadcrumb follows the window I am in, and the line above each window names its repository and file. [ADR 0013](0013-what-each-row-shows.md) says what each row shows.
- The breadcrumb is empty inside a Clojure `defmethod`, because `clojure-lsp` reports only its name and not its body.
- `snacks.nvim` starts with Neovim and not on the first key press. Otherwise it could not count which files I open.

## How it was checked

In Neovim 0.13.0, with real key presses and a capture of a real terminal: files, buffers, closing a buffer, and symbols in Lua, Clojure and Terraform. The colours were measured in my three themes, and folder names in the picker needed a fix.

## Revisit when

- I want the project tree. `snacks.nvim` has an explorer that I can switch on, so try it before adding a plugin.
- The picker feels slow in a large repository. I have only tried it in small ones.
