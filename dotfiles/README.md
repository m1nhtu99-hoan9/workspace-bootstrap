# Dotfiles

Ten configs that I want on every machine. They are copies: a small script moves them, and I say which way.

| Repository path | Live path | Scope |
|---|---|---|
| `dotfiles/nvim/` | `~/.config/nvim/` | Everything |
| `dotfiles/herdr/config.toml` | `~/.config/herdr/config.toml` | This file only; runtime files stay out |
| `dotfiles/ghostty/config.ghostty` | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` | This file only; no backups |
| `dotfiles/lazygit/config.yml` | `~/Library/Application Support/lazygit/config.yml` | This file only; runtime state stays out |
| `dotfiles/zsh/.zshrc` | `~/.zshrc` | This file only |
| `dotfiles/mise/config.toml` | `~/.config/mise/config.toml` | This file only: the tools that every folder gets |
| `dotfiles/omp/`, `dotfiles/cursor/`, `dotfiles/copilot/` | `~/.omp/agent/`, `~/.cursor/`, `~/.copilot/` | Only these files: the agent hooks. Nothing else there is deleted |
| `dotfiles/tokeneconomizer/config.json` | `~/.tokeneconomizer/config.json` | This file only: facts-only defaults; learned state and clone stay untouched |

## Sync changes

From the repository root:

```sh
tools/dotfiles-sync.py              # list what differs
tools/dotfiles-sync.py pull nvim    # machine -> repository, then read `git diff` and commit
tools/dotfiles-sync.py push nvim    # repository -> machine
```

On a new Mac, `push nvim herdr ghostty lazygit zsh mise omp cursor copilot tokeneconomizer` sets up everything. Run `xcode-select --install` first: it brings Git and the Python that the script needs.

Both commands make an exact copy, so they also delete files. Nothing is lost: after a `pull`, git has the old version, and before a `push`, the live files go to `~/.local/state/dotfiles-backup/`. If both sides changed, `pull` first and use `git diff` to put back what you still want from the repository.

## TokenEconomizer

TokenEconomizer records recurring environment traps in a repository and delivers those facts to later sessions. This setup shares one facts-only settings file (`dotfiles/tokeneconomizer/config.json`) so `loopguard`, `toolprune`, `feedback` and `history_import` stay off across every harness, keeping TokenEconomizer's own model calls at zero.

This setup requires a reviewed local build at `~/.tokeneconomizer/src` that is not published yet. A new Mac cannot install that build from this README alone until a reviewed build is published.

| Harness | State | How it was tested | Limits |
|---|---|---|---|
| `omp` | Supported | Hook tests (`tools/tests/test_hooks.py`) and real sessions: a learned fact reached a later session | Token savings unmeasured; requires the reviewed local build at `~/.tokeneconomizer/src` |
| Claude Code | Supported | Real sessions: a learned fact reached a later session | Project `.claude/settings.json` `TE_*` env vars can override global settings; keeps its own copy of the code |
| Antigravity (`agy`) | Supported | Real sessions: a learned fact reached a later session | Learns from a session only after ten quiet minutes; keeps its own copy of the code |
| GitHub Copilot (CLI and Visual Studio Code) | Alpha | Not tested in this setup | Nobody has run Copilot with this config on this machine |

Always sync the facts-only settings **before** enabling any harness plugin so the first session never runs with upstream defaults:

```sh
tools/dotfiles-sync.py push tokeneconomizer
```

Then enable the harnesses you use from your reviewed local clone at `~/.tokeneconomizer/src`:

- For `omp`, run `tools/dotfiles-sync.py push omp` and restart open `omp` sessions. Check with `/te status`. Remove by deleting `~/.omp/agent/hooks/pre/tokeneconomizer.ts`.
- For Claude Code, add the local clone as a plugin marketplace (`claude plugin marketplace add ~/.tokeneconomizer/src` and `claude plugin install tokeneconomizer`). Check with `/tokeneconomizer:status`. Remove with `claude plugin uninstall tokeneconomizer` and `claude plugin marketplace remove tokeneconomizer`.
- For Antigravity (`agy`), run the commands below. They build the plugin outside the clone. Check with `~/.tokeneconomizer/bin/te --host antigravity status`, run in a repository. Remove with `agy plugin uninstall tokeneconomizer`.
- For GitHub Copilot (alpha, untested here), sync `tokeneconomizer` settings first, then follow upstream's `plugin/README.md` for Copilot CLI or Visual Studio Code pointing at the reviewed local clone. Check with `~/.tokeneconomizer/bin/te --host copilot status` and remove through Copilot's plugin uninstall command.

```sh
bundle=$(mktemp -d)
git -C ~/.tokeneconomizer/src archive HEAD | tar -xf - -C "$bundle"
(cd "$bundle" && python3 scripts/build_plugin.py --out market)
agy plugin install "$bundle/market/tokeneconomizer"
```

After a change in the local clone, uninstall the Claude Code and Antigravity plugins and install them again.

To remove TokenEconomizer completely after uninstalling harness plugins, delete `~/.tokeneconomizer`.

Use the config's name in the commit: `feat(nvim):`, `feat(herdr):`, `feat(ghostty):`, `feat(lazygit):`, `feat(zsh):` or `feat(mise):`. Small things such as a theme need no story.

**Keep private things out.** This repository is meant to be public. `pull` stops at known token shapes, at an `export` of a secret, and at the full path of my home folder. It does not know every secret, so read `git diff` too. Installers often add the full home path to `.zshrc`: replace it with `$HOME`, in double quotes.

**Why Python and `rsync`:** both work on a new Mac before `mise`, a JVM or a compiler is there. An older version worked out the direction from git history and refused more. It was almost twice as long, and git and the backup already protect the same files.

To load a change:

| Config | How |
|---|---|
| zsh | Open a new shell |
| mise | Run `mise install` |
| herdr | Run `herdr server reload-config`. Running agents stay open |
| Ghostty | Press `⇧⌘,` |
| lazygit | Quit and open it again |
| Neovim | Quit and open it again |

If you change a key in lazygit, herdr or Ghostty, or upgrade one of them, update its sheet in `apps/dotfiles-cheatsheet/src/data/sheets/`, run `bun run manifest` there (it needs Bun) to refresh `data.manifest.json`, and run `tools/check.py`. It names each key and quote that is no longer true.

**Before you change Node or Bun for everyone:** `codex` and `cdktf` are installed inside the global Node. A new global version takes them away from every agent on the machine. Pin the version in the project instead, with `mise use node@24` in its folder.

A new machine also needs these, which are not kept here:

- **mise:** a `~/.tool-versions` with the global versions of Node, Java and Go.
- **zsh:** Oh My Zsh, Powerlevel10k with its `~/.p10k.zsh`, zoxide, mise, and a `~/.zprofile` that loads Homebrew.
- **Ghostty:** any Nerd Font (for example, GoogleSansCode Nerd Font) with xterm colour and icon support. Font and colour scheme are intentionally not mandated — varying a small visual cue like font or theme per machine makes it easy to tell which machine you are on during deep work.
- **Neovim:** the tools listed in [`nvim/README.md`](nvim/README.md).

## Neovim

The live folder is a copy and not a symlink on purpose. With a symlink, the config would disappear whenever this repository is on a branch without it.

After a pull, make one commit for each change, and keep that change whole. A new plugin comes with its colours, its README entry, its decision record in `nvim/docs/decisions/` and its line in `lazy-lock.json`. The config must start after every commit. These areas help you find what belongs together:

| Area | Files | Commit prefix |
|---|---|---|
| themes | All of `lua/themes/` and `colors/`, and `lua/plugins/kanagawa.lua` | `feat(nvim):` with the theme name |
| plugins | The rest of `lua/plugins/`, and `lazy-lock.json` | `feat(nvim):`, or `chore(nvim):` for a lock update |
| core | Everything else | `feat(nvim):`, or `docs(nvim):` for the config README |

### Add or change a theme

1. Copy `nvim/lua/themes/celestial.lua` to `<name>.lua` and change the colours. The fields are documented in `palette.lua`.
2. Add `nvim/colors/<name>.lua` with the one line `require('themes').load '<name>'`, and add the name to `M.names` in `themes/init.lua`.
3. Run `tools/check.py --only nvim`. All three custom themes (`celestial`, `mayukai`, `velvet`) must pass contrast and OKLab checks. Plain Kanagawa is left as its author made it.
4. Look at it: open code in a real Neovim, choose the theme with `<Space>tn`, and open `nvim/lua/themes/<name>.lua` in a split. Every save of that file repaints the screen. Try a search and a selection.

### What I like

- **I said:** purple and yellow go well together, the violet line that marks the current block is right, highlighted text needs good contrast, and I love Celestial.
- **An agent guessed, and I have not confirmed:** strong red and lime green should not dominate, and table keys should differ from plain variables. Ask me before treating either one as a rule.

### Traps that already cost time

- **Kanagawa's compiled cache stays off.** The cache hid theme edits until `:KanagawaCompile` ran, all themes would share one cache file, and loading is not faster with it.
- **Do not call `kanagawa.setup()` to switch themes.** Each call merges into the previous config, so old colours stay. Theme changes start from a copy of the defaults in `themes/init.lua`.
- **Search matches need light text.** A selection hides the match colour but keeps its text colour.
- **Many Treesitter guides are too old.** Use the `main` branch of `nvim-treesitter`. A guide that calls `require('nvim-treesitter.configs')` describes the old `master` branch and fails here.
- **A red `index.lock` error in `:Lazy`** means a git download was interrupted. Quit every Neovim, check with `pgrep -fl git` that nothing runs, then delete the lock file named in the error.
