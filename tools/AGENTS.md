# `tools/` CI and verification contract

The `tools/` directory owns local and continuous integration (CI) verification for `workspace-bootstrap`. Keep this index short and load [`docs/ci-verification-contract.md`](docs/ci-verification-contract.md) when modifying the runner, cache layers, or GitHub Actions workflows.

## Operating posture

The verification layer separates three planes: layered caches under `$VERIFY_CACHE_ROOT` (toolchains, immutable fixtures, and optional local verdicts), a declarative Directed Acyclic Graph (DAG) and verdict control plane, and independent polyglot leaf checks.

When replacing `tools/check.py` with the Babashka `verify.edn` engine, deliver the new engine and delete `tools/check.py` in a single clean-cutover pull request. Do not maintain two parallel runners across multiple pull requests.

Keep `.github/workflows/checks.yml` merge-only (`push` to `main` and `workflow_dispatch`). Put fast, verbose feedback loops in local runs and `.githooks/pre-commit`.

## Hard boundaries for any runner edit

| Boundary | Rule |
| --- | --- |
| Five-code exit taxonomy | Exit `0` on pass, `1` on code or spec failure (never auto-retry), `2` on CLI or contract misuse, `3` on missing required tools or fixtures (never silently exit `0`), and `4` on timeout or transient infrastructure failure (safe to retry). |
| Symlink shims | Resolve executable paths with `abspath`, never `realpath`, so `mise` symlink shims keep `argv[0]` dispatch intact. |
| Template config isolation | Keep root `.miserc.toml` (`ignored_config_paths = ["dotfiles/mise/config.toml"]`) and child-env `MISE_IGNORED_CONFIG_PATHS` so shims invoked under `dotfiles/` never read the repository's untrusted dotfiles template. |
| Process-tree reaping | Terminate detached child process groups (such as Neovim children) on timeout or interrupt so zero orphan processes survive. |
| Engine test pyramid | Verify DAG ordering, exit-code precedence, detached process-group reaping, symlink-shim preservation, precondition fail-closed exits, and clean `git archive` reproducibility. Details live in [`docs/ci-verification-contract.md`](docs/ci-verification-contract.md#testing-pyramid-for-the-verification-engine). |
