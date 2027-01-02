---
status: needs-re-review # agent-draft | needs-re-review | reviewed
reviewed_at: 2026-12-30 # date set by Thomas only
scope: dotfiles, tools, skills, proposed-ci, proposed-agent-box
review_triggers:
  - new download, plugin build hook, or symlink
  - CI gains secrets, write scope, or deploy
  - before making repo public
---

# Threat model for workspace dotfiles, tools, and proposed CI

Third-party code running on the Mac with user logins carries higher risk than secret-free CI. Two things must happen before the repository goes public: the leak guards are closed, and Thomas signs off the risks he accepts. The local risks below can wait, but each one needs a decision.

## Decisions for Thomas

1. **Close leak guards (blocks going public):** configure the external denylist, tighten secret and filename checks, enable git hooks, and audit all-branch history.
2. **Sign off proposed acceptances (blocks going public):** mark approved `Proposed: accept` rows `Accepted`.
3. **Choose local supply-chain pins (fix now or defer):** add `mise.lock` with a cooldown, pin `lazy.nvim` bootstrap, disable Oh My Zsh updates, and decide on `blink.cmp` checksums and the pinned personal Mermaid fork.
4. **Choose local runtime boundaries (fix now or defer):** gate project formatters, language servers, nREPL, and `.lazygit.yml` in foreign repos; decide on live `skills/` links, clean-tree `dotfiles-sync.py push`, and shell-history filtering.

## Public disclosure rule

Exclude any line exposing a secret, employer, client, person, private path, or service outside the Mac. Commodity tools and documented defaults can stay because local code already reads configs and ports. Still, real protection lives at the boundary (loopback binding, pinning, sandboxing), not in hiding tool names.

## Trust boundaries

```mermaid
---
title: Trust boundaries for dotfiles, tools, agents, and proposed CI (system level)
---
flowchart LR
  Authors[Upstream] -->|code runs as user| Mac[Mac with logins]
  Agents[Agents with live skills] -->|edit files and run commands| Mac
  Mac -->|dotfiles-sync pull and git push| Repo[GitHub repo]
  Repo -->|dotfiles-sync push| Mac
  Repo -->|merge to main or manual dispatch| CI[Proposed CI, no secrets]
  Authors -->|pinned actions, partly pinned tools| CI
```

Not shown: lockfiles, local loopback services, and manual history audits.

## Controls, limits, and attack categories

Agents set `status: agent-draft` on creation and `needs-re-review` after editing a `reviewed` file; only Thomas sets `reviewed`, updates `reviewed_at`, or changes `Proposed: accept` to `Accepted`.

Rows cover Spoofing, Tampering, Repudiation, Information Disclosure, Denial of Service, and Elevation of Privilege (STRIDE) from the [host-runtime playbook](playbooks/host-runtime-and-niche-ecosystem-safety.md). The Clojure example keeps [its own threat model](examples/clojure-devsecops/threat-model.md).

| Area (STRIDE) | Control and limit | Check and state |
|---|---|---|
| `git-leaks` (Information Disclosure) | `dotfiles-sync.py pull` and `tools/check.py` check known key shapes and home paths; `tools/leak-scan.py` checks an external denylist when configured. Limit: pattern checks cover known shapes and text bodies only, and hooks need local setup, so a person reviews diffs and all-branch history. | `./tools/check.py`, `gitleaks`, `leak-scan.py`; **Accepted** (single-commit history audited; local denylist active) |
| `mac-supply-chain` (Tampering, Elevation of Privilege) | `lazy-lock.json` pins 23 Neovim entries (auto-check off); `lazygit` pins `0.69.0`; personal fork `grammar-grove/tree-sitter-mermaid` pins one revision; `blink.cmp` checks a release SHA-256. Limit: `lazy.nvim` bootstrap, on-demand parser builds, `:Lazy update` cooldowns, shared-release checksums, unpinned `mise` tools (no `mise.lock` or `minimum_release_age`), and `.zshrc` Oh My Zsh, `mise`, and `colima` hooks rely on review. The optional TokenEconomizer clone sees prompts and tool results in `omp`, Claude Code and Antigravity with user permissions; `dotfiles/README.md` requires a reviewed local build, but nothing enforces it automatically. | Inspect configs; **Open** |
| `untrusted-repos` (Tampering, Elevation of Privilege) | Vetting before opening, `disable_autoformat`, and `lazygit` blocking launch outside repos with auto-fetch and updates off. Limit: unvetted repos can invoke project formatters on save, four language servers, nREPL discovery, `.lazygit.yml`, and Git hooks, so foreign code requires review or isolation. | `./tools/check.py --only nvim`; **Open** |
| `agent-permissions` (Tampering, Denial of Service) | `tests/nvim/helpers.lua` gives every child Neovim a fake clipboard. Limit: agents run with user permissions and live `skills/` symlinks (`tools/install.sh`), relying on review and separate working copies. nono 0.84.0 blocked direct reads of fake secrets in a trial, but not a hard link made before it started; no agent runs in it yet. | `./tools/check.py --only nvim`, `install.sh`; **Open** |
| `sync-push` (Tampering) | `dotfiles-sync.py push` backs up files and checks `HEAD` tracks the config. Limit: `push` syncs the working tree, so a person checks `git status` first. | `./tools/check.py --only sync`; **Open** |
| `screen-share` (Information Disclosure) | Manual demo hygiene. Limit: plaintext shell history can show commands until a `zshaddhistory` filter and cleanup exist. | Inspect `.zshrc`; **Open** |
| `spoofing` (Spoofing) | The local model helpers call loopback only, and lockfiles pin plugin commits. Limit: commits are unsigned, slugs need manual checks, and loopback ports rely on machine isolation. | `./tools/check.py --only dotfiles`; **Open** |
| `proposed-ci` (Tampering, Information Disclosure, Denial of Service) | `.github/workflows/checks.yml` pins three Actions by SHA and `mise` by SHA-256, sets `permissions: {}`, job `contents: read`, `persist-credentials: false`, no secrets, 10-minute cap, and per-ref concurrency on `push` to `main` (merge-only) and `workflow_dispatch`. Limit: `python` and `zsh` float without a lockfile; `main` runs write `main`'s cache. | `.github/workflows/checks.yml`; **Accepted** (cache); **Open** (pinning) |
| `commit-attribution` (Repudiation) | Single-owner repo; pull requests note agent work. Limit: agent commits use the owner's identity. | PR review; **Accepted** |

The Application Security Verification Standard (ASVS) targets web services, not local dotfiles. Supply-chain Levels for Software Artifacts (SLSA) provenance does not apply without published artifacts, while dependency checksums and lockfiles still apply.

## Planned controls for the agent box

[Decision 0001](docs/decisions/0001-run-coding-agents-in-a-box-without-a-network.md) proposes *a network-free box* for coding agents, called *the box* below. None of these controls is built, and the existing rows above do not rely on them.

![Agent box boundary and four openings (system level, proposed, not built)](docs/decisions/0001-diagrams/01-box-boundary.svg)

Not shown: the incoming Git bundle that seeds the box, the `omp auth-broker` login refresh loop, and the v0.2 package download container.

![Escalation ladder and attacker goals (threat-scope level, proposed, not built)](docs/decisions/0001-diagrams/02-threat-scope.svg)

Not shown: exact Rust crate versions, `omp` client token config fields, and v0.2 package-registry rules.

omp on the Mac is trusted and pinned: it is already installed for trusted work and holds the logins, so the box does not contain a fault in it. omp inside the box is not trusted. The values below apply to v0.1 unless marked v0.2; exact versions and limits live here because they change more often than the decision.

| Item | Planned value | State |
|---|---|---|
| Virtual machine | Apple `container` 1.8.0, `--network none` | Installed, tested with the prototype |
| Direct libraries in `box-guard` | `vte`, `libc` and `httparse`, with a committed `Cargo.lock`, an exact version in `rust-toolchain.toml`, and `cargo build --locked`. `libc` and `httparse` run a `build.rs`. I read the diff of `Cargo.lock`, and no scanner checks it | **Not built** |
| `unsafe` code | None in `broker.rs`, enforced by `#![forbid(unsafe_code)]` | **Not built** |
| API paths in the broker | `/v1/messages`, `/v1/responses` and `/v1/chat/completions`. Not `/v1/pi/stream` or `/v1/tunnel`, and no `Upgrade` header | **Not built** |
| Size of one request and one answer | TBD, one fixed limit each | **Not built** |
| Tools at the provider | v0.2: all refused, with `web_fetch`, `web_search`, `mcp_servers` and `type: "mcp"` as test cases. Web addresses for images and files too. **Open in v0.1:** a hostile agent can send the project's content out this way | **Not built** |
| Headers | v0.2: fixed list. TBD: which `anthropic-beta` values Claude Code needs | **Not built** |
| Requests and bytes for each session | v0.2: TBD, after 10 real sessions. In v0.1 I will set a spending limit on the Claude API key to stop a loop | **Not built** |
| Size of the raw Git bundle | TBD, counted while it arrives from the box | **Not built** |
| Shells in the box | All behind `box-guard tty`, also the one for commits | **Not built** |
| Package download | v0.2: only `registry.npmjs.org`, `pypi.org` and `files.pythonhosted.org`. No `git+` source, no direct archive link. TBD: how to block private and link-local addresses | **Not built** |
| Login service | omp 19.8.14, `auth-broker` and `auth-gateway`, started on the Mac's loopback only | **Not set up** |
| Token for `box-guard` | A client entry in the file for `omp auth-gateway serve --clients`, with `models` set. Never `auth-gateway.token` or `auth-broker.token`. The entry must not contain `accounts`: a client with an `accounts` list can never use a stored API key | **Not set up** |
| Claude login | A paid API key. The file in `OMP_AUTH_BROKER_ACCOUNT_POOL_FILE` holds `"anthropic": {"accounts": [], "apiKeys": true}`, so the gateway cannot see a Claude subscription | **Not set up** |
| Memory in the box | `memory.backend: off`. No mount of, and no route to, the Mac's Mnemopi, Hindsight or local memory | **Not built** |
| omp in the box | A custom provider with `api: anthropic-messages` or `api: openai-responses`, not `transport: pi-native`. `providers.deltaTunnel: false` | **Not tested** |
| Claude Code through the gateway | Start with `ENABLE_TOOL_SEARCH=false`, because of an [open bug](https://github.com/can1357/oh-my-pi/issues/23827) | **Not tested** |

## Verification commands

Run from the repository root:

```sh
./tools/check.py
mise x gitleaks@8.30.1 -- gitleaks git --redact --log-opts=--all .
python3 -I tools/leak-scan.py
```

## Revision history

| Date | Author | Summary |
|---|---|---|
| 2027-01-02 | agent | Added boundary and threat-scope SVG diagrams to the agent box section and trimmed repeated prose. |
| 2027-01-02 | agent | Clarified that the box does not defend against code already running as the macOS user. |
| 2027-01-01 | agent | Added planned versions and limits for the proposed agent box, moved from decision 0001. |
| 2026-12-31 | agent | Added multi-harness TokenEconomizer (`omp`, Claude Code, Antigravity) to `mac-supply-chain` and the nono trial result to `agent-permissions`. |
| 2026-12-30 | Thomas | Signed off `Proposed: accept` items as `Accepted`, renamed the check script to `tools/check.py`, enabled merge-only CI workflow with Markdown link check. |
| 2026-12-30 | agent | Initial draft for dotfiles, `tools/check.py`, and proposed CI. |
