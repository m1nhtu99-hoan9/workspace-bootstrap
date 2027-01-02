# 0001: Run coding agents in a box without a network

- Status: Proposed, 2026-12-31, revised 2027-01-01. I have decided to retire the Python prototype. The replacement is a design only, and none of it is built
- Scope: running omp and Claude Code on my Mac for work on code I do not fully trust. Copilot comes later.

## Decision

![Agent box boundary and four openings (system level, proposed, not built)](0001-diagrams/01-box-boundary.svg)

Not shown: the incoming Git bundle that seeds the box, the `omp auth-broker` login refresh loop, and the v0.2 package download container.

I will run each agent in a small Linux virtual machine (VM) from Apple's [`container`](https://github.com/apple/container) started with `--network none` (called the box). Only four filtered openings cross the VM boundary: the screen (`box-guard tty`), one Unix socket (`box-guard broker` to `omp auth-gateway`, replaceable by another gateway), a Git bundle reviewed as a separate ref, and bounded answers to the start script. Custom code is limited to the Rust program `box-guard` and three short shell scripts.

Three limits stay open in v0.1: a hostile agent can send project content out through the model provider, nothing limits a whole session on a subscription, and the `localhost` isolation test is unproven. A project with secret content must wait for v0.2, and until the `localhost` test passes the box gets no real login and no untrusted code.

I will build v0.1 first, use it for 10 real sessions, and then decide what v0.2 needs. Four documents split the work so each has one job:

- This decision record owns the architecture, attacker model, design, and v0.1/v0.2 scope boundary.
- The [v0.1 build plan](0001-v0.1-plan.md) sequences delivery into four pull requests and lists the proof command and rollback step for each slice.
- [`THREAT_MODEL.md`](../../THREAT_MODEL.md#planned-controls-for-the-agent-box) holds the exact pinned versions, byte caps, and control checklist for the Rust `box-guard` program approved on 2027-01-01.
- The [prototype archive](0001-prototype/README.md) keeps the retired 849-line Python prototype and its historical test results as evidence; its remaining faults will not be fixed.

## Context

An agent on my Mac runs with my permissions, so hidden instructions in a repository could make it read my secrets, send them away, or leave a Git hook that runs later. Isolation must also fit how I work: I use several agents, mostly with subscriptions, and want to watch them in a normal terminal tab. A tool limited to Claude Code or a paid API key would not fit.

I pin outside code by version or commit and avoid closed programs that need an account. Since I maintain this alone, I must understand every line at the security boundary.

## Attacker model

![Escalation ladder: Box root to Mac user is in scope (threat-scope level, proposed, not built)](0001-diagrams/02-threat-scope.svg)

Not shown: attacker goals and v0.1 gaps (table below), exact crate versions, and v0.2 package rules.

The attacker controls everything inside the box as root (for example, an agent following hidden instructions or a package the agent started). When v0.2 adds package downloads, a hostile project can also supply the package list and lockfile read outside the box.

I trust macOS and Apple's `container` to keep the VM closed, and I trust the pinned version of [omp](https://github.com/can1357/oh-my-pi) on the Mac that holds my logins for trusted work. [Apple's `container` 1.8.0 documentation](https://github.com/apple/container/blob/1.8.0/docs/technical-overview.md#how-does-container-run-my-container) confirms a separate lightweight VM for each container, and does not verify the proposed box controls.

### What escalation means here

1. **Box user to box root (out of scope):** already assumed in the attacker model; package installs can need root.
2. **Box root to macOS user (in scope):** the escalation step the box is designed to stop, across the VM boundary and the four openings above (no shared folder).
3. **macOS user to macOS administrator or root (out of scope):** the box does not protect the Mac once an attacker can run code as my macOS user.

| Attacker goal (all in scope) | Planned control (unbuilt) | Known v0.1 gap | Gate status |
|---|---|---|---|
| Steal secrets, logins or project content | Fake key in the box; real logins in the Mac gateway; Mac memory inaccessible | Project content can leave through the model provider because request bodies are not checked | Project secrets must wait for v0.2 |
| Reach the internet, LAN or Mac `localhost` | Apple container VM with `--network none` | The Mac `localhost` isolation probe is unproven | Blocks v0.1 |
| Abuse the socket, API paths or quota | `box-guard` broker restricts paths and request and answer sizes | No whole-session limit on a subscription | Session limits deferred to v0.2 |
| Run code as the Mac user through the VM or openings | VM boundary, four filtered openings and no shared folder | Replacement guards are not built | Build and verification required for v0.1 |

## Prototype evidence

**v0.1 gate status:** Blocked: the Mac localhost isolation test is still open.

The prototype compared six planted Git hooks and project settings:

| Return path | Mechanism | Planted items executed on Mac | Decision |
|---|---|---|---|
| Shared folder | Mounted directly into the VM | 6 of 6 ran | Rejected |
| Git bundle | Exported with hooks off and imported to `refs/sandboxes/<name>` | 0 of 6 came back | Chosen |

| Bucket | Items | Gate impact |
|---|---|---|
| Proven in retired prototype | No internet, router or Mac LAN access with `--network none`; none of six planted hooks or settings returned in the bundle; Claude Code worked through one socket; a quarantine import draft refused a `.git` directory and flagged symlinks and submodules | Evidence only; replacement controls still need verification |
| Still open | Prove the Mac `localhost` isolation test; build and verify `box-guard`, the scripts and omp auth-gateway with login refresh | Blocks v0.1 |
| Deferred to v0.2 | Request-body checks for provider tools and remote URLs; whole-session request and byte limits; package downloads; Copilot CLI and Rust caches | Re-evaluate after 10 runs |

All prototype tests used a fake key and an imitation of the Anthropic API:

| Question | Result |
|---|---|
| Can the box reach the internet, the router or the Mac's network services? | No. An ordinary container could |
| Can the box reach the Mac's `localhost`? | Not proven. An ordinary Apple container with a network could not reach it either |
| Does Claude Code work through one socket? | Yes, with its normal screen |
| Does the tool keep work that the agent left behind? | Not reliably. A review of the final version reproduced five ways to lose it |
| Is the rescue of a kept box safe? | No. `git status` in the exported folder ran a planted command on the Mac |
| Is the answer from the box limited in size? | No. Eight seconds of output used 10.8 GB on the Mac |

The last three failures grew out of one promise: never lose anything the agent leaves behind. Keeping that promise caused much of the growth from about 350 planned lines to 849, tests not counted.

## Options

Apple `container` is open-source, works with any agent and gives me a VM with no network interface to filter. The price is glue code I must write and maintain; the network-free box was tested, but the glue is not built.

nono 0.84.0 starts in 0.3 seconds without a VM. In my test, however, a program inside could read a denied file through a previously created hard link and control Finder outside nono. I also read its proxy source: an empty site list allows every site. Colima is already installed, but mounts the home folder by default; even without mounts it reached the Mac's `localhost` and every site in my test.

[Docker Sandboxes](https://docs.docker.com/sandboxes/) gives each agent a VM, blocks the network by default, keeps API keys outside and supports several agents. It needs a Docker account and has a proprietary licence. There is no ready-made omp setup, so an outside review judged that omp logins would probably sit inside the VM. [Claude Code in the cloud](https://code.claude.com/docs/en/claude-code-on-the-web) leaves nothing to run or maintain on the Mac, but supports only Claude Code and runs the code in an Anthropic VM.

[Matchlock](https://github.com/jingkaihe/matchlock) gives each agent a VM, with a list of allowed sites and no shared folders. Its README calls it experimental; it inserts fixed secrets, and I found no subscription-login refresh. [Buildkite Cleanroom](https://github.com/buildkite/cleanroom) blocks the network by default, but is made more for repeatable builds than for live agent sessions, and needs a second tool, SporeVM.

The Python prototype passed 52 of 53 test cases, but loses work, has an unsafe rescue path and works only with a paid API key.

| Evidence | Options |
|---|---|
| Tested | Apple `container` without a network; nono; Colima; Python prototype |
| Source read | nono proxy |
| Documentation and licence read; **never run** | Docker Sandboxes |
| Documentation read; **never run** | Claude Code in the cloud |
| README read; **never run** | Matchlock and Buildkite Cleanroom, both under the MIT licence |

I reject the four tools I never ran on what I read, which is weaker evidence than a test. So if this design fails, Docker Sandboxes is the first to try. Matchlock is an option only on a personal machine because it is experimental.

## Scope of the first version

**Version 0.1.** The box is not ready for real work until every row holds. The [v0.1 build plan](0001-v0.1-plan.md#slice-1-walking-skeleton) splits these rows across Slices 1 to 3 (walking skeleton, trust boundary, and first usable version):

| Part | Included | Done when |
|---|---|---|
| Box | Apple `container` with `--network none`, one Unix socket, image pinned by digest | The prototype's network isolation tests pass, and the `localhost` test below is proven |
| `box-guard` | One Rust program with `tty` and `broker`. No `unsafe` code in the broker | omp and Claude Code are usable through the filter. The broker refuses other paths, WebSockets, and requests or answers over a fixed size |
| Logins | omp auth broker and auth gateway on the Mac, with a limited token for `box-guard`. Claude uses a paid API key | One login refresh works, no real login is found in the box, and the gateway refuses a model that is not on the token's list |
| Memory | omp in the box runs with `memory.backend: off`, and no memory folder or service of the Mac is reachable | A session in the box adds nothing to the memory on the Mac |
| Work coming back | The Git import script, with the corrections listed below | The script imports small commits, refuses oversized ones, and no failure deletes committed work |
| Leaving a session | A question before a box with uncommitted changes, or with commits on other branches, is deleted. The shell for commits runs behind `box-guard tty` | Closing the terminal, or killing the start script, deletes neither. A clipboard write planted in `/etc/profile` does not reach my terminal |
| Separate sessions | One socket, one broker and one Git ref for each session | Each session gets its own folder, which only I can open |
| Build | An exact Rust version, a committed `Cargo.lock`, and `cargo build --locked` | A build with a changed `Cargo.lock` fails |

**The `localhost` test blocks the first version.** Neither the prototype box nor an ordinary networked Apple container reached the Mac's `localhost`, so the probe itself was not proven. A listener on the Mac must log the probe from a Colima VM, which reached `localhost` in the earlier test; the same probe, run as root in the box, must leave no entry. [Slice 1 of the v0.1 plan](0001-v0.1-plan.md#slice-1-walking-skeleton) owns that proof script (`tools/box-guard/tests/localhost.sh`).

**Version 0.2 or later, decided after 10 real sessions with v0.1:**

| Item | Why it waits |
|---|---|
| Package downloads, with a check of the lockfile | No other part needs it, and I do not know yet how to keep the download away from private networks |
| Reading the JSON of each request, to refuse tools that run at the provider | It needs a fourth library and rules for three formats. Until then, provider-mediated exfiltration stays open |
| A fixed list of `anthropic-beta` values | I must first see which values Claude Code needs |
| Limits for the requests and bytes of a whole session | I must first measure normal sessions |
| Automatic tests with several boxes at once | Each session is already separate by design. The tests wait |
| A test of agentgateway | The gateway contract keeps the option open |
| A wrapper that gives the auth broker 130 seconds to stop | Until then I stop it by hand, and not during a refresh |
| `--allow-pkg-get`, a proxy that downloads packages during a session | The proxy opens a way out of the box. First I want to know how often I miss it |
| The standalone Copilot CLI | With its own model provider, the CLI should fit the upstream gateway contract: `COPILOT_OFFLINE=true`, and `COPILOT_PROVIDER_BASE_URL` set to the address in the box. Not tested. Only the login of a GitHub Copilot seat needs a separate way out, through `HTTPS_PROXY` |
| Rust projects in the box | Cargo writes to its own folder, so it needs a separate copy of the packages |

**Not planned:**

- Copying uncommitted files to the Mac, and searching the box for stashes, ignored files or commits that no branch holds.
- My own scanner for Rust libraries in `tools/check.py`. I read the diff of `Cargo.lock` instead, and rely on `--locked` and `#![forbid(unsafe_code)]`.
- A check that the built program matches its source.
- A limit on file size with `ulimit -f` in the import script. In my test it did not stop a bundle that unpacks to 100 MB, and the check of the total unpacked size did.
- A parser for omp's own format, `/v1/pi/stream`.

## Design

The [boundary diagram](#decision) at the top shows the static boundary and the four openings. The sequence below shows when each opening fires during one session:

![One agent session, start to finished work (sequence level, proposed, not built)](0001-diagrams/05-session-sequence.svg)

Not shown: the `omp auth-broker` login refresh loop, the failed-export keep path (shown in the lifecycle diagram below), and v0.2 package downloads.

The box starts with no network interface and one Unix socket mount. The retired prototype launched Apple `container` like this (`docs/decisions/0001-prototype/agent-box.py.txt:487-489`), and the proposed v0.1 start script keeps the same isolation flags (exact image digest and memory limit live in `THREAT_MODEL.md`):

```sh
# Prototype launch flags (docs/decisions/0001-prototype/agent-box.py.txt:487-489).
# PROPOSED (not built): v0.1 mounts /tmp/abx.<id>/b.sock and pins the image by digest.
container run -d --name "$BOX_NAME" \
  --network none --no-dns --cap-drop ALL \
  --volume "$SOCK_PATH:/run/door.sock" \
  "$PINNED_IMAGE"
```

Estimated sizes for v0.1:

| Part | Job | Size, estimated |
|---|---|---|
| `box-guard broker` | Accepts three API paths, limits the size of each request and answer, replaces the fake key with the real token | together with `tty` about 300 to 350 lines of Rust. No `unsafe` in the broker |
| `box-guard tty` | Passes on only known screen codes, so the box cannot write my clipboard | see above |
| Shell scripts | Start the box, import the work, run `socat` | about 105 lines |
| Image and model settings | Fixed versions of the agents and tools | about 35 lines |

Two programs here are called a broker. The omp auth broker stores and refreshes my logins. The `box-guard` broker only checks what comes out of the box.

The three libraries used by `box-guard` are `vte`, `libc` and `httparse`. The gateway makes the connection to the provider, so `box-guard` has no encryption code. In v0.1 the broker reads the path and the headers of a request, and passes the body on without reading it.

### Upstream gateway contract

The `box-guard` broker does not depend on omp. Its gateway must offer:

- HTTP/1.1 on the Mac's loopback, with a token.
- The Anthropic format at `/v1/messages`, and the OpenAI format at `/v1/responses` and `/v1/chat/completions`.

The OpenTelemetry Collector, a program that receives monitoring data, uses a similar arrangement: programs send data in one standard format and configuration chooses the backend.

The broker does not accept omp's own format, `/v1/pi/stream`. That format would need a second parser at the security boundary, and by its documentation omp can use the standard formats instead. Not tested yet.

Agents send their key in different headers. Claude Code can use `x-api-key`, and others use `Authorization: Bearer`. The broker accepts the fake key in both, removes it, and adds the real token in the header that the gateway expects.

The retired prototype allowed **2** Anthropic paths (`docs/decisions/0001-prototype/agent-box.py.txt:230`). The proposed v0.1 `box-guard broker` expands the allowlist to **3** standard paths so both Anthropic and OpenAI clients work through the same gateway contract (exact size caps live in `THREAT_MODEL.md`):

```text
# Retired prototype allowlist (docs/decisions/0001-prototype/agent-box.py.txt:230): 2 paths
ALLOW_PATHS_PROTOTYPE = ["/v1/messages", "/v1/messages/count_tokens"]

# PROPOSED (not built): v0.1 box-guard broker contract: 3 paths
ALLOW_PATHS_V01 = [
  "/v1/messages",          # Anthropic format
  "/v1/responses",         # OpenAI Responses format
  "/v1/chat/completions",  # OpenAI Chat Completions format
]
DENY = ["Upgrade header (WebSocket)", "/v1/pi/stream", "/v1/tunnel", "any other path"]
AUTH = "accept fake key in x-api-key or Authorization: Bearer; replace with limited gateway token"
```

| Gateway | When | State |
|---|---|---|
| omp auth-gateway | First choice, on a machine where omp is allowed | Documentation read, not set up |
| [agentgateway](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/), a Rust program from the Linux Foundation | omp is blocked, and API keys are allowed | Documentation read. **Never run** |
| A company's own model gateway | A client's laptop with strict rules | Must offer the paths above |

If a company does not allow omp, I change the gateway's address, its token and the model names. Apple's `container`, `box-guard` and `lib/git-quarantine-pull.sh` stay the same. No second gateway has been tested yet.

The broker's list of allowed paths matters for every gateway. By its documentation, agentgateway passes an unknown path on to the provider instead of refusing it.

**Claude uses a paid API key.** [Anthropic's terms](https://code.claude.com/docs/en/legal-and-compliance) reserve subscription logins for its own apps, and say that developers may not "collect, store, or intermediate" them. So I do not put my Claude subscription behind any gateway.

### Requests that make the provider go online (v0.2)

The box has no network, but the model provider does. An attacker can ask the provider to open an address carrying stolen text, and the v0.1 broker does not inspect the request body to stop it. My files, logins and network stay out of reach. In v0.2 the broker passes on only what it knows:

- Only tools that the agent runs itself pass. The broker refuses `web_fetch`, `web_search`, remote Model Context Protocol (MCP) servers (`mcp_servers` and `type: "mcp"`), and every other tool that runs at the provider.
- Images and files pass only with their content. The broker refuses a web address in their place.
- Headers pass only if they are on a fixed list. The broker drops the rest, and also each unknown value in `anthropic-beta`, because such values can switch on new features at the provider.

### The screen

Every interactive shell in the box runs behind `box-guard tty`, including the shell for commits at the end of a session. Without that filter, an attacker could change `/etc/profile` or the box's `git` program and send codes to my terminal when I open the shell.

Using the `vte` state machine, `box-guard tty` passes only codes on its list. It drops terminal queries, clipboard writes (`OSC 52`), links (`OSC 8`), device control strings (DCS), application program commands (APC) and the 8-bit control set (C1). DCS and APC can carry a command for the terminal; Kitty keyboard codes stay because the agents use them for shortcuts. I have read this draft but not run it.

### Limits and separate sessions

Each session has its own socket, `/tmp/abx.<id>/b.sock`, in a folder that only I can open (`0700`). Each also has its own broker and ref, `refs/sandboxes/<name>`, so several boxes can run at the same time. The broker limits each request and answer; I will set a spending limit on Claude's API key to stop a loop.

### Leaving a session and importing work

![Box lifecycle, kept or deleted (state level, proposed, not built)](0001-diagrams/04-box-lifecycle.svg)

Not shown: the quarantine import checks inside the temporary bare repository, and stashes or ignored files (dropped without a prompt).

When the agent ends or hits a rate limit, the start script checks `git status` and commits on other branches (`git rev-list --count --branches --not HEAD`). For both checks, the start script reads a few kilobytes at most, stops waiting after a few seconds, and never prints raw output; an unusable answer counts as uncommitted changes and shows:

```text
Uncommitted changes detected. Drop into a shell in the box to commit, or destroy the box?
```

Export and quarantine import build on the retired prototype (`docs/decisions/0001-prototype/agent-box.py.txt:375-414`) with the v0.1 streaming byte cap, temporary bare repo, and unpacked size check added (exact byte limits live in `THREAT_MODEL.md`):

```sh
# Export from box (adapted from docs/decisions/0001-prototype/agent-box.py.txt:375-377).
# PROPOSED (not built): start script counts streamed bytes and stops at a fixed cap.
container exec --user agent "$BOX_NAME" \
  git -C "$WORK" bundle create - HEAD "^$START_SHA" > "$OUT_BUNDLE"

# Quarantine import (adapted from agent-box.py.txt:35,412-414; PROPOSED v0.1 script: lib/git-quarantine-pull.sh).
git clone --bare --shared "$HOST_REPO" "$QUARANTINE_REPO"
git -C "$QUARANTINE_REPO" \
  -c core.hooksPath=/dev/null -c core.fsmonitor=false \
  -c transfer.fsckObjects=true -c protocol.allow=never \
  fetch --no-auto-maintenance --no-recurse-submodules "$OUT_BUNDLE" HEAD
# PROPOSED (not built): sum unpacked size with `git rev-list --no-object-names`,
# emit `AUDIT:` lines for symlinks and submodules, then update `refs/sandboxes/<name>`.
```

The import script must also list every changed file for review before I use the new ref. I ran the draft on 2027-01-01: it ran no planted hook, refused a commit containing a `.git` folder, and reported the symlink and submodule. Without those settings, Git ran the hook and accepted the commit.

The draft reviews on 2026-12-31 and 2027-01-01 exposed why the rest of this lifecycle must change. The export named a commit without a branch, so Git refused the bundle in a test. The cleanup could delete the box after an export or import failure, and the warning about uncommitted changes was followed by deletion anyway; both were read in the draft.

The size check summed object IDs: in tests it let 600 MB of zeros through and rejected five tiny files in 22 of 90 tries. Adding `--no-object-names` to `git rev-list` imported the tiny files in 60 of 60 tries and refused the zeros. Under `ulimit -f` a bundle could still unpack 100 MB of zeros, while the check of the total unpacked size refused it, so I keep that check instead.

A five-line `git status` limit did not limit bytes: in a separate test on the Mac without a box, an endless line passed 878 MB in two seconds. Tests also showed that hooks folders, `package.json`, `mise.toml`, `Makefile`, CI files and `AGENTS.md` arrived without a remark in the review list.

### Packages (v0.2)

In v0.1 the box has only the packages in its image, so a project that needs others does not install there. The design for v0.2:

Packages come from `~/.cache/agent-box`, a Mac folder that the box can only read. It holds public package files alone, never npm, Cargo or other login files; my normal package folders stay out because they can contain logins.

Filling the folder must never run project code on my Mac. A second, disposable container downloads the packages with a network but no login, socket or source code: it receives only the package list and lockfile. Install scripts and source builds stay off there too (`--ignore-scripts` for npm and Bun, `--only-binary=:all:` for pip).

The project supplies the package list and lockfile, so either can be hostile. They could direct the container to an attacker's server or a system inside a company network, or put a bad package in the folder shared by all boxes. Before the container starts, a script on the Mac does two things:

1. The script refuses every download address outside the official public registries, every `git+` source and every direct link to an archive.
2. The script gives the container the official registry as a fixed setting, because some lockfiles, such as Bun's, name no address for normal packages.

The container must also not reach private or link-local addresses. How to block them is still open: in the prototype's tests, an ordinary Apple container reached the router and the Mac's network services.

On the Mac, `--ignore-scripts` and `--only-binary=:all:` alone are not enough. GitHub [warns](https://github.blog/changelog/2026-02-18-npm-bulk-trusted-publishing-config-and-script-security-now-generally-available) that a package installed from Git can still run code with `--ignore-scripts`.

## Controls for Rust and the login gateway

An outside review considered what Rust and two long-running login services add to my threat model. These v0.1 controls are not built; exact versions, library names and limits are in [`THREAT_MODEL.md`](../../THREAT_MODEL.md#planned-controls-for-the-agent-box).

A library can run code on my Mac through `build.rs`, so I pin the compiler in `rust-toolchain.toml` with the `minimal` profile, commit `Cargo.lock`, build with `--locked` and read each lockfile diff. `broker.rs` forbids unsafe code with `#![forbid(unsafe_code)]`; operating-system calls stay in `tty.rs`. I never commit a compiled program, and must rebuild after each change without a reminder. The start script resets the terminal when it ends, including after a crash.

To keep unauthenticated programs and web pages out, the login services listen only on the Mac's loopback and never start with `--no-auth` or `--trust-proxy-headers`. I give `box-guard` its own model-limited token from `omp auth-gateway serve --clients`, never the gateway's main token or the auth broker token that can read live access tokens. I never add a Claude subscription to the auth broker; a pool file hides Claude subscriptions from the gateway and leaves only the API key.

So that a hostile project cannot plant false facts in my agents' long-term memory, the box runs with `memory.backend: off`, without a mount of the Mac's memory databases or a route to a memory service. The broker accepts only the three standard paths and refuses WebSocket upgrades. Stopping the auth broker during a refresh can make a login unusable, so I allow it at least 130 seconds to stop; its documentation says it waits up to 125 seconds for a refresh. In v0.1 I do that by hand.

The omp auth broker and gateway commands exist, but neither is set up here; both need setup and a login-refresh test. Claude Code's tool search fails through the gateway, so test with tool search off for the [open bug](https://github.com/can1357/oh-my-pi/issues/23827). I pin the base image by SHA-256 digest and each agent by version, rebuilding only when I decide to.

## Consequences

Stashes, ignored files, commits that no branch holds and anything outside the project are deleted without a question. Still, I accept that loss, because searching for leftover work caused the worst faults. Boxes can accumulate while I decide what to keep.

I accept that the provider sees everything the agent reads and that a harmful commit can run if I check it out and start it. The gateway accepts any program with one of its tokens; programs already running as me on the Mac can read those tokens and are outside the attacker model. Claude in the box costs extra because the API key, not my subscription, pays for its requests.

The agent cannot install new packages in v0.1; in v0.2, new packages need a step on the Mac first. An agent also starts without the memory my agents learned on the Mac, so I must add new lessons myself.

I drop Touch ID: it guarded a stored key from other Mac programs, which are outside the attacker model, and the key never entered the box.

Rust is new here, and pinning has a limit. Even pinned libraries can run their own code on my Mac at build time, so each update needs a look at the changes.

## How to undo it

- **Today:** `git revert` the merge commit. Nothing is installed.
- **After it is built:** remove the scripts, `box-guard` and the image, stop the gateway services, and delete their tokens. The box does not change macOS settings. Each import leaves a harmless ref and its objects in the repository. To remove a ref, first save any wanted work on a branch, then list the refs with `git for-each-ref refs/sandboxes/` and delete the chosen ref with `git update-ref -d refs/sandboxes/<name>`. Git later drops objects that nothing else uses.
- **The expensive part** is the habit. Once I rely on the box for untrusted code, I need a replacement before I remove it.

During the v0.1 build, each slice in the [v0.1 build plan](0001-v0.1-plan.md#slice-0-decision-and-plan) lists its own undo step so any slice can revert cleanly before the next starts.

The [prototype archive](0001-prototype/README.md) keeps the retired source and the historical test results for comparison with the replacement.

## Open questions

| Question | Who answers |
|---|---|
| Does the screen of each agent work through the filter? | A test, before the rest is built |

## Revisit when

- A maintained open-source tool runs several agents in a VM and refreshes their logins on the Mac.
- Custom code passes 1,200 lines, counted over all files without tests. Then stop and compare tools again. The estimate for v0.1 is about 440 to 490 lines.
- I lose a commit that a branch still held, even once, or lose uncommitted work more than twice.
- Apple's `container` changes how `--network none` or socket mounts work.
