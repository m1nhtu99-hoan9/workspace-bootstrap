# Verification platform contract and testing pyramid

Load this reference note when modifying `tools/check.py`, `.github/workflows/checks.yml`, `mise.toml`, or the planned Babashka `verify.edn` cutover. The short index stays in the parent directory's agent-guide file; the architectural contract, testing pyramid, and primary sources live here.

## Three orthogonal planes

A portable verification runner separates caching, orchestration, and check execution so moving between a laptop, a coding agent, GitHub Actions, and Blacksmith changes only how the cache directory mounts.

1. The **layered cache** lives under `$VERIFY_CACHE_ROOT` and splits into three keys. Toolchains (Layer 1) are pinned binaries keyed by operating system, architecture, and `mise.lock`; runners hydrate them through `~/.local/share/mise`, GitHub Actions cache, or Blacksmith `stickydisk`. Immutable fixtures (Layer 2) hold Neovim plugins from `lazy-lock.json`, treesitter parsers, and package caches keyed by lockfile digest. Write each fixture to a temporary directory and promote it with an atomic rename so parallel runs never corrupt shared state. Optional check verdicts (Layer 3) store `<action_digest>.verdict.json` locally for fast agent loops. Merge-to-main CI always passes `--no-verdict-cache` because lightweight runners do not enforce Bazel-style filesystem sandboxing.
2. The **control plane** reads a declarative Directed Acyclic Graph (DAG) of fixture nodes and check nodes. It runs each fixture once, fans out checks with explicit timeouts and process-group reaping, validates required binaries before execution, and writes a machine-readable verdict record to `.verify/verdict.json`.
3. The **execution plane** consists of narrow polyglot leaf executables in Python, Lua, Bun, Babashka, or Rust. Leaf checks remain unaware of whether they run on macOS, GitHub Actions, or Blacksmith.

## Five-code exit taxonomy

Industrial runners such as Buildkite separate code regressions from infrastructure faults by exit code so automation knows what to retry. Adopt five explicit exit codes across the runner:

| Exit | Class | Owner | Meaning and runner behaviour |
| ---: | --- | --- | --- |
| `0` | Pass | None | Every selected required check ran and passed with zero silent skips. |
| `1` | Code or spec failure | Caller | Deterministic regression in repository code. Never auto-retry. |
| `2` | Contract or usage error | Caller | Unknown node, conflicting flags, or malformed verdict output. |
| `3` | Precondition failure | Environment | Missing required binary or unhydrated fixture. Replaces silent `SKIP_ALL` unless explicitly opted out. |
| `4` | Platform or transient failure | Infra | Timeout, `SIGKILL`, cache mount error, or runner out-of-memory. Safe to auto-retry. |

## Verdict record shape (`verify.verdict/v1`)

Modelled on Bazel's Build Event Protocol, each run writes `.verify/verdict.json` (and optionally streams newline-delimited JSON with `--format jsonl`) so humans, coding agents, and CI never scrape terminal prose. Each file records run metadata: `schema`, `revision`, `dirty`, `runner` (`kind`, `os`, `arch`), and `overall` (`status`, `exit_code`). It also records one entry per node: `id`, `kind`, `required`, `status`, `fault`, `cache`, `input_digest`, `duration_ms`, `skipped_reason`, `recovery_hint`, and `evidence_path`.

## Testing pyramid for the verification engine

Test the verification runner itself across four layers before merging any cutover:

1. **Pure functional core (unit and property tests):** verify topological DAG ordering and cycle rejection so every cycle exits `2` and no node runs before its dependencies. Verify `--affected` glob routing: file deletions trigger `static`, core harness edits trigger all required nodes, and clean trees run zero nodes. Verify that exit-code aggregation across parallel nodes is commutative and associative. Validate every emitted verdict against the `verify.verdict/v1` schema.
2. **Hostile OS and process-boundary tests (real subprocesses and stub binaries on `PATH`, zero mocks):** spawn a child that creates a new session and grandchild process, trigger a timeout or interrupt, and assert exit `4` with zero surviving grandchildren. Invoke a symlinked stub on `PATH` and assert `argv[0]` keeps the symlink path via `abspath`. Hide a required tool from `PATH` and assert exit `3`, `fault: "precondition"`, and a non-empty `recovery_hint`. Place an untrusted `mise/config.toml` in a parent fixture directory and confirm child processes ignore it. Run two parallel workers against one cold fixture cache key to prove atomic promotion without corruption, and pass an unwritable log or trace path to confirm the original check output and exit code survive.
3. **Negative-fixture contract smoke test:** execute a small fixture graph containing one failing check (`1`), one missing-tool check (`3`), and one timed-out check (`4`), asserting valid `.verify/verdict.json` output and exact exit codes for all three.
4. **Clean-checkout reproducibility check:** export `git archive HEAD` into an empty temporary directory with a clean `HOME` and `$VERIFY_CACHE_ROOT`; confirm the first run hydrates fixtures cleanly and the second run reuses them without re-downloading.

## Primary sources and inspirations

- Exit-code fault separation draws from [Buildkite Automatic Retry](https://buildkite.com/docs/pipelines/configure/retry) and [Buildkite Soft Fail](https://buildkite.com/docs/pipelines/configure/soft-fail).
- Separating the action cache from storage caches and emitting a structured Build Event Protocol verdict draws from [BuildBuddy: Bazel Remote Caching and Execution](https://www.buildbuddy.io/blog/bazels-remote-caching-and-remote-execution-explained/).
- Sticky NVMe runner caching, mutable volume traps, and branch protection draw from [Blacksmith Sticky Disks](https://docs.blacksmith.sh/blacksmith-caching/dependencies-sticky-disks) and [Blacksmith: Physics of Docker Build Caching](https://www.blacksmith.sh/blog/the-physics-of-docker-build-caching).
- Container DAG layer caching trade-offs draw from [Docker: Merge and Diff DAGs](https://www.docker.com/blog/mergediff-building-dags-more-efficiently-and-elegantly/).
- Tool pinning and early-init config ignoring draw from [mise Configuration](https://mise.jdx.dev/configuration.html), [mise Settings](https://mise.jdx.dev/configuration/settings.html), and [mise Security](https://mise.jdx.dev/security.html).
- The Babashka control-plane runtime draws from the [Babashka Book](https://book.babashka.org/) and [Babashka Tasks CLI](https://blog.michielborkent.nl/babashka-tasks-cli.html).
