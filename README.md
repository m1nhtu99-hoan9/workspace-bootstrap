# thomas-workspace

My working habits, written down so any coding agent can follow them and so I can change them freely. Nothing here belongs to an employer.
It holds six things: two writing skills, the playbooks behind them, the rules I give every agent, my dotfiles, a keybinding cheatsheet, and test cases.

## What is here

| Folder | What it holds | Start with |
|---|---|---|
| [`AGENTS.md`](AGENTS.md) | The always-on rules: reply modes, problem naming, the Postel rule, blind spots, hard stops | read it first; `CLAUDE.md` links to it |
| [`skills/w-thomas/`](skills/w-thomas/) | How I write and want to read prose, with an anti-slop layer and a scored eval corpus | `SKILL.md` |
| [`skills/w-engineering-design/`](skills/w-engineering-design/) | How to decide what an engineering view or diagram must let a developer inspect | `SKILL.md` |
| [`scorer/w-thomas-lean/`](scorer/w-thomas-lean/) | The Lean 4 source of `w-thomas-score`, the scorer the skill runs | `README.md` |
| [`playbooks/`](playbooks/) | Longer guides that load on demand: design lenses, refactoring, testing, writing, learning templates | the list at the end of `AGENTS.md` |
| [`memory/habits.md`](memory/habits.md) | Lessons distilled from past agent sessions, one rule each, with why | skim the group you need |
| [`evals/`](evals/), [`examples/`](examples/) | Cases that check the playbooks still teach what they claim | `tools/validate_package.py` |
| [`dotfiles/`](dotfiles/) | My Neovim, herdr, Ghostty, zsh and mise configs, kept in step with the live copies on the machine | [`dotfiles/README.md`](dotfiles/README.md) |
| [`apps/dotfiles-cheatsheet/`](apps/dotfiles-cheatsheet/) | The key cheatsheet as typed data and small modules, built into one offline HTML file | [`apps/dotfiles-cheatsheet/README.md`](apps/dotfiles-cheatsheet/README.md) |
| [`tests/`](tests/) | Neovim test cases and secret-scan fixtures; run all via `python3 tools/check.py` | [`tests/nvim/helpers.lua`](tests/nvim/helpers.lua) |
| [`tools/`](tools/) | `install.sh` links the skills into each harness; `leak-scan.py` guards commits | `tools/install.sh` |
| [`THREAT_MODEL.md`](THREAT_MODEL.md) | What could go wrong with outside code, agents, private data and CI, and what Thomas must decide before this is public | the decisions |
| [`CHANGELOG.md`](CHANGELOG.md) | What each version settles and what stays experimental | the newest version heading |

## Set up a machine

```sh
git clone <this repo> ~/repos/thomas-workspace
~/repos/thomas-workspace/tools/install.sh
```

The install script links both skills into `~/.claude/skills`, `~/.cursor/skills` and `~/.agents/skills`, builds the
scorer if `lake` is installed, and turns on the pre-commit hook. It never replaces a skill that already points
somewhere else; rerun with `FORCE=1` when you mean to.

Check the install:

```sh
w-thomas-score --version
w-thomas-score --check-docs skills/w-thomas
python3 -I skills/w-thomas/evals/test_score.py
```

## The privacy guard

This repository must never carry details of an employer, a client or a person. The pre-commit hook runs
`tools/leak-scan.py --staged`, which matches staged text against an optional private denylist kept outside the repository
(`~/.config/thomas-workspace/denylist.txt`, or `$THOMAS_WS_DENYLIST`). The list stays outside on purpose: a list of
the words you must not publish is itself something you must not publish.

- Exit 0: clean, or `NOT SCANNED` when the default denylist is absent. Exit 1: hits, printed as `path:line: 'term'`.
  Exit 2: `$THOMAS_WS_DENYLIST` names a missing file.
- If you get a hit, rewrite the passage with a role or a generic noun ("the legacy monolith", "the API gateway",
  "the feature lead"). Do not commit with `--no-verify`.
- The regex only catches words you listed. Before a first push, read the diff once for names the list does not
  know yet, and add them to the list.

## Changing a habit

Keep it cheap. Edit the rule where it lives, date the change in the same line, and keep one current state: the old wording
leaves. A rule that blocks a goal I stated gets flagged once, with evidence, then I decide.
