# Clojure DevSecOps starter layout

Copy this folder into a new Clojure service on Day 1 for pure Babashka and abstract syntax tree (AST) security gates, fail-closed Trivy scanning, and hardened continuous integration (CI). For the operational guide behind every choice here, read [the golden-path Clojure DevSecOps runbook](../../playbooks/clojure-devsecops-golden-path.md).

## What lives in this starter

- Toolchain and tasks: [`mise.toml`](mise.toml) (pinned Java, Clojure, Babashka, and single-binary scanners) and [`bb.edn`](bb.edn) (`check:fast`, `check:security`, `check:ci`).
- Pure AST static analysis: [`.clj-kondo/config.edn`](.clj-kondo/config.edn), [`.clj-kondo/hooks/security.clj`](.clj-kondo/hooks/security.clj), [`scripts/sast_boundary_check.bb`](scripts/sast_boundary_check.bb), and the planted negative fixture [`test-fixtures/bad_boundary.clj`](test-fixtures/bad_boundary.clj).
- Supply chain and suppression hygiene: [`scripts/check_trivyignore.bb`](scripts/check_trivyignore.bb) and [`scripts/sca_sbom_gate.bb`](scripts/sca_sbom_gate.bb).
- Runtime and web authorisation checks: [`scripts/hostile_boundary_gate.bb`](scripts/hostile_boundary_gate.bb), [`test-fixtures/happy_order.jsonl`](test-fixtures/happy_order.jsonl), and [`test/app/routes_auth_test.clj`](test/app/routes_auth_test.clj).
- Container, CI, and governance: [`Dockerfile`](Dockerfile), [`.dockerignore`](.dockerignore), [`.github/workflows/ci.yml`](.github/workflows/ci.yml), [`.github/renovate.json`](.github/renovate.json), [`CODEOWNERS`](CODEOWNERS), and [the threat model template](threat-model.md).

## Copy and self-test in under five seconds

Still, never trust a starter template until its own negative tests fail closed on your machine. After copying these files into your repository root, replace the placeholder `@sha256:` digests in `Dockerfile` and the `@owner` handle in `CODEOWNERS`, run `mise lock`, and run the built-in self-tests:

```bash
bb check:fixture
bb check:trivyignore
actionlint .github/workflows/ci.yml
```

Running `bb check:fixture` proves that `clj-kondo` exits `3` and `scripts/sast_boundary_check.bb` exits `1` (including the planted `#_{:clj-kondo/ignore [:discouraged-var]}` bypass) against `test-fixtures/bad_boundary.clj`. Once those pass, wire `bb check:ci` into your repository's required branch checks.
