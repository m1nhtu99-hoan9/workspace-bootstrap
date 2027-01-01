# NeoVim Config

## Progress

- [x] `lazy.nvim` plugin manager
  - To add a plugin, save its file in `lua/plugins/` and restart Neovim. It installs in the background, then a message asks for one more restart. If the download fails, the message names the plugin and a log file, and the next start tries again. After a failed build, open `:Lazy` and press `gb` on the plugin.
  - `:Lazy check` looks for updates and `U` in `:Lazy` installs them. Do this in one Neovim at a time, and not while plugins install in the background.
- [x] Theme: `kanagawa`, plus three themes of mine built on top of it
  - Press `<Space>tt` to switch between plain Kanagawa and my last theme, or `<Space>tn` for the next one. Neovim remembers the choice.
  - My themes: `celestial` (default, purple keywords and gold functions), `mayukai` (my VSCode theme, softened) and `velvet` (soft pastels).
  - Each theme is one file in `lua/themes/`. Save it and the colours change at once.
- [x] Statusline: `mini.statusline`
  - One bar for all splits, with the path, the size and the position. It names the encoding only when it is not the usual `utf-8[unix]`.
  - It shows the git branch ([ADR 0011](docs/decisions/0011-git-branch-in-the-status-bar.md)), or a short commit number when I checked out a commit and not a branch.
  - A narrow screen shows less. Below 140 columns the path is shorter, below 120 there is no size or encoding, and below 100 no branch.
  - If the mode box and colours disappear, one of the bar's functions failed. The [lost-colours note](docs/investigations/2026-12-29-status-bar-lost-its-colours.md) says how to find the error and bring the bar back without a restart.
- [x] Key hints: `which-key`
  - A box in the bottom right corner names the keys that can come next.
  - `<Ctrl-w><Space>` keeps the window keys open. Press `<` as often as needed to narrow a split, then `<Esc>`.
- [x] File explorer: `oil.nvim`
  - Press `-` in any file to jump to its folder in a floating window, with the cursor on that file. Press `-` again to go one folder up.
  - Press `<Enter>` to open the file or folder under the cursor, or `<Ctrl-c>` to close the window.
  - The folder is a normal buffer: rename, delete or add lines, then `:w` applies the changes to the disk after you confirm.
  - In a git repository, two letters on the left show the state of each file, as in `git status --short`. The first letter is what is staged, the second is what is not. `M` is changed, `A` is added and `??` is new to git. A folder shows the state of the files inside it.
  - The marks update when I open the folder. After a git command in another window, press `<Ctrl-l>`. A renamed file that is staged gets no mark, which is a gap in `oil-git-status.nvim`.
- [x] File tree on the left: the explorer of `snacks.nvim`, **on trial until 11 January 2027** ([ADR 0009](docs/decisions/0009-file-tree.md) compares it with `neo-tree.nvim`)
  - Press `<Space>e` to open it at the git root, and again to close it. `<Space>E` starts at the folder where I started Neovim, which shows several repositories side by side.
  - `l` or `<Enter>` opens a file or folder, and `h` closes a folder. `L` unfolds four levels under the cursor, and `Z` folds everything.
  - Press `/` and type to search. The parent folders of each match stay visible.
  - `<Ctrl-l>` goes to the code, and `<Ctrl-h>` comes back to the tree. `?` shows all keys of the tree.
  - What to watch in the trial: above several repositories it shows no git marks. If I miss them, I switch to `neo-tree.nvim`.
- [x] Folders with a preview: `yazi.nvim`
  - `<Space>y` opens Yazi at this file, `<Space>Y` at the git root. It floats over the code and shows the parent folder, this folder and a preview.
  - `h` goes up and `l` goes into a folder. `<Enter>` opens a file, or a folder in Oil. `q` closes, and `<F1>` lists the keys.
  - Three ways to see files:

    | I want to | Use |
    |---|---|
    | rename, move or delete files in a folder | Oil, `-` |
    | keep the whole project tree open beside the code | Snacks explorer, `<Space>e` (on trial) |
    | look around one level at a time, with a preview | Yazi, `<Space>y` or `<Space>Y` |
- [x] Basic options: refered to `kickstart.nvim` & `github.com/jakobwesthoff/nvim-from-scratch`
- [x] `vim-sleuth`
- 
- [x] `treesitter`
  - Highlighting follows the syntax tree and needs no key. A missing parser installs itself when you first open that language.
  - Press `<Ctrl-Space>` to select the piece of syntax under the cursor. Press it again to grow the selection to the next larger piece, or `<Backspace>` to shrink it. These are the LazyVim keys, and [ADR 0001](docs/decisions/0001-selection-keys-follow-lazyvim.md) says why I follow them.
  - `<Enter>` does the same as `<Ctrl-Space>`. I need it as long as macOS uses Ctrl+Space to switch between my keyboards. To free the key: System Settings, Keyboard, Keyboard Shortcuts, Input Sources, then untick "Select the previous input source" or give it another shortcut.
  - Example, with the cursor on `defaults` in `opts = merge('force', defaults)`: three presses select `defaults`, then `('force', defaults)`, then `merge('force', defaults)`. Press `c`, `d` or `y` when the selection fits.
- [x] Clojure: `nvim-paredit` and `conjure`
  - Paredit: press `>)` to pull the next item into the brackets, or `<)` to push the last one out. `af` is the form around the cursor, so `daf` deletes it.
  - Conjure needs a running nREPL and a `.nrepl-port` file in the project. For a quick one, run `echo 1667 > .nrepl-port` and then `mise x babashka@1.13.230 -- bb nrepl-server localhost:1667`.
  - Press `\ee` to evaluate the form under the cursor, `\er` for the whole top-level form, and `\lv` to see the log in a split.
  - The two work together: grow a selection with `<Ctrl-Space>` or `<Enter>`, then press `\E` to evaluate just that part.
- [x] Git marks: `mini.diff` ([ADR 0002](docs/decisions/0002-git-marks-with-mini-diff.md) compares it with `gitsigns.nvim`)
  - The bar on the left edge is green for a new line and blue for a changed one. A red `▁` means that lines were deleted below. Only files in a git repository get marks.
  - Press `<Space>go` to see the whole diff inside the file, and again to hide it. Green is new, red is no longer in the file, and underlined words are what changed.
  - Press `]h` and `[h` to jump to the next and previous change, or `[H` and `]H` for the first and the last.
  - Press `ghgh` to stage the change under the cursor, or `gHgh` to throw it away (`u` brings it back). A staged change loses its mark. To unstage, run `git restore --staged <file>`.
  - It has no git blame. `:Git blame -- %`, from `mini-git`, opens the blame of the whole file in a new tab. For line 12 alone, run `:!git blame -L 12,12 %`.
- [x] Commit, branch, diffs and history: lazygit (`<Space>gg`) and five Snacks Git lists ([ADR 0014](docs/decisions/0014-git-interface.md))
  - `<Space>gg` opens lazygit in the repository of this file, or of the folder in Oil. Both `<Space>gg` and a plain shell read `dotfiles/lazygit/config.yml` (delta renders diffs side by side above 160 columns and inline when narrower; `|` switches to builtin diffs with line numbers and back).
  - Daily lazygit keys, panel guide and delta tips live on the `lazygit` sheet of the cheatsheet page (built from `apps/dotfiles-cheatsheet/` in the dotfiles repository) (open lazygit with `<Space>gg`, `?` lists keys for the active panel, `q` closes; `Control-o` in Commits searches history with `-S` or `-G` through delta and leaves `y` for copying).
  - Five Git lists from Neovim, scoped to the current file or Oil folder's repository: `<Space>gs` changed files (status), `<Space>gd` changed hunks (diff), `<Space>gl` repository commits (log), `<Space>gf` commits for this file, and `<Space>gL` commits for this line.
  - Outside a repository, all six keys show a warning and start nothing. In Oil or an unnamed buffer, `<Space>gf` and `<Space>gL` also warn and start nothing because there is no file to inspect.
- [x] Find and jump: `snacks.nvim` picker and `dropbar.nvim` ([ADR 0003](docs/decisions/0003-find-code-with-snacks-picker.md))
  - `<Space><Space>` finds a file. Files I open often come first, also before I type. The number on the left of each file is its score in this order. `<Space>/` searches text in all files, and `<Space>fr` lists recent files.
  - `<Space>,` lists the open buffers. It starts in normal mode: `j` and `k` move, `<Enter>` opens, `d` closes the buffer.
  - `gO` or `<Space>ss` lists the functions, classes and blocks of this file. Type to filter, `<Enter>` to jump.
  - In every list: `<Esc>` goes to normal mode, where `J` and `K` scroll the preview and `?` shows all keys. `<Space>sR` reopens the last search, and `<Space>sk` searches my keymaps.
  - The breadcrumb at the top shows the repository, the file, and the function or block around the cursor. The status bar shows the path inside the repository. Both look the same wherever I start Neovim ([ADR 0013](docs/decisions/0013-what-each-row-shows.md)). With splits, the breadcrumb follows the window you are in, and the line above each split names its repository and file. `1<Ctrl-g>` shows the full path once. `<Space>;` puts a letter on each part: press one to open its menu.
- [x] Copy a path, and open the source in a split
  - `<Space>fy` copies the path of this file as seen from the folder where I started Neovim. `<Space>fY` copies the full path. A message shows what was copied. For a file outside that folder, both copy the full path.
  - With the cursor on a name, `<Ctrl-w>]` opens its definition in a split below (needs a language server). With the cursor on a file path, `<Ctrl-w>f` opens that file in a split below. Both keys are Neovim's own.
  - For a split on the right, press `<Space>|` first, then `gd` for the definition or `gf` for the file.
- [x] Open files, splits and marks, with the LazyVim keys ([ADR 0012](docs/decisions/0012-open-files-tabs-and-marks.md) explains why I skip Vim tabs)
  - `H` and `L` go to the previous and next open file. Vim's own meaning, the top and bottom line of the screen, is gone.
  - `<Space>bd` closes this file and keeps its split. In Oil it closes Oil. `<Space>bo` closes the other files. Both ask first when a file has unsaved changes.
  - `<Space>|` splits to the right and `<Space>-` splits below. `<Ctrl-h>`, `<Ctrl-j>`, `<Ctrl-k>` and `<Ctrl-l>` move between splits. `<Ctrl-w>q` closes one. `<Space>wm` shows this split in full size, and again puts it back.
  - `mA` marks this spot and `` `A `` jumps back to it from any file, also after a restart. Any capital letter works, except for files in a temporary folder. `<Space>sm` lists these marks.
  - `<Esc>` clears the search highlight. That was the job of `<Ctrl-l>`.
- [x] Language servers: Lua, Clojure, Terraform and TypeScript, in `lsp/`
  - They give the symbol list, the breadcrumb and warnings. `gd` goes to the definition, and shows a list when there are several. Neovim's own keys work too: `K` for help, `grr` for references, `grn` to rename. In a language without a server, `gd` is Vim's text search inside the file. In Clojure files `K` belongs to `conjure`, so it needs a running nREPL.
  - In a Clojure project, `clojure-lsp` needs a working `clojure` or `bb` command there. Without it, a question appears when I open a file: answer `2` to ignore it.
  - In `.ts` and `.tsx`, the same keys work with TypeScript 7. Press `gra` for a quick fix. When I accept a completion for an exported name, the server adds or updates its import.
  - On an Apple Silicon Mac, install the native server with `mise use -g 'github:microsoft/TypeScript[asset_pattern=typescript-darwin-arm64.tgz,strip_components=1,bin_path=lib,rename_exe=tsc-lsp]@7.1.2'`. Open a new shell and run `tsc-lsp --version`. The server needs neither Node nor Bun and does not change the project's TypeScript version. If the versions differ, the editor and the project's type-check command can disagree.
- [x] Format on save: `conform.nvim`
  - Works for Clojure and EDN (`cljfmt`), Terraform and HCL (`terraform fmt`), and Lua (`stylua`). `<Space>cf` formats by hand.
  - For `.ts` and `.tsx`, Conform uses the first installed tool with a formatter config: Biome, Oxfmt, then Prettier. Install the formatter in the project so the editor and the project use the same version. With no formatter config, save and `<Space>cf` leave the file alone.
  - ESLint, Biome lint and Oxlint still run through the project's lint command. Saving does not apply lint fixes or organize imports.
  - Most other languages in `conform.lua` do nothing until their tool is installed. `:ConformInfo` shows what is missing.
- [x] Brackets and the current block: `rainbow-delimiters.nvim` and the indent guides of `snacks.nvim` ([ADR 0005](docs/decisions/0005-brackets-and-block-line.md))
  - Each pair of brackets has the colour of its depth: blue, rose, copper, mint, then blue again.
  - The violet line marks the block around the cursor. In Clojure that is the form that starts on the cursor's line, or else the nearest form around it. It looks only at the line, so moving left and right does not change it.
  - To hide the guides for a moment: `:lua Snacks.indent.disable()`.
- [x] Tools that this config needs, on a new machine: `mise use -g stylua@2.7.0 lua-language-server@3.19.4 terraform-ls@0.39.1 github:weavejester/cljfmt@0.16.6 github:clojure-lsp/clojure-lsp@2026.10.15-11.42.38 github:dandavison/delta@0.25.0 github:jesseduffield/lazygit@0.69.0 terraform`, and `brew install tree-sitter-cli ripgrep yazi`
  - `tree-sitter-cli` builds the parsers behind highlighting and selection. It also needs a C compiler: `xcode-select --install`. Without them, the parsers do not build.
  - `ripgrep` runs the text search on `<Space>/`.
- [x] Sessions: `persistence.nvim`
  - It saves the open files when I quit. To get them back, open `nvim` in the same folder and press `<Space>qs`. In a git repository, each branch other than `main` and `master` has its own session.
- [x] Completion while I type: `blink.cmp` ([ADR 0004](docs/decisions/0004-completion-with-blink.md) compares five configs and Neovim's own completion)
  - The menu opens by itself. Suggestions come from the language server, from file paths and from words in open buffers. Markdown and plain text get only file paths, so prose stays quiet.
  - `<Enter>` or `<Ctrl-y>` takes the selected item. `<Ctrl-n>` and `<Ctrl-p>` move. `<Ctrl-e>` closes the menu, and then `<Enter>` makes a new line again. These are the LazyVim keys; the ADR has the one line to change for `<Tab>`, as in VS Code.
  - The first item is already selected. So after a word that is already complete, the first `<Enter>` takes the item and the second one makes the new line.
  - The documentation of the item opens beside the menu, and `<Ctrl-f>` and `<Ctrl-b>` scroll it. After `(` or `,` a window shows the parameters of the function, and `<Ctrl-k>` shows or hides it.
  - `u` takes back the accepted text. In Terraform, where the server sends snippets, one `u` also takes back what I typed before it.
  - On the command line, `<Tab>` after `:` opens the same menu. Search with `/` is unchanged.
  - `<Ctrl-Space>` opens the menu by hand, but only after macOS frees it (see Treesitter above).
  - The first time I press `i` after the install, it downloads a small fuzzy matcher from GitHub while I type. If the download fails, one line says so. Completion still works, only slower, and a restart tries again.
  - To learn: [part 6 of Neovim from Scratch](https://www.youtube.com/watch?v=GKIxgCcKAq4) with [its code](https://github.com/jakobwesthoff/nvim-from-scratch/blob/80fe51bd48f11eddac764d1bbded984733471198/lua/plugins/blink-cmp.lua).

## Coming from VS Code

The keys on the left are the VS Code defaults on a Mac. In this file `Ctrl` is the Control key `⌃`, not Command. "Server" means the language needs a language server: today Lua, Clojure, Terraform and TypeScript.

| I want to | VS Code | Here |
|---|---|---|
| open a file by name | `⌘P` | `<Space><Space>` |
| **list the symbols in this file** | `⇧⌘O` | `gO` |
| search text in all files | `⇧⌘F` | `<Space>/` |
| go to the definition, and back | `F12`, `⌃-` | `gd`, `<Ctrl-o>` (server) |
| open the definition to the side | `⌘K F12` | `<Space>\|`, then `gd` (server) |
| find all references | `⇧F12` | `grr` (server) |
| rename a symbol | `F2` | `grn` (server) |
| get a quick fix | `⌘.` | `gra` (server) |
| jump to the next problem | `F8` | `]d` (server) |
| accept a suggestion | `Enter` or `Tab` | `<Enter>` or `<Ctrl-y>` |
| show the parameters of a function | `⇧⌘Space` | opens after `(` or `,`; `<Ctrl-k>` (server) |
| comment a line | `⌘/` | `gcc` |
| copy the full path of this file | `⌘K P` | `<Space>fY`, or `<Space>fy` for the relative path |
| find a symbol in the whole project | `⌘T` | no key yet: `:lua Snacks.picker.lsp_workspace_symbols()` (server) |
| list all problems | `⇧⌘M` | no key yet: `:lua Snacks.picker.diagnostics()` (server) |
| search all commands | `⇧⌘P` | no key yet: `:lua Snacks.picker.commands()` |
| see the project tree | `⇧⌘E` | `<Space>e`. `-` opens one folder at a time |
| next and previous open file | `⌥⌘→`, `⌥⌘←` | `L`, `H` |
| split the editor | `⌘\` | `<Space>\|` |

When I forget a key, `<Space>sk` searches all of them by what they do.

To learn the keys, keep the cheatsheet open in a browser beside Neovim. It is not part of this config folder: on a new machine, build it once from the dotfiles repository with Bun, in `apps/dotfiles-cheatsheet/`: `bun install --frozen-lockfile`, then `bun run install-page`. That puts the page at `~/.local/share/dotfiles-cheatsheet/index.html`; open that file. It finds a key by the task or by its VS Code key, marks ten keys for the first week, and shows how a verb and an object combine. Click a row marked "story" to read where its key comes from, with the help page that says so. Three more sheets on the same page teach the keys of lazygit, herdr and Ghostty, and the search looks in all four.

## After an upgrade

The story behind this rule, and behind the background install: [how Neovim stopped me from typing](docs/investigations/2026-12-27-neovim-stopped-me-from-typing.md).

Quit every Neovim **before** `brew upgrade neovim`. Homebrew deletes the files of the old version, and an open Neovim still loads some of them later. The sign is an error such as `module 'vim.lsp.client' not found` on save. The file is still saved; quit and open Neovim again.

## Backlog

In the order I want to try them. One at a time, and only when I feel the need.

- [ ] **Language servers and Mason: I am learning them, and I am ready to talk about them.** Agents: explain, compare and propose freely. A new server or tool goes in after I say yes.
  - What runs today: the four servers in `lsp/`. `mise` installs the programs, and there is no Mason. [ADR 0007](docs/decisions/0007-language-servers-with-vim-lsp.md) says why I stay with `mise`, and how I use [Mason's online list](https://mason-registry.dev/registry/list) as a catalogue. [ADR 0008](docs/decisions/0008-stay-on-lazy-for-now.md) says why I stay on `lazy.nvim` and do not move to `vim.pack`.
  - To learn: `:help lsp-quickstart`, then [part 4 of Neovim from Scratch](https://youtu.be/b17g20II6SQ) with [its code](https://github.com/jakobwesthoff/nvim-from-scratch/blob/82d8d9a578c827d62f84c0b286c7cd97b8b6cd25/lua/plugins/lsp.lua), which uses Mason. In a Lua file, `:checkhealth vim.lsp` shows what is running.
- [ ] **Neovim basics.** I am still close to a beginner. The first gap: options, and when to use `vim.o` or `vim.opt`. Start with `:help lua-options`.
- [ ] **The Snacks picker.** I like it more than the pickers in VS Code. Learn it well, because the file tree searches with the same picker.
- [ ] **A file tree that shows only what matters now.** The Snacks explorer is on trial until 11 January 2027. Then I keep it, or switch to [`neo-tree.nvim`](https://github.com/nvim-neo-tree/neo-tree.nvim/tree/0375b1b63cf86310840abe85cd55aa2a4317bba3) for its git marks across repositories.
  - The problem: in a project with many repositories, one change touches several of them. A tree that is always open makes me fold and unfold folders just to see the few that matter.
  - The idea that stays open: the tree folds itself around a search by meaning, across all the repositories of the task, and a coding agent in another terminal tab can read it and change it too. A search in December 2026 found no plugin that does this, so I would have to write and maintain it.
- [ ] **`mini.ai`.** More text objects. Its default setup breaks `<Ctrl-Space>`, `<Enter>` and `<Backspace>`. [ADR 0001](docs/decisions/0001-selection-keys-follow-lazyvim.md) has the setting that fixes it.

## References

- [MrJakob's setup](https://github.com/jakobwesthoff/nvim-from-scratch/tree/main)
