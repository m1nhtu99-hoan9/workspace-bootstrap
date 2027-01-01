# Changelog

The entries below list what each version changes. The format follows [Keep a Changelog (version 1.1.0)](https://keepachangelog.com/en/1.1.0/), and version numbers follow [Semantic Versioning (version 2.0.0)](https://semver.org/spec/v2.0.0.html).

Each version splits its scope in two:

- **Settled**: finished for this version. Changes come with a note here.
- **Experimental**: may change or go without notice.

## [Unreleased]

Planned for release candidate 0.2.0-rc.1. Both items are in review and are not in this release:

- A runner keeps a coding agent in a virtual machine without a network: `agent-box`.
- A filter checks that agent's requests and screen output: `box-guard`.

Review: https://github.com/m1nhtu99-hoan9/workspace-bootstrap/pull/6

## [0.1.0] - 2027-01-01

The first tagged set of rules, tools and pages, in two groups.

### Settled

- Rules and habits: `AGENTS.md`, `memory/habits.md` and `playbooks/`.
- The `w-thomas` writing skill and its scorer, `w-thomas-score`, built from `scorer/w-thomas-lean/`.
- Australian English as the spelling for prose.
- Neovim setup: seven small test files in `tests/nvim`, lazygit with delta, and four themes: celestial, kanagawa, mayukai and velvet.
- Cheatsheet in `apps/dotfiles-cheatsheet`, now the only page. The old HTML page is gone. To install it, navigate to the directory, run `bun install --frozen-lockfile`, then `bun run install-page`; see [apps/dotfiles-cheatsheet/README.md](apps/dotfiles-cheatsheet/README.md) for prerequisites. Pull request: https://github.com/m1nhtu99-hoan9/workspace-bootstrap/pull/8

### Experimental

- TokenEconomizer hooks for omp, Claude Code and Antigravity, and the Copilot alpha. Pull request: https://github.com/m1nhtu99-hoan9/workspace-bootstrap/pull/2
  - Why: token savings are not measured yet, and the setup needs a reviewed local build that is not published.
