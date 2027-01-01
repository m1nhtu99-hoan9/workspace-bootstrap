# What the checks cover

One command from the repository root (`tools/check.py`) runs every suite, away from my real Neovim, clipboard and session files:

| Suite | File | What it tests |
|---|---|---|
| `static` | `dotfiles/nvim/scripts/check-types.lua` + `stylua` | Formatting and full LuaLS type annotations on every named function |
| `luals` | `lua-language-server` | Type correctness across the config with dynamically resolved runtime and plugin paths |
| `nvim` | `tests/nvim/test_*.lua` (mini.test, one Neovim per file, in parallel; `--only nvim:<area>` runs one) | Child Neovim over RPC, only where plugins work together or a trap would cost work: clean boot, `-` and folders opening Oil, the theme after a restart, WCAG/OKLab contrast, unsaved text, cheatsheet keys, the formatter a project chose, the names on splits, the repository behind lazygit, the tree and the Git lists, help/C#/Mermaid queries, Enter in the completion menu. What a test is worth: `tests/nvim/AGENTS.md`. A first install runs for real on Linux before this suite; the background installer's lock, log and notices have no test |
| `cheatsheet` | `tools/tests/test_cheatsheet.py`; browser flows in `apps/dotfiles-cheatsheet/tests/e2e` (`bun run test:e2e`, needs Bun and Node) | The manifest hash, story quotes in exact help topics, repo herdr/Ghostty key bindings, lazygit binds against `lazygit --config`; Playwright holds search/filters/Back/Forward, landings and the phone layout |
| `sync` | `tools/tests/test_dotfiles_sync.py` | `dotfiles-sync.py`: pull, push, backups and refusals |
| `hooks` | `tools/tests/test_hooks.py` | Cursor, Copilot and omp secret hooks against `tests/secret_cases.json` |
| `dotfiles` | `tools/check.py` | A new zsh shell and its three `-lms` functions, mise tools, private paths |
| `leak` | `tools/leak-scan.py` | The private denylist |

Run `tools/check.py --fast` for a run of about 12 seconds (skips `lua-language-server`). The cheatsheet
browser tests run separately, with `bun run test:e2e` in `apps/dotfiles-cheatsheet`.
