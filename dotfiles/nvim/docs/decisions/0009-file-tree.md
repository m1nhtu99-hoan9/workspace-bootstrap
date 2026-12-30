# 0009: Left file tree with the Snacks explorer

- Status: Accepted on trial, from 2026-12-28 to 2027-01-11. Then I keep it or switch to `neo-tree.nvim`
- Scope: left file tree in `lua/plugins/snacks.lua`, split header guard in `lua/plugins/dropbar.lua`, untracked colour in `lua/themes/`
- Also since 2026-12-29: Yazi (`<Space>y`, `lua/plugins/yazi.lua`) shows folders one level at a time with a preview. The trial of the tree goes on.

## Design goals

Goals 1 through 5 come from the initial brief and `README.md`. Goal 6 covers multi-repo projects with coding agents in other terminal tabs. Goal 7 records two wishes from `README.md` that no candidate meets.

| Goal | Origin | Pass check |
|---|---|---|
| 1. Non-intrusive chrome | Asked | Hidden on start; one key toggles back to the same window and split layout; leaves `dropbar`, `statuscolumn`, Oil `-`, `winborder`, sessions, and the violet line intact in all four themes. |
| 2. LazyVim keys | Asked | `<leader>e`/`<leader>fe` (root) and `<leader>E`/`<leader>fE` (cwd) work; `l`/`h`/`<CR>` move; no clash with existing keys. |
| 3. Fuzzy tree search | Asked | Typing `dlr` inside the tree matches `beta/pkg/net/http/client/dialer.lua` while keeping its parent folders visible. |
| 4. Multi-level fold | Asked | One key folds all four levels; one key unfolds four levels under a folder. |
| 5. Low weight, familiar | Asked | Adds zero plugins and reuses the `snacks.nvim` picker mental model (a tool already installed wins a tie). |
| 6. Multi-repo and live disk | Inferred | Shows three sibling repos under one root, reveals the current file, shows git marks, and displays a file created by another process within two seconds. |
| 7. Meaning filter and agent control | README | Filter the tree by semantic meaning, and let a coding agent in another tab read or reshape the tree view. **No candidate meets either wish.** |

## Candidates against goals

We ran each candidate in Neovim 0.13.0 on the same workspace of three sibling git repositories (`alpha`, `beta`, `gamma`, four levels deep) across Celestial, Mayukai, Velvet, and Kanagawa. Every result in the table was **tested** in live terminal captures. We only **read** the docs for `nvim-tree.lua` and `mini.files` (floating columns, not a left tree), because neither beats the finalists on a goal. A second agent repeated the search, fold, session and one-key tests, and corrected the search result of `neo-tree.nvim`.

| Goal | No tree (picker + Oil) | Snacks explorer (proposed) | `neo-tree.nvim` |
|---|---|---|---|
| 1. Non-intrusive | Pass (no sidebar) | Pass (with 1-line `dropbar` filter; clean session restore) | Fail (blanks `dropbar`; default `bind_to_cwd` breaks sessions; `bind_to_cwd = false` restores a dead empty split) |
| 2. LazyVim keys | Fail (no `<leader>e`) | Pass | Pass (adds `<leader>ge` single-repo git tree) |
| 3. Fuzzy tree search | Fail (flat picker list) | Pass (`dlr` matched with parents kept) | Pass with `#` (`dlr` matched with parents kept). The more obvious key `/` matches only exact parts of a name, so `dlr` found nothing there |
| 4. Multi-level fold | Fail (single folder) | Pass (`Z` built in; `L` helper unfolds 4 levels) | Pass (`z` and `Z` built in) |
| 5. Low weight | Pass (0 plugins) | Pass (0 new plugins) | Fail (3 plugins: `neo-tree`, `plenary`, `nui`; needs `mini.icons` devicon mock) |
| 6. Multi-repo + live | Partial (Oil needs `<C-l>`) | Partial (3 repos, reveal, live watch, 1-repo git marks; **no git marks across sibling repos** under a non-git root) | Pass on tree (**shows per-repo git marks across all 3 repos** and live watch; `<leader>ge` is empty at a non-git root) |
| 7. Meaning + agent | Fail | Fail | Fail |

## Recommendation

Switch on the explorer inside `snacks.nvim` first. Both candidates search well, so three smaller things decide: it adds no plugin, it searches with the picker I already know, and a saved session comes back clean. `neo-tree.nvim` is better at one thing I care about: git marks across several repositories at once. If I miss those marks within two weeks, I switch.

Press `<leader>e` or `<leader>fe` for the git root, and `<leader>E` or `<leader>fE` for the working directory. Directory buffers and `-` stay with `oil.nvim` (`replace_netrw = false`), and fuzzy matching stays on with parent folders kept (`matcher.fuzzy = true`). Pressing `Z` folds all folders, while a 25-line typed helper on `L` unfolds four levels under the cursor.

Inside the tree, four keys keep the tree's own meaning instead of my normal one: `H` shows or hides hidden files, `L` unfolds, and `<C-j>` and `<C-k>` move down and up. `<C-l>` goes to the code and `<C-h>` comes back.

The guard in `lua/plugins/dropbar.lua` ignores non-file splits so a single code window keeps a clean top bar. Since 2026-12-29, the top rows also reject URL buffer names before Oil sets its buffer type. The shared path check fixes an [Oil error that could remove the custom status bar](../investigations/2026-12-29-status-bar-lost-its-colours.md). Setting `SnacksPickerGitStatusUntracked` in `lua/themes/palette.lua` and `lua/themes/kanagawa.lua` keeps untracked filenames readable.

## What it costs

- **No multi-repo git marks under a non-git parent.** Opening `<leader>E` above three sibling repos hides git marks, because the explorer git module queries `Snacks.git.get_root(cwd)` once. Pressing `<leader>e` inside one repo shows its marks.
- **No changed-files-only view.** Inside one repo, `neo-tree.nvim` can show only git-changed files on `<leader>ge`. With the Snacks explorer you jump between changed files with `]g` and `[g` instead.
- **One small helper to own.** The key `L` runs `expand_levels`, about 25 lines that use internal parts of `snacks.nvim`, so an update can break it. I cap it at four levels and 100 directories so huge trees cannot freeze Neovim.
- **Two README wishes stay open.** Still, neither finalist filters by semantic meaning or lets an external coding agent reshape the tree view, so those remain custom work for later.

## What we assumed

| Assumption | Basis (tested or read) | How to check again | If it is wrong |
|---|---|---|---|
| No extra plugin and clean sessions matter more than git marks across sibling repos | Inferred from my requests, not something I said | Use `<leader>E` across several repos for two weeks | Switch to `neo-tree.nvim` with a `PersistenceSavePre` hook to close its split |
| Four levels and 100 dirs on `L` feel fast on real repos | Tested on a 3-repo sample (14 entries) | Press `L` on a large multi-folder repo | Lower `max_depth` or `max_dirs` in `expand_levels` |
| The explorer git module checks only one root | Read in `snacks/explorer/git.lua`, tested on 3 repos | Open `<leader>E` on sibling repos after a `snacks.nvim` update | Remove the caveat from this record |
| No existing plugin filters by meaning or allows agent control | Read in plugin docs and `README.md` (Dec 2026) | Re-check Neovim releases before building a custom tree | Trial that plugin against goal 7 |

## How to undo it

Revert `lua/plugins/snacks.lua`, `lua/plugins/dropbar.lua`, `lua/themes/palette.lua`, and `lua/themes/kanagawa.lua`. Because zero plugins were added, `:Lazy clean` is not needed.
