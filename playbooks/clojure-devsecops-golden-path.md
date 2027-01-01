# Golden-path Clojure DevSecOps runbook

Start every new Clojure service with a pure Babashka and abstract syntax tree (AST) security pipeline that runs locally in under five seconds and fails closed through deployment. Every runnable file referenced below lives in [the Clojure DevSecOps starter](../examples/clojure-devsecops/README.md).

## Ownership boundary

The golden-path runbook owns Day-1 and Day-2 operational setup for a Clojure service repository: locked toolchains, Babashka gates, application and container security checks, hardened continuous integration (CI), cryptographic provenance, deploy-time verification, automated dependency drift control, and emergency break-glass governance. It also owns a short set of engine correctness and HTTP layer rules for those services. For underlying Java Virtual Machine (JVM), Unix input/output, and cross-ecosystem runtime hazards, read [host-runtime and niche-ecosystem safety](host-runtime-and-niche-ecosystem-safety.md) instead of duplicating those checklists here.

## Day-1 setup: lock inputs and guard every bypass surface

Still, a fast pipeline fails if two machines resolve different binaries, accept tampered archives, or let a contributor silence a red gate without review.

1. Pin the pure JVM, Babashka, and single-binary security toolchain in [mise.toml](../examples/clojure-devsecops/mise.toml) (`java`, `clojure`, `babashka`, `clj-kondo`, `gitleaks`, `trivy`, `actionlint`, `zizmor`, `hadolint`) with no Python runtime and no second vulnerability scanner. Run `mise lock`, commit `mise.lock`, and enforce `install_args: --locked` in CI.
2. Flip Clojure repository checksum verification from `:warn` to `:fail` in `deps.edn` by setting `:checksum :fail` on Maven Central and Clojars under `:mvn/repos`. Because `deps.edn` has no native transitive lockfile, treat `:git/url` dependencies as high-review items pinned strictly to 40-character commit SHAs.
3. Protect every control-plane and bypass surface with [CODEOWNERS](../examples/clojure-devsecops/CODEOWNERS) and GitHub Branch Rulesets: `.github/workflows/`, `.github/renovate.json`, `mise.toml`, `mise.lock`, `deps.edn`, [bb.edn](../examples/clojure-devsecops/bb.edn), `build.clj`, `Dockerfile`, `.dockerignore`, `.trivyignore.yaml`, `.clj-kondo/`, and `scripts/`. Code-owner review on those paths stops humans and autonomous coding agents from relaxing a red gate, hiding a Critical Common Vulnerabilities and Exposures (CVE) entry in an ignore file, or altering uberjar packaging unreviewed.
4. Require unit tests, integration tests, and security gates as mandatory status checks before merge to `main`. Deliver runtime secrets via OpenID Connect (OIDC) federation to your secret manager (AWS Secrets Manager, GCP Secret Manager, or Vault) and GitHub Environments with required reviewers, never static long-lived cloud keys.

## Day-1 static analysis and application security gates

Generic Java bytecode scanners such as SpotBugs and FindSecBugs drown Clojure ahead-of-time (AOT) classes in compiler noise. Pair Clojure-native AST checks with fast service-level tests that catch web-service flaws.

1. Configure [.clj-kondo/config.edn](../examples/clojure-devsecops/.clj-kondo/config.edn) with `:discouraged-var` (`clojure.core/read-string`, `clojure.tools.reader/read-string`, `load-string`, `load-reader`, `load-file`, `eval`, `clojure.java.shell/sh`), `:discouraged-java-method` (`Runtime/getRuntime`, `SAXParserFactory/newInstance`, `DocumentBuilderFactory/newInstance`, `XMLInputFactory/newInstance`, `TransformerFactory/newInstance`), and `:analyze-call` hooks in [.clj-kondo/hooks/security.clj](../examples/clojure-devsecops/.clj-kondo/hooks/security.clj) for `clj-yaml.core/parse-string` (`:unsafe true`) and shell interpreter `-c` calls. Leave `clojure.xml` unbanned on Clojure `1.11+` because `CLJ-2611` disabled XML external entity (XXE) processing by default.
2. Run [scripts/sast_boundary_check.bb](../examples/clojure-devsecops/scripts/sast_boundary_check.bb) via `bb check:boundary`. Use `clj-kondo --analysis {:java-class-usages true}` (normalising `:class` strings via `(symbol (str class))`) to catch banned JVM deserialization and scripting classes (`ObjectInputStream`, `XMLDecoder`, `MarshalledObject`, `XStream`, raw SnakeYAML `Yaml` and `Constructor`, `ProcessBuilder`, `ScriptEngineManager`), with an explicit `--allow-wrapper` flag for code-owned process wrappers. Pair it with built-in `rewrite-clj.zip` (`z/of-file*` and `z/next*` to inspect `#_` discard nodes) to flag wildcard network binds, unchecked `OutputStreamWriter` on `System/out`, shell interpreter vectors, standalone `{:unsafe true}` maps, and inline `#_{:clj-kondo/ignore ...}` suppressions targeting protected security linters. Legitimate exceptions belong in audited `:config-in-ns` entries inside `.clj-kondo/config.edn`.
3. Keep [test-fixtures/bad_boundary.clj](../examples/clojure-devsecops/test-fixtures/bad_boundary.clj) in the repository and run `bb check:fixture` inside `bb check:fast`. Every local run proves the negative fixture fails closed (`clj-kondo` exit `3`, boundary scanner exit `1`, including a planted `#_{:clj-kondo/ignore [:discouraged-var]}` bypass) while `src/` stays clean.
4. Enforce default-deny web authorisation in [test/app/routes_auth_test.clj](../examples/clojure-devsecops/test/app/routes_auth_test.clj). Attach authentication in Reitit as a named middleware map (`:app.auth/require-auth`) and run a fast unit test that walks `(reitit.core/routes router)`, asserts every non-public endpoint includes the auth middleware, fails closed if `0` routes compile, and rejects stale entries in the `public-routes` allowlist. Pair that test with parameterised `next.jdbc` queries (never string-interpolated SQL) and strict URL allowlisting on outbound HTTP clients.

## Day-1 supply chain, exception hygiene, and boundary testing

Never run bare `trivy fs .` against `deps.edn`. Bare filesystem scans report `0` targets and exit `0`.

1. Run [scripts/check_trivyignore.bb](../examples/clojure-devsecops/scripts/check_trivyignore.bb) (`bb check:trivyignore`) before every Trivy scan. Ban legacy plain-text `.trivyignore` files and require `.trivyignore.yaml` where every suppression includes an `id`, a written `statement` (justification and tracking ticket), and an `expired_at` date that is neither expired nor more than `90` days in the future.
2. Run [scripts/sca_sbom_gate.bb](../examples/clojure-devsecops/scripts/sca_sbom_gate.bb) (`bb check:sca`). Resolve the runtime classpath with `clojure -Spath`, stage every resolved Java archive (JAR) with an index prefix to avoid filename collisions, generate a CycloneDX software bill of materials (SBOM) with `trivy rootfs`, and fail closed with exit `2` if `0` JARs or `0` SBOM components appear. Classpath JAR staging covers Maven and Clojars JARs with Project Object Model (POM) metadata, so audit `:git/url` and `:local/root` dependencies separately.
3. Emit a Static Analysis Results Interchange Format (SARIF) report with `--scanners vuln,license` in the same pass so accidental copyleft transitive JARs appear alongside CVEs in the GitHub Security tab. Keep Trivy as the single software composition analysis (SCA) engine so you maintain only one `.trivyignore.yaml`.
4. Gate pull requests (PRs) on `CRITICAL` with `--ignore-unfixed`, upload `HIGH` findings as SARIF warnings, and run a weekly scheduled scan to catch `HIGH` drift and newly expired `.trivyignore.yaml` entries without stalling unrelated bugfixes.
5. Build a reproducible uberjar (normalising zip entry timestamps in `build.clj`) and run [scripts/hostile_boundary_gate.bb](../examples/clojure-devsecops/scripts/hostile_boundary_gate.bb) (`bb check:hostile`). Enforce `control-happy-path` as a hard precondition before testing broken-pipe exit handling, `2000`-level JSON nesting, and malformed JSON lines, with per-probe timeouts so a hung JVM never stalls CI. For HTTP services exposing `/openapi.json`, run Schemathesis against a loopback instance in a nightly or pre-release job. Map every boundary check back to [the threat model template](../examples/clojure-devsecops/threat-model.md).

## Day-1 container hardening, CI security, and deploy-time verification

Signing an artefact without verifying it at deploy time is theatre. Scanning only JARs also misses operating system (OS) and Java Runtime Environment (JRE) vulnerabilities.

1. Ship services in a multi-stage [Dockerfile](../examples/clojure-devsecops/Dockerfile) linted with `hadolint` and paired with a strict [.dockerignore](../examples/clojure-devsecops/.dockerignore) (excluding `.git`, `.env*`, `test-fixtures`, and `scripts`). Pin both the builder (`clojure:temurin-21-tools-deps-bookworm-slim@sha256:...`) and runtime (`gcr.io/distroless/java21-debian12:nonroot@sha256:...`) images by immutable digest. Run as non-root user and group `65532:65532` with `-XX:+ExitOnOutOfMemoryError`, `-XX:MaxRAMPercentage=75.0`, and `-XX:-UsePerfData` for read-only root filesystem compatibility, and enforce `--read-only`, `--cap-drop=ALL`, `no-new-privileges`, and a bounded `/tmp` tmpfs at runtime.
2. Harden [.github/workflows/ci.yml](../examples/clojure-devsecops/.github/workflows/ci.yml): set `permissions: {}` at the top level, grant minimal per-job permissions, set `persist-credentials: false` on every `actions/checkout` step, and pin every third-party Action to a 40-character commit SHA.
3. Run both `actionlint` (workflow syntax) and `zizmor --offline` (workflow security) in a dedicated `workflow-audit` job. Because `zizmor --format=sarif` exits `0` by design, emit the SARIF report first and run `zizmor --offline` a second time as the fail-closed gate.
4. Scope secret scanning to commit cadence: enable GitHub Push Protection to stop secrets before they leave laptops, run `gitleaks git --no-banner --log-opts=origin/main..HEAD` on PRs for fast incremental checks, and run full-history `gitleaks git --no-banner` (`fetch-depth: 0`) on the weekly scheduled workflow.
5. Isolate runner trust boundaries. Parameterise `runs-on` as `${{ vars.CI_RUNNER || 'ubuntu-24.04' }}` only on the untrusted `verify` job, where Blacksmith bare-metal runners are a tentative drop-in option for faster iteration. Pin `workflow-audit`, `container-release`, and `deploy` strictly to GitHub-hosted `ubuntu-24.04` runners so third-party runner vendors never enter your OIDC signing or production deploy trust boundary.
6. Build, scan, push, and attest inside `container-release` only on protected pushes (`main` and `v*` tags), never on untrusted PRs. Build the image locally first (`load: true`, `push: false`), generate a full-image CycloneDX SBOM (OS, JRE, and uberjar), upload `trivy image` SARIF (`vuln,license`), and fail closed on fixable `CRITICAL` CVEs before pushing to GitHub Container Registry (GHCR).
7. Match signing mode to repository visibility. On public repositories and GitHub Enterprise Cloud, bind Supply-chain Levels for Software Artifacts (SLSA) build provenance and the full-image CycloneDX SBOM to the immutable `@sha256:` digest with `actions/attest@v4`. On private repositories on Free, Pro, or Team plans, never use public keyless `cosign`, because Sigstore Fulcio publishes private repository names, workflow paths, and refs to the public Rekor transparency log. Sign and attest with a Key Management Service (KMS) key (`AWS KMS`, `GCP KMS`, or `Vault`) using `cosign sign --key "$COSIGN_KMS_URI" --tlog-upload=false` and `cosign attest --tlog-upload=false`.
8. Enforce verification before deployment. In the `deploy` job (protected by a `production` GitHub Environment) or Kubernetes admission control, verify both provenance and CycloneDX SBOM against the exact `ghcr.io/<owner>/<repo>@sha256:...` digest using `gh attestation verify` (or `cosign verify --key "$COSIGN_KMS_URI" --insecure-ignore-tlog` for private KMS signing), and deploy only the immutable digest.

## Engine correctness

The starter does not include these checks yet, so add them to each new service.

1. Make every required test call the code that ships. Keep a second, simpler implementation only to compare its answers with the shipped one.
   - Check: for each required test, name the function it runs. Then plant a bug in each critical part of the shipped code and confirm a test fails.
   - Failure mode: tests that exercise a duplicate helper instead of the shipped loop miss regressions in production code.
2. Keep clock reads, file access and printing out of core namespaces. Pass dates and data in as arguments.
   - Check: a `clj-kondo` hook for clock calls, `:discouraged-var` for `slurp`, `spit`, `println` and `prn`, and `:discouraged-namespace` for `clojure.java.io`. One test lints a bad snippet and expects a failure. Still, the hook does not see indirect calls.
   - Failure mode: `:discouraged-var` rules alone miss indirect or macro-wrapped I/O and clock calls that a `clj-kondo` hook catches.
3. Turn on `*warn-on-reflection*` in each production namespace, and make the test command fail when the output contains a reflection warning.
   - Check: the test command searches the captured output, because a warning alone does not change the exit code. It sees only the namespaces that set the flag and that the tests load.
   - Failure mode: preventive check against silent reflection overhead.
4. Declare Malli function schemas with `m/=>` and instrument them in the test runner only.
   - Check: the runner calls `malli.instrument/instrument!` before the tests. A changed argument list fails until its schema changes too.
   - Failure mode: mixing incompatible unit types in plain maps can produce plausible wrong numbers without instrumented schemas.
5. Do not let numbers pass through binary floating point or overflow in intermediate steps. Read the number text from JSON, check that it is a positive whole number, and bound its size without expanding the exponent.
   - Check: tests send large values, fractions and very large exponents through the command line, followed by a normal input. Compare large results with an independent implementation.
   - Failure mode: large values overflow `long` and stop the stream; a short exponent such as `1e1000000000` can demand a huge integer.
6. Reject nested values where a field must be text, before any recursive deserializer reads them. Keep Jackson's nesting limit bounded, and raise it only if your input contract requires deeper nesting. Set it together with the other parser limits in the [host-runtime checklist](host-runtime-and-niche-ecosystem-safety.md).
   - Check: a test sends 10,000 nested arrays in each such field and expects a normal error. A second test proves that ignored fields may still be nested.
   - Failure mode: one deeply nested line can end the process with `StackOverflowError`.
7. Give every search loop an exit for the case where no answer exists, such as no future slot with enough capacity.
   - Check: tests cover a later capacity that is too small or missing, and one that is large enough only far in the future.
   - Failure mode: an unbounded search loop can hang forever. Decide whether to reject only the failing item or stop the stream.
8. Flush after each output line when a caller may wait for each answer.
   - Check: a test writes one item to a live pipe and must read the answer before it closes the input.
   - Failure mode: flushing only at end of input stalls streaming callers, at a modest throughput cost per flushed line.
9. For every in-memory map, write down what adds an entry, what removes one, and what happens when the process restarts.
   - Check: measure live heap after forcing a full collection, and state the limit in the service's README.
   - Failure mode: unbounded idempotency stores, caches without eviction, and tables that keep expired entries grow without limit.

## HTTP layer

The example is Ring with `ring-jetty-adapter`, which runs on the Jetty 12 server.

1. Run one contract test against the real server before you compare speed. Include wrong methods, malformed JSON, unknown routes and an oversized body.
   - Check: the test starts the server on a free port and asserts status, content type and error shape for each case.
   - Failure mode: minimal adapters can drop malformed requests with no response at all compared to Jetty.
2. Cap the request body while you read it, and catch every `Throwable` at the outer edge.
   - Check: a 2 MiB body must receive status 413. The example cap is 64 KiB, and the adapter's default header cap is 8 KiB.
   - Failure mode: uncapped readers accept oversized payloads into application state.
3. Let the server own the time and the identity of a request. Ignore caller timestamps, and reject a reused ID that carries different data.
   - Check: tests send future and negative timestamps, and reuse an ID with a different payload.
   - Failure mode: out-of-order caller timestamps can bypass per-window capacity limits.
4. Set the idle timeout and the limit on requests in progress yourself. A custom `:thread-pool` replaces the adapter's `:max-threads` and `:max-queued-requests` options.
   - Check: the example sets a 10-second idle timeout. An optional semaphore returns 503 above the limit, keeps `/health` reachable and has a test. It is off by default, so the example sets no limit unless you turn it on.
   - Failure mode: without load shedding, overload degrades useful throughput sharply.
5. Make shutdown finish the requests in progress, and register a shutdown hook that calls it.
   - Check: not built. The example sets a 5-second drain, but its serve command registers no shutdown hook. Add the hook, and add a test that stops the server during a request.
   - Failure mode: stopping the server without draining can cut off in-flight state updates.
6. Say what a restart loses. Do not describe a log as durability until the server writes it and replays it at startup.
   - Check: the example adds a response header that says the state is in memory only. Still, no test restarts the server and recovers state, because recovery was not built.
   - Failure mode: unused log helpers can mislead readers into assuming crash recovery exists.

## Day-2 drift control: Renovate with a 5-day cooldown

SHA-pinned Actions, `@sha256:` Docker digests, `mise.lock`, and `deps.edn` rot quickly without automated updates, yet blind auto-merging exposes you to compromised fresh releases.

Commit [.github/renovate.json](../examples/clojure-devsecops/.github/renovate.json) extending `config:recommended`, `helpers:pinGitHubActionDigestsToSemver`, and `:dependencyDashboard`. Set `minimumReleaseAge: "5 days"` and `internalChecksFilter: "strict"` so Renovate opens no branches or PRs until a release ages five days. Group non-major updates by manager (`github-actions`, `mise`, `deps-edn`, and `dockerfile`), require Dependency Dashboard approval for major bumps, keep `automerge: false`, and allow `vulnerabilityAlerts` to bypass the cooldown immediately.

## Emergency break-glass policy

Strict gates without an audited override path tempt teams to disable branch protection during an overnight outage and forget to restore it.

1. Never edit `.github/workflows/ci.yml` or disable Branch Rulesets permanently to ship a hotfix.
2. Restrict bypass permissions in GitHub Branch Rulesets to a small, audited incident-commander team, never bots or general developers.
3. When a non-functional gate blocks a severity-0 hotfix (such as an upstream Trivy database outage or Renovate's 5-day cooldown blocking an urgent patch), open a normal hotfix PR citing the incident ID with a second engineer reviewing the diff. For a blocking CVE with a documented mitigation, add a short-lived `.trivyignore.yaml` entry with `expired_at` set to `7` days or fewer instead of bypassing CI. If a full ruleset bypass is unavoidable, require incident-commander approval, log the bypass commit SHA in the incident channel, and open a severity-1 follow-up ticket due within `48` hours to restore green checks and re-deploy an attested image.

## What this runbook retires

Retire ad-hoc Python security glue, dual Trivy plus `osv-scanner` ignore lists, permanent `.trivyignore` files, unchecked inline `:clj-kondo/ignore` comments, floating GitHub Action and Docker tags, public keyless signing on private repos, unverified attestations, and informal branch-protection disables during outages. Every new Clojure service copies the starter layout on Day 1 and evolves it through code-owned, tested gates.

## Primary references

- [Google: Building Secure and Reliable Systems](https://sre.google/books/building-secure-reliable-systems/) for audited break-glass governance and least-privilege automation.
- [SLSA](https://slsa.dev/) and [GitHub Artifact Attestations](https://docs.github.com/en/actions/security-for-github-actions/using-artifact-attestations/using-artifact-attestations-to-establish-provenance-for-builds) for provenance isolation and deploy-time verification.
- [Open Web Application Security Project (OWASP) Top 10 CI/CD Security Risks](https://owasp.org/www-project-top-10-ci-cd-security-risks/) and [OpenSSF Scorecard](https://scorecard.dev/) for SHA pinning, `permissions: {}`, and runner trust boundaries.
- [Sigstore Cosign Overview](https://docs.sigstore.dev/cosign/signing/overview/) and [Rekor Transparency Log Overview](https://docs.sigstore.dev/logging/overview/) for why private repos use KMS signing with `--tlog-upload=false`.
- [GitHub Security Hardening for GitHub Actions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions), [zizmor](https://docs.zizmor.sh/), and [actionlint](https://github.com/rhysd/actionlint) for workflow auditing.
- [Renovate minimumReleaseAge](https://docs.renovatebot.com/configuration-options/#minimumreleaseage) and [Renovate Preset Helpers](https://docs.renovatebot.com/presets-helpers/) for the 5-day cooldown and SHA-to-SemVer pinning.
- [Clojure Deps and CLI](https://clojure.org/reference/deps_and_cli), [Clojure changes.md (CLJ-2611)](https://github.com/clojure/clojure/blob/master/changes.md), [clj-kondo Linters](https://github.com/clj-kondo/clj-kondo/blob/master/doc/linters.md), [clj-kondo Hooks](https://github.com/clj-kondo/clj-kondo/blob/master/doc/hooks.md), [Babashka Book](https://book.babashka.org/), [rewrite-clj](https://github.com/clj-commons/rewrite-clj), and [Reitit](https://cljdoc.org/d/metosin/reitit/).
- [Trivy Filtering (.trivyignore.yaml)](https://trivy.dev/latest/docs/configuration/filtering/), [CycloneDX](https://cyclonedx.org/specification/overview/), [Distroless](https://github.com/GoogleContainerTools/distroless), [Hadolint](https://github.com/hadolint/hadolint), and [Reproducible Builds Timestamps](https://reproducible-builds.org/docs/timestamps/).
