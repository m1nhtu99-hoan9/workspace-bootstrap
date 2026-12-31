# 0001: Run coding agents in a box without a network

- Status: Proposed, 2026-12-31. I have decided to retire the Python prototype. The replacement is a design only, and none of it is built
- Scope: running omp and Claude Code on my Mac for work on code I do not fully trust. Copilot comes later.

## Decision

Run each agent in a small Linux virtual machine (VM) from Apple's [`container`](https://github.com/apple/container) 1.8.0, started with `--network none`. I call this VM the box. One Unix socket leads out of it, to a small program on the Mac.

- **Logins** stay on the Mac, in the auth broker and auth gateway that [omp](https://github.com/can1357/oh-my-pi) already has. The box gets a fake key.
- **Work** goes in and comes out as Git bundles. I review it as a separate ref before I use it.
- **Whatever is not committed is lost.** The box is deleted as soon as the committed work is on the Mac.
- **Custom code** is limited to a Rust program called `box-guard` and three short shell scripts.

The 849-line Python prototype is retired. I will not fix its remaining faults.

No `box-guard` code gets written before I have reviewed what Rust adds to [`THREAT_MODEL.md`](../../THREAT_MODEL.md).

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
| Can the box reach the Mac's `localhost`? | Not proven. An ordinary container could not reach it either |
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

I reject the four tools marked "never run" because, from what I read, they do not match my conditions. A rejection from reading is weaker than a test. If the design below fails, Docker Sandboxes and Matchlock are the first two to try.

## Scope of the first version

**Built first (MVP).** The box is not ready for real work until every row holds:

| Part | Included | Done when |
|---|---|---|
| Box | Apple `container` 1.8.0 with `--network none`, one Unix socket, image pinned by digest | The prototype's network isolation tests pass |
| `box-guard` | One Rust program with `tty` and `broker`. No `unsafe` code in the broker | omp and Claude Code are usable through the filter, and the broker refuses hostile requests within its size limits |
| Logins | omp auth broker and auth gateway on the Mac | One login refresh works, and no real login is found in the box |
| Work coming back | The Git import script, with the corrections listed below | The script imports small commits, refuses oversized ones, and no failure deletes committed work |
| Packages | A read-only folder with public npm, Bun and Python packages | A project installs from the folder, and the box cannot write to it |
| Checks | `tools/check.py` limits the libraries, `build.rs` files and `unsafe` blocks | A forbidden library makes the check fail |

**Later, only when I miss it:**

| Item | Why it waits |
|---|---|
| `--allow-pkg-get`, a proxy that downloads packages during a session | The proxy opens a way out of the box. First I want to know how often the package folder is not enough |
| The standalone Copilot CLI | The CLI needs its own connection to GitHub, past the login gateway. Whether Copilot works through omp is not tested yet |
| Rust projects in the box | Cargo writes to its own folder, so it needs a separate copy of the packages |
| Touch ID | It protected a paid key in the prototype |

**Not planned:** searching for work that was not committed, and keeping a box to rescue such work. A box is kept only when committed work could not be brought back.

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
  broker -->|"checked request with the gateway token"| gateway["omp auth-gateway"]
  gateway -->|"request with my login"| provider["Model provider"]
  agent -->|"Git bundle, at the end"| import["Import script"]
  import -->|"new ref to review"| repo["My repository"]
```

Not shown: the bundle that brings the project in, the omp auth broker that refreshes logins, and the package folder.

| Part | Job | Size, estimated |
|---|---|---|
| `box-guard broker` | Accepts four API paths, limits sizes, refuses tools that make the provider fetch web pages, writes a new request | about 200 lines of Rust, no `unsafe` |
| `box-guard tty` | Passes on only known screen codes, so the box cannot write my clipboard | about 220 lines of Rust |
| Shell scripts | Start the box, import the work, run `socat` | about 105 lines |
| Image and model settings | Fixed versions of the agents and tools | about 35 lines |

Two programs here are called a broker. The omp auth broker stores and refreshes my logins. The `box-guard` broker only checks what comes out of the box.

The four libraries used by `box-guard` are `vte`, `libc`, `httparse` and `serde_json`. The gateway makes the connection to the provider, so `box-guard` has no encryption code.

Packages come from a folder on the Mac that the box can only read. It holds downloaded packages and nothing else. My normal package folders stay out, because they can contain logins.

## What must change before this is built

I had the draft checked on 2026-12-31. These points are requirements for the first version:

| Finding | Status | Needed |
|---|---|---|
| The export command names a commit and no branch, so Git refuses to make the bundle | Tested, fails | Export `HEAD` |
| The size check adds up object IDs. It let 600 MB of zeros through, and refused five tiny files in 22 of 90 tries | Tested, fails | Add `--no-object-names` to `git rev-list`. With it, the script imported the tiny files in 60 of 60 tries and refused the zeros |
| A failed export or import ends the script, and the clean-up deletes the box and the commits | Read in the draft | Delete the box only after the import has worked. If the import fails, keep the bundle file and delete the box. If there is no bundle, stop the box, keep it and say so |
| The list of files to review misses hooks folders, `package.json`, `mise.toml`, `Makefile`, CI files and `AGENTS.md` | Tested, they come through without a remark | Show every changed file |
| The omp auth broker and gateway exist in 19.8.14 | Commands present. Not set up here | Set up both, and test one login refresh |
| Claude Code's tool search fails through the gateway | [Open bug](https://github.com/can1357/oh-my-pi/issues/23827) | Test with `ENABLE_TOOL_SEARCH=false` |

## Controls for Rust and the login gateway

An outside review looked at what Rust and two long-running login services add to my threat model. These rules belong to the first version, and move into `THREAT_MODEL.md` when `box-guard` is built. None of them exists yet.

**Building `box-guard`**

| Risk | Rule |
|---|---|
| A library runs code on my Mac while it compiles, through its `build.rs` | Pin the exact compiler in `rust-toolchain.toml` with the `minimal` profile. Commit `Cargo.lock` and build with `--locked` |
| An update adds more such code without notice | `tools/check.py` allows no procedural macros, at most 12 libraries, and a `build.rs` only in `libc`, `httparse`, `serde_json`, `serde_core` and `zmij` |
| A memory error in the part that reads hostile requests | `broker.rs` starts with `#![forbid(unsafe_code)]`. Calls to the operating system stay in `tty.rs`, in at most 12 `unsafe` blocks |
| I fix a fault and keep running the old program | Never commit a compiled program. The start script compares a hash of the source with the hash from the last build, and stops if they differ |
| A crash leaves my terminal unusable | The start script always resets the terminal when it ends |

**Running the login services**

| Risk | Rule |
|---|---|
| A web page or a program without the token uses my logins | Never start the services with `--no-auth` or `--trust-proxy-headers`. Listen on the Mac's loopback only |
| A fault in `box-guard` exposes the logins themselves | `box-guard` gets the gateway's token, which allows model requests. `box-guard` never gets the auth broker's token, which can read the live access tokens |
| The agent opens a channel that `box-guard` cannot check | Block `/v1/tunnel`, and refuse every request to switch to a WebSocket |
| Stopping the auth broker during a refresh makes a login unusable | Give it at least 130 seconds to stop. By its documentation, it waits up to 125 seconds for a refresh |

**Filling the box**

| Risk | Rule |
|---|---|
| A changed base image or agent package brings hostile code into every session | Pin the base image by its SHA-256 digest, and each agent by version. Rebuild only when I decide to |
| The package folder leaks a login or a private package | Fill it only with public package files. Refuse npm, Cargo and other login files |

The review's list of libraries with a `build.rs` left out `httparse`. Version 1.10.1 has a `build.rs`, so I added it.

## Consequences

- **I must commit before I leave a session.** Uncommitted files, stashes and anything outside the project are deleted. I accept this, because the search for leftover work caused the worst faults.
- **New packages need a step on the Mac first.** The agent cannot download one.
- **The gateway accepts any program that has its token.** A program that already runs on my Mac as me can read the token and use my logins.
- **The model provider still sees everything** that the agent reads.
- **Harmful code can still arrive in a commit.** It runs if I check it out and start it.
- **I drop Touch ID.** It guarded one paid key on disk. The logins in the omp broker do not have that lock.
- **Rust is new here.** The pinned libraries can still run their own code on my Mac when I build. Each update needs a look at the changes.

## How to undo it

- **Today:** delete this file. Nothing is installed.
- **After it is built:** remove the scripts, `box-guard` and the image, stop the two omp services, and delete the gateway token. The removal takes minutes, because the box changes neither my repositories nor macOS settings.
- **The expensive part** is the habit. Once I rely on the box for untrusted code, I need a replacement before I remove it.

The prototype stays available as a private backup. The prototype's tests describe what a box must not do, and most of them can test the replacement too.

## Open questions

| Question | Who answers |
|---|---|
| Is Rust acceptable in my threat model, with the controls above? | Me. The outside review is done |
| May I use my own Claude subscription through a private gateway? [Anthropic's terms](https://code.claude.com/docs/en/legal-and-compliance) reserve subscription logins for its own apps, and say that developers may not "collect, store, or intermediate" them | Anthropic. Until then, Claude uses a paid API key. The key stays on the Mac like the other logins |
| Does the screen of each agent work through the filter? | A test, before the rest is built |

## Revisit when

- A maintained open-source tool runs several agents in a VM and refreshes their logins on the Mac.
- Custom code passes 600 lines, counted over all files. Then stop and compare tools again.
- I lose committed work once, or lose uncommitted work more than twice.
- Apple's `container` changes how `--network none` or socket mounts work.
