# 0001: Run coding agents in a box without a network

- Status: Proposed, 2026-12-31, revised 2027-01-01. I have decided to retire the Python prototype. The replacement is a design only, and none of it is built
- Scope: running omp and Claude Code on my Mac for work on code I do not fully trust. Copilot comes later.

## Decision

Run each agent in a small Linux virtual machine (VM) from Apple's [`container`](https://github.com/apple/container), started with `--network none`. I call this VM the box. One Unix socket leads out of it, to a small program on the Mac.

- **Logins** stay on the Mac, behind a gateway that sends the model requests. The first gateway is the one in [omp](https://github.com/can1357/oh-my-pi), and another one can replace it. The box gets a fake key.
- **Work** goes in and comes out as Git bundles. I review it as a separate ref before I use it.
- **Only the commits on the current branch come back.** If files are not committed when I leave, or another branch has commits of its own, the start script asks me before it deletes the box.
- **Custom code** is limited to a Rust program called `box-guard` and three short shell scripts.

The 849-line Python prototype is retired. I will not fix its remaining faults.

No `box-guard` code gets written before I have reviewed what Rust adds to [`THREAT_MODEL.md`](../../THREAT_MODEL.md).

## Attacker model

- **The attacker** controls everything inside the box, as root. The attacker can be an agent that followed hidden instructions, or a package that the agent started.
- **The attacker wants** my secrets, my logins, a way to the network, or code that runs on my Mac later.
- **The attacker can send bytes** through four openings: the screen, the Unix socket, the Git bundle, and its answers to the start script. A hostile project can also bring its own package list and lockfile, which are read outside the box.
- I trust macOS and Apple's `container`, which keep the VM closed. I also trust omp on the Mac, at a version I choose. I already use it there for trusted work, and it holds the logins.
- The attacker model leaves out a program that already runs on my Mac as me. The program can read my files and use my logins without any box.

## Context

An agent on my Mac runs with my permissions. Hidden instructions in a repository could make it read my secrets, send them away, or leave a Git hook that runs later.

These forces shaped the choice:

- I use several agents, mostly with subscriptions. A tool that works only for Claude Code, or only with a paid API key, does not fit.
- I want to watch the agent in a normal terminal tab.
- I pin outside code by version or commit, and I avoid closed programs that need an account.
- I maintain this alone. I must understand every line at the security boundary.

The prototype showed which parts work. All tests used a fake key and an imitation of the Anthropic API:

| Question | Result |
|---|---|
| Can the box reach the internet, the router or the Mac's network services? | No. An ordinary container could |
| Can the box reach the Mac's `localhost`? | Not proven. An ordinary Apple container with a network could not reach it either |
| Does a planted Git hook or setting come back in a bundle? | No. All six planted items ran with a shared folder |
| Does Claude Code work through one socket? | Yes, with its normal screen |
| Does the tool keep work that the agent left behind? | Not reliably. A review of the final version reproduced five ways to lose it |
| Is the rescue of a kept box safe? | No. `git status` in the exported folder ran a planted command on the Mac |
| Is the answer from the box limited in size? | No. Eight seconds of output used 10.8 GB on the Mac |

The last three come from one promise: never lose anything the agent leaves behind. The promise caused much of the growth from about 350 planned lines to 849, tests not counted.

## Options

| Option | For | Against | Evidence |
|---|---|---|---|
| **Apple `container` with a little glue code** | Open-source. No network interface to filter. Works with any agent | I write and maintain the glue code | Box without a network tested, glue code not built |
| nono 0.84.0 alone | Starts in 0.3 seconds, no VM | A program inside could read a denied file through a hard link made earlier, and could control Finder, which runs outside nono. An empty site list in its proxy allows every site | Tested, and proxy read in the source |
| Colima | Already installed | Mounts the home folder by default. Without mounts, it still reached the Mac's `localhost` and every site | Tested |
| [Docker Sandboxes](https://docs.docker.com/sandboxes/) | One VM for each agent. Blocks the network by default, keeps API keys outside, supports several agents | Needs a Docker account. Proprietary licence. No ready-made setup for omp, so its logins would probably sit inside the VM | Documentation and licence read. The point about omp comes from an outside review. **Never run** |
| [Claude Code in the cloud](https://code.claude.com/docs/en/claude-code-on-the-web) | Nothing runs on the Mac, and I maintain nothing | Claude Code only. The code runs in a VM at Anthropic | Documentation read. **Never run** |
| [Matchlock](https://github.com/jingkaihe/matchlock) | MIT licence. One VM for each agent, a list of allowed sites, no shared folders | Its README calls it experimental. It inserts fixed secrets, and I found no refresh of subscription logins | README read. **Never run** |
| [Buildkite Cleanroom](https://github.com/buildkite/cleanroom) | MIT licence. Blocks the network by default | Made for repeatable builds more than for a live agent session, and needs a second tool, SporeVM | README read. **Never run** |
| The Python prototype | Built. 52 of 53 test cases passed | Loses work, has an unsafe rescue path, works with a paid API key only | Tested and reviewed |

I reject the four tools marked "never run" because, from what I read, they do not match my conditions. A rejection from reading is weaker than a test. If the design below fails, Docker Sandboxes is the first to try. Matchlock is an option only on a personal machine, because it is experimental.

## Scope of the first version

**Built first (MVP).** The box is not ready for real work until every row holds:

| Part | Included | Done when |
|---|---|---|
| Box | Apple `container` with `--network none`, one Unix socket, image pinned by digest | The prototype's network isolation tests pass, and the `localhost` test below is proven |
| `box-guard` | One Rust program with `tty` and `broker`. No `unsafe` code in the broker | omp and Claude Code are usable through the filter. The broker refuses hostile requests within its size limits, refuses every tool that runs at the provider, and stops a session at its request limit and at its byte limit |
| Logins | omp auth broker and auth gateway on the Mac, with a limited token for `box-guard`. Claude uses a paid API key | One login refresh works, no real login is found in the box, and the gateway refuses a model that is not on the token's list |
| Memory | omp in the box runs with `memory.backend: off`, and no memory folder or service of the Mac is reachable | A session in the box adds nothing to the memory on the Mac |
| Work coming back | The Git import script, with the corrections listed below | The script imports small commits, refuses oversized ones, and no failure deletes committed work |
| Leaving a session | A question before a box with uncommitted changes, or with commits on other branches, is deleted. The shell for commits runs behind `box-guard tty` | Closing the terminal, or killing the start script, deletes neither. A clipboard write planted in `/etc/profile` does not reach my terminal |
| Several boxes | One socket, one broker and one Git ref for each session | Two sessions run side by side, and neither can use the other's socket |
| Packages | A read-only folder with public npm, Bun and Python packages | A project installs from the folder, the box cannot write to it, and filling it ran no project code on the Mac. A lockfile with another download address is refused |
| Checks | `tools/check.py` for the lockfile and `unsafe` blocks, and a separate check with the Rust tools for `build.rs` and procedural macros | A forbidden library makes a check fail |

**The `localhost` test blocks the first version.** In the prototype, neither the box nor an ordinary Apple container with a network reached the Mac's `localhost`, so nothing showed that the probe works. The new test needs both halves:

1. A listener on the Mac's `localhost` logs every connection. The probe reaches it from a Colima VM, which reached the Mac's `localhost` in the earlier test.
2. The same probe, run as root in the box, leaves no entry in that log.

Until both hold, the box gets no real login and no untrusted code.

**Later, only when I miss it:**

| Item | Why it waits |
|---|---|
| `--allow-pkg-get`, a proxy that downloads packages during a session | The proxy opens a way out of the box. First I want to know how often the package folder is not enough |
| The standalone Copilot CLI | With its own model provider, the CLI should fit the upstream gateway contract: `COPILOT_OFFLINE=true`, and `COPILOT_PROVIDER_BASE_URL` set to the address in the box. Not tested. Only the login of a GitHub Copilot seat needs a separate way out, through `HTTPS_PROXY` |
| Rust projects in the box | Cargo writes to its own folder, so it needs a separate copy of the packages |
| Touch ID | Touch ID protected a stored key from other programs on the Mac, and those are out of scope |

**Not planned:** copying uncommitted files to the Mac, and searching the box for stashes, ignored files or commits that no branch holds.

## Design

```mermaid
---
title: One agent session, from start to finished work (component level, proposed)
---
flowchart LR
  term["My terminal tab"] <-->|"keys in, filtered screen out"| tty["box-guard tty"]
  tty <-->|"container exec"| agent["Agent in the box"]
  agent -->|"model request to its own loopback"| socat["socat in the box"]
  socat -->|"the only Unix socket"| broker["box-guard broker"]
  broker -->|"checked request with a limited token"| gateway["Gateway, first omp auth-gateway"]
  gateway -->|"request with my login"| provider["Model provider"]
  agent -->|"Git bundle, at the end"| import["Import script"]
  import -->|"new ref to review"| repo["My repository"]
```

Not shown: the bundle that brings the project in, the omp auth broker that refreshes logins, and the package folder.

| Part | Job | Size, estimated |
|---|---|---|
| `box-guard broker` | Accepts three API paths and a fixed list of headers, limits sizes, refuses tools that run at the provider, writes a new request | about 200 lines of Rust, no `unsafe` |
| `box-guard tty` | Passes on only known screen codes, so the box cannot write my clipboard | about 220 lines of Rust |
| Shell scripts | Start the box, import the work, run `socat` | about 105 lines |
| Image and model settings | Fixed versions of the agents and tools | about 35 lines |

Two programs here are called a broker. The omp auth broker stores and refreshes my logins. The `box-guard` broker only checks what comes out of the box.

The four libraries used by `box-guard` are `vte`, `libc`, `httparse` and `serde_json`. The gateway makes the connection to the provider, so `box-guard` has no encryption code.

### Upstream gateway contract

The `box-guard` broker does not depend on omp. The OpenTelemetry Collector, a program that receives monitoring data, works in a similar way: programs send it data in one standard format, and its configuration decides which backend receives it. The broker needs a gateway that offers:

- HTTP/1.1 on the Mac's loopback, with a token.
- The Anthropic format at `/v1/messages`, and the OpenAI format at `/v1/responses` and `/v1/chat/completions`.

The broker does not accept omp's own format, `/v1/pi/stream`. That format would need a second parser at the security boundary, and by its documentation omp can use the standard formats instead. Not tested yet.

Agents send their key in different headers. Claude Code can use `x-api-key`, and others use `Authorization: Bearer`. The broker accepts the fake key in both, removes it, and adds the real token in the header that the gateway expects.

| Gateway | When | State |
|---|---|---|
| omp auth-gateway | First choice, on a machine where omp is allowed | Documentation read, not set up |
| [agentgateway](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/), a Rust program from the Linux Foundation | omp is blocked, and API keys are allowed | Documentation read. **Never run** |
| A company's own model gateway | A client's laptop with strict rules | Must offer the paths above |

If a company does not allow omp, I change the gateway's address, its token and the model names. Apple's `container`, `box-guard` and `lib/git-quarantine-pull.sh` stay the same. No second gateway has been tested yet.

The broker's list of allowed paths matters for every gateway. By its documentation, agentgateway passes an unknown path on to the provider instead of refusing it.

**Claude uses a paid API key.** [Anthropic's terms](https://code.claude.com/docs/en/legal-and-compliance) reserve subscription logins for its own apps, and say that developers may not "collect, store, or intermediate" them. So I do not put my Claude subscription behind any gateway.

### Requests that make the provider go online

The box has no network, but the model provider has one. A request can ask the provider to open an address that the attacker chose, and the address can carry stolen text. So the broker passes on only what it knows:

- Only tools that the agent runs itself pass. The broker refuses `web_fetch`, `web_search`, remote Model Context Protocol (MCP) servers (`mcp_servers` and `type: "mcp"`), and every other tool that runs at the provider.
- Images and files pass only with their content. The broker refuses a web address in their place.
- Headers pass only if they are on a fixed list. The broker drops the rest, and also each unknown value in `anthropic-beta`, because such values can switch on new features at the provider.

### The screen

Every interactive shell in the box runs behind `box-guard tty`, not only the agent. This includes the shell for commits at the end of a session. Otherwise an attacker could change `/etc/profile` or the `git` program in the box, and send codes to my terminal when I open that shell.

`box-guard tty` reads the agent's output with the state machine of the `vte` library and passes on only the codes on its list. The filter drops terminal queries, clipboard writes (`OSC 52`), links (`OSC 8`), device control strings (DCS), application program commands (APC), and the 8-bit control set (C1). DCS and APC codes can carry a command for the terminal. The Kitty keyboard codes stay, because the agents use them for shortcuts. I have read this draft but not run it.

### Limits for each session

The broker counts the requests and bytes of each session. At either limit it refuses further requests and says why, so an agent stuck in a loop cannot use up my plan or my budget. I set both limits after measuring a few normal sessions.

Each session has its own socket, `/tmp/abx.<id>/b.sock`, in a folder that only I can open (`0700`). Each session also has its own broker and its own ref, `refs/sandboxes/<name>`, so several boxes can run at the same time.

### Leaving a session

When the agent ends, the start script asks the box two things: its `git status`, and how many commits on other branches are missing from the current one (`git rev-list --count --branches --not HEAD`). If something is not committed, I see:

```text
Uncommitted changes detected. Drop into a shell in the box to commit, or destroy the box?
```

If other branches have commits of their own, I get the same choice, with the number of commits.

- **The shell opens inside the box, behind `box-guard tty`.** I commit or merge there, and the work leaves in the Git bundle as usual.
- **No answer means no deletion.** If the terminal closes or the start script crashes, the box stays, and the next start names it. If the agent stops at a rate limit, I get the question.
- **The box can send a false or endless answer.** For both questions, the start script reads a few kilobytes at most, stops waiting after a few seconds, and never prints the answer unfiltered. No usable answer counts as uncommitted changes.

### Work coming back

The start script counts the bytes of the bundle while they arrive, and stops at a fixed limit. Without that limit, the box could fill the Mac's disk before any check runs. A bundle over the limit counts as no bundle, so the box stays.

The import script, `lib/git-quarantine-pull.sh`, first fetches the bundle into a temporary repository, made with `git clone --bare --shared`. The import script turns hooks off with `core.hooksPath=/dev/null`, limits the size of each written file with `ulimit -f`, and checks every object with `fsckObjects=true`. For each symlink and submodule it prints a line that starts with `AUDIT:`.

I ran the draft on 2027-01-01. The draft ran no planted hook, refused a commit that contained a `.git` folder, and reported the symlink and the submodule. Without these settings, Git ran the hook and accepted the commit.

### Packages

Packages come from `~/.cache/agent-box`, a folder on the Mac that the box can only read. The folder holds downloaded packages and nothing else. My normal package folders stay out, because they can contain logins.

Filling the folder must never run code from the project on my Mac. A second, disposable container does the download. The container has a network, but no login, no socket and no source code: it gets only the package list and the lockfile. Install scripts and source builds stay off there too (`--ignore-scripts` for npm and Bun, `--only-binary=:all:` for pip).

The package list and the lockfile come from the project, so they can be hostile. They could make the container call an attacker's server or a system inside a company network, or put a bad package into the folder that all boxes share. Before the container starts, a script on the Mac does two things:

1. The script refuses every download address outside the official public registries, every `git+` source and every direct link to an archive.
2. The script gives the container the official registry as a fixed setting, because some lockfiles, such as Bun's, name no address for normal packages.

The container must also not reach private or link-local addresses. How to block them is still open: in the prototype's tests, an ordinary Apple container reached the router and the Mac's network services.

On the Mac, `--ignore-scripts` and `--only-binary=:all:` alone are not enough. GitHub [warns](https://github.blog/changelog/2026-02-18-npm-bulk-trusted-publishing-config-and-script-security-now-generally-available) that a package installed from Git can still run code with `--ignore-scripts`.

## What must change before this is built

I had the draft checked on 2026-12-31 and 2027-01-01. These points are requirements for the first version:

| Finding | Status | Needed |
|---|---|---|
| The export command names a commit and no branch, so Git refuses to make the bundle | Tested, fails | Export `HEAD` |
| The size check adds up object IDs. It let 600 MB of zeros through, and refused five tiny files in 22 of 90 tries | Tested, fails | Add `--no-object-names` to `git rev-list`. With it, the script imported the tiny files in 60 of 60 tries and refused the zeros |
| A failed export or import ends the script, and the clean-up deletes the box and the commits | Read in the draft | Delete the box only after the import has worked. If the import fails, keep the bundle file and delete the box. If there is no bundle, stop the box, keep it and say so |
| `ulimit -f` does not stop a small bundle that unpacks to a huge file. `ulimit -f` let 100 MB of zeros through | Tested | Keep the check of the total unpacked size. The check refused the zeros |
| The script warns about uncommitted changes and deletes the box anyway | Read in the draft | Ask first, as "Leaving a session" describes |
| The script limits the box's `git status` answer to five lines, but not in bytes. In a separate test on the Mac, an endless line passed 878 MB in two seconds | Tested without a box | Limit the answer in bytes and in time |
| The list of files to review misses hooks folders, `package.json`, `mise.toml`, `Makefile`, CI files and `AGENTS.md` | Tested, they come through without a remark | Show every changed file |
| The omp auth broker and gateway exist | Commands present. Not set up here | Set up both, and test one login refresh |
| Claude Code's tool search fails through the gateway | [Open bug](https://github.com/can1357/oh-my-pi/issues/23827) | Test with tool search switched off |

## Controls for Rust and the login gateway

An outside review looked at what Rust and two long-running login services add to my threat model. The rules in the tables below belong to the first version, and none of them exists yet. The exact versions, library names and limits are in [`THREAT_MODEL.md`](../../THREAT_MODEL.md#planned-controls-for-the-agent-box).

**Building `box-guard`**

| Risk | Rule |
|---|---|
| A library runs code on my Mac while it compiles, through its `build.rs` | Pin the exact compiler in `rust-toolchain.toml` with the `minimal` profile. Commit `Cargo.lock` and build with `--locked` |
| An update adds more such code without notice | `tools/check.py` stays fast and needs only Python. It limits the number of libraries in `Cargo.lock`, accepts only the public registry as their source, and counts `unsafe` blocks. `Cargo.lock` does not show procedural macros or `build.rs` files, so `cargo metadata` checks those in the build script and in a CI job that runs only for `box-guard` changes |
| A memory error in the part that reads hostile requests | `broker.rs` starts with `#![forbid(unsafe_code)]`. Calls to the operating system stay in `tty.rs`, in a limited number of `unsafe` blocks |
| I fix a fault and keep running the old program | Never commit a compiled program. The start script compares a hash of the source with the hash from the last build, and stops if they differ |
| A crash leaves my terminal unusable | The start script always resets the terminal when it ends |

**Running the login services**

| Risk | Rule |
|---|---|
| A web page or a program without a token uses my logins | Never start the services with `--no-auth` or `--trust-proxy-headers`. Listen on the Mac's loopback only |
| A fault in `box-guard` exposes the logins themselves | `box-guard` gets its own limited token from `omp auth-gateway serve --clients`, which names the allowed models. `box-guard` never gets the gateway's main token, or the auth broker's token, which can read the live access tokens |
| The gateway uses my Claude subscription by accident | Never add a Claude subscription to the auth broker. A pool file also hides Claude subscription logins from the gateway and leaves only the API key |
| A hostile project writes false facts into my agents' long-term memory | Set `memory.backend: off` in the box. Never mount the Mac's memory databases, and never pass requests on to a memory service |
| The agent opens a channel that `box-guard` cannot check | Accept only the three standard paths, and refuse every request to switch to a WebSocket |
| Stopping the auth broker during a refresh makes a login unusable | Give it at least 130 seconds to stop. By its documentation, it waits up to 125 seconds for a refresh |

**Filling the box**

| Risk | Rule |
|---|---|
| A changed base image or agent package brings hostile code into every session | Pin the base image by its SHA-256 digest, and each agent by version. Rebuild only when I decide to |
| The package folder leaks a login or a private package | Fill it only with public package files. Refuse npm, Cargo and other login files |
| Filling the package folder runs a project's code on my Mac | Download in a disposable container that has a network and nothing of mine |
| A hostile lockfile makes that container call other servers, or puts a bad package into the shared folder | Accept only the official registries, and block private networks |

## Consequences

- **I must commit before I destroy a box.** The start script asks about uncommitted changes and about commits on other branches. Stashes, ignored files, commits that no branch holds and anything outside the project are deleted without a question. I accept this, because the search for leftover work caused the worst faults.
- **Boxes can pile up.** A box without an answer stays on the disk until I decide.
- **New packages need a step on the Mac first.** The agent cannot download one.
- **The gateway accepts any program that has one of its tokens.** The attacker model leaves out programs that already run on my Mac as me, and those can read the tokens.
- **Claude in the box costs extra.** Its requests are billed to the API key, not to my subscription.
- **An agent in the box starts without memory.** It does not know what my agents learned on the Mac, and I must add new lessons myself.
- **The model provider still sees everything** that the agent reads.
- **Harmful code can still arrive in a commit.** It runs if I check it out and start it.
- **I drop Touch ID.** Touch ID guarded a stored key against other programs on my Mac, and those are out of scope. Against an attacker in the box, Touch ID added nothing, because the key never entered the box.
- **Rust is new here.** The pinned libraries can still run their own code on my Mac when I build. Each update needs a look at the changes.

## How to undo it

- **Today:** delete this file. Nothing is installed.
- **After it is built:** remove the scripts, `box-guard` and the image, stop the gateway services, and delete their tokens. The removal takes minutes, because the box changes neither my repositories nor macOS settings.
- **The expensive part** is the habit. Once I rely on the box for untrusted code, I need a replacement before I remove it.

The prototype stays available as a private backup. The prototype's tests describe what a box must not do, and most of them can test the replacement too.

## Open questions

| Question | Who answers |
|---|---|
| Is Rust acceptable in my threat model, with the controls above? | Me. The outside review is done |
| Does the screen of each agent work through the filter? | A test, before the rest is built |

## Revisit when

- A maintained open-source tool runs several agents in a VM and refreshes their logins on the Mac.
- Custom code passes 1,200 lines, counted over all files without tests. Then stop and compare tools again. The estimate is about 560 lines, and the earlier limit of 600 left only 7% for surprises.
- I lose a commit that a branch still held, even once, or lose uncommitted work more than twice.
- Apple's `container` changes how `--network none` or socket mounts work.
