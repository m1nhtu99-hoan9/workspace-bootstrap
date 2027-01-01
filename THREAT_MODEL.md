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

[Decision 0001](docs/decisions/0001-run-coding-agents-in-a-box-without-a-network.md) proposes a network-free box for coding agents. Rows marked implemented are on a branch that is in review. The existing rows above do not rely on the controls below. The values apply to v0.1 unless marked v0.2; exact versions and limits live here because they change more often than the decision.

The Rust source has 1,351 lines after default formatting. The estimate of 300 to 350 lines was wrong. The 1,200-line custom-code tripwire was reached before slice 3. [Decision 0001](docs/decisions/0001-run-coding-agents-in-a-box-without-a-network.md#revisit-when) has the comparison with tmux and Caddy.

omp on the Mac is trusted and pinned: it is already installed for trusted work and holds the logins, so the box does not contain a fault in it. omp inside the box is not trusted.

| Item | Planned value | State |
|---|---|---|
| Virtual machine | Apple `container` 1.8.0, `--network none`, 4 CPUs, 4 GiB. `bin/agent-box` inspects the started box and refuses a network, a published port or socket, SSH forwarding, or any mount besides the session socket | **Implemented; tested with a fake gateway** |
| `localhost` isolation | [`localhost.sh`](tools/box-guard/tests/localhost.sh) checks for a Colima connection, no connection from the box, and a final reply from the Mac's loopback listener. It creates and deletes a separate Colima profile | **Passed twice on the test Mac; TERM tested during Colima start and both probes** |
| `box-guard` build | Rust `1.96.0` with the `minimal` profile. Exact pins for `vte` `0.15.0`, `libc` `0.2.192` and `httparse` `1.10.1`. Use the committed `Cargo.lock` and `cargo build --locked`. `libc` and `httparse` run build scripts. Review changes to `Cargo.lock` by hand | **Implemented; slice 2 in review** |
| `unsafe` code | None in `broker.rs`, enforced by `#![forbid(unsafe_code)]`. PTY and signal calls stay in `tty.rs` | **Implemented** |
| API paths in the broker | Only `POST` to `/v1/messages`, `/v1/responses` and `/v1/chat/completions`; only messages also accepts `?beta=true`. Refuses upgrades, WebSocket headers, `Expect`, ambiguous lengths and non-CRLF lines. Decodes strict chunks without extensions or trailers | **Implemented** |
| Request and response limits | **First guess:** request body 16 MiB for coding context and inline images; response body 64 MiB for long streaming answers. Counts decoded bytes; each connection carries one request | **Implemented; normal workload sizing still open** |
| HTTP head limits | **First guess:** 32 KiB and 64 fields in either direction, allowing agent metadata while bounding parser storage. Both inbound key headers are replaced; hop-by-hop and token-bearing response headers are removed | **Implemented** |
| Broker resource limits | **First guess:** 16 active connections for parallel work; 5 seconds of idle time for request reads; 270 seconds for upstream reads and writes and client writes. The gateway's idle window is 255 seconds. The 600-second total deadline limits each socket operation; an error response gets a separate one-second grace | **Implemented; workload timing still open** |
| Broker disconnect and overload | A client gone during upstream silence can hold a slot until the 270-second idle timeout or 600-second total deadline. No extra disconnect watcher. Excess clients receive `503`; client socket-option failures do not end the broker. Transient descriptor or memory exhaustion retries after 100 ms | **Implemented; early disconnect release deferred** |
| HTTP failure codes | Malformed input `400`, missing path/query `404`, wrong method `405`, client timeout `408`, body over limit `413`, head over limit `431`. Before the response starts: upstream failure `502`, upstream timeout `504`. After its head, a broken response ends short of its declared length or without a final chunk | **Implemented** |
| Session socket | Parent must be owned by the user with mode `0700`; socket mode `0600`; an existing socket is not replaced | **Implemented** |
| Terminal output | Known controls are reconstructed from parsed parts. BEL passes outside strings. Queries, OSC, DCS, APC, PM, SOS and C1 are dropped. Parser storage is fixed; slow input or output uses backpressure, not a write or exit-drain timeout | **OMP typing, resize, exit and restoration passed; Claude Code typing and exit passed** |
| Terminal buffer limits | **First guess:** 64 KiB pending per direction for bounded paste and output bursts; 4 KiB read batches with 16 KiB rendering reserve for normalized control expansion; 100 ms polling to react promptly to signals | **Implemented** |
| Terminal restoration | PTY size follows `SIGWINCH`. Exit, signals and panic restore attributes and descriptor flags. The display reset restores the main screen and cursor and clears input and colour modes. If output stalls, signal or panic cleanup cannot wait for the reset. After `SIGKILL` of the filter, `bin/agent-box` restores attributes and flags and runs `box-guard reset`. Limit: after `SIGKILL` of the start script itself, a watcher stops the broker and the filter, and nothing else restores the terminal if that fails | **Implemented** |
| Terminal child | `UPSTREAM_TOKEN` is removed before the child starts. The child gets the PTY only as stdin, stdout and stderr | **Implemented** |
| Token on the Mac | `bin/agent-box` removes `UPSTREAM_TOKEN` from its exports before it starts any program, gives it to the broker's environment only and then drops its own copy; `box-guard tty` also removes it. Limit: the script itself got it from the user's shell, and programs running as the same user can read that | **Implemented** |
| Tools at the provider | v0.2: all refused, with `web_fetch`, `web_search`, `mcp_servers` and `type: "mcp"` as test cases. Web addresses for images and files too. **Open in v0.1:** a hostile agent can send the project's content out this way | **Not built** |
| Headers | v0.1 replaces authentication and removes hop-by-hop headers and `Set-Cookie` in both directions. Response bodies are not searched for tokens. v0.2: fixed header list; which `anthropic-beta` values Claude Code needs remains open | **v0.1 implemented; v0.2 not built** |
| Requests and bytes for each session | v0.2: TBD, after 10 real sessions. In v0.1 I will set a spending limit on the Claude API key to stop a loop | **Not built** |
| Size of the Git bundle | 100 MiB for the new commits, counted while it arrives; 400 MiB unpacked, checked on the Mac over the objects of the returned commits, so other objects of the bundle stay in the temporary copy, which the import deletes; 60 seconds of CPU time for each Git process of the import. Limit: the import writes the packed bundle to `/tmp` before it checks the unpacked size, and no disk quota applies | **Implemented** |
| Shells in the box | All behind `box-guard tty`, also the shell for commits and `agent-box open` | **Implemented** |
| Package download | v0.2: only `registry.npmjs.org`, `pypi.org` and `files.pythonhosted.org`. No `git+` source, no direct archive link. TBD: how to block private and link-local addresses | **Not built** |
| Login service | omp 19.8.14, `auth-broker` and `auth-gateway`, started on the Mac's loopback only | **Not set up** |
| Token for `box-guard` | A client entry in the file for `omp auth-gateway serve --clients`, with `models` set. Never `auth-gateway.token` or `auth-broker.token`. The entry must not contain `accounts`: a client with an `accounts` list can never use a stored API key | **Not set up** |
| Claude login | A paid API key. The file in `OMP_AUTH_BROKER_ACCOUNT_POOL_FILE` holds `"anthropic": {"accounts": [], "apiKeys": true}`, so the gateway cannot see a Claude subscription | **Not set up** |
| Memory in the box | `memory.backend: off`. No mount of, and no route to, the Mac's Mnemopi, Hindsight or local memory | **Implemented** |
| omp in the box | A custom provider on `http://127.0.0.1:4000` with `anthropic-messages` and `openai-responses`, not `transport: pi-native`. `providers.deltaTunnel: false` | **Implemented; Anthropic format tested with a fake gateway** |
| Claude Code through the gateway | `ENABLE_TOOL_SEARCH=false`, because of an [open bug](https://github.com/can1357/oh-my-pi/issues/23827), a fake key, and folder trust answered for `/workspace` only | **Tested with a fake gateway only** |
| Image | Debian base by digest; Claude Code 2.1.358 and omp 19.8.14 Linux arm64 releases checked by SHA-256. The image name carries a hash of its files, so changed files need a new build. Limit: `git`, `socat` and other Debian packages are not pinned | **Implemented** |
| Questions at the end of a session | Each answer from the box: 5 seconds, 4 KiB, never printed. No usable answer counts as uncommitted; submodule settings in the project cannot hide changes. Closed terminal, `Ctrl-C`, a signal to the start script, a failed export or a failed import keeps the box. A screen filter or `container exec` ended by a signal raises the question even with clean Git. A kernel lock per box makes `open` and `delete` refuse a box in use, and both refuse a lock file or a folder under `/tmp` that is not a private file owned by the user. A signal while the box is being made deletes only a box that this run created; an older box that took the name stays and is named. Before each status check the script stops the agent user's processes, so a job left by the session cannot commit after a check; a stop that fails keeps the box. A failed stop or delete is reported and the script exits non-zero. Destroy still imports the commits on the box's branch first. Limit: a hostile box can answer falsely and so lose its own work | **Implemented** |
| Git import | Temporary bare shared clone, no user or system Git settings, hooks off, `fsckObjects=true`, unpacked size, `AUDIT:` lines for symlinks and submodules, every changed file with quoted names (cut at 64 KiB), then only `refs/sandboxes/<name>`, with no commit graph. Limit: a person must still review the diff before using it; files such as hooks folders, `package.json` or `AGENTS.md` get no extra mark | **Implemented** |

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
| 2026-12-30 | agent | Initial draft for dotfiles, `tools/check.py`, and proposed CI. |
| 2026-12-30 | Thomas | Signed off `Proposed: accept` items as `Accepted`, renamed the check script to `tools/check.py`, enabled merge-only CI workflow with Markdown link check. |
| 2026-12-31 | agent | Added multi-harness TokenEconomizer (`omp`, Claude Code, Antigravity) to `mac-supply-chain` and the nono trial result to `agent-permissions`. |
| 2027-01-01 | agent | Added planned versions and limits for the proposed agent box, moved from decision 0001. |
| 2027-01-01 | agent | Marked the controls of the first usable agent box: inspection, token, image, questions and Git import. |
