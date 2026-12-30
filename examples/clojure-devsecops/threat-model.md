# Threat model for a day-one Clojure service

Every threat in this model maps to one runnable check in the repository. Unchecked threats stay visible as explicit residual risks.

Scope covers a single-service Clojure and Java Virtual Machine (JVM) application with a JSON or HTTP boundary, local storage, and a `deps.edn` supply chain, and you should update this file whenever you add a new external boundary, a new `deps.edn` alias, or a new authentication path.

## Trust boundaries

1. Untrusted input reaches the Clojure parser through HTTP request bodies, CLI standard input, or external files.
2. The JVM process crosses into the operating system and network via subprocess calls, listening sockets, and standard output pipes.
3. The supply chain enters the runtime classpath through Maven and Clojars JAR files resolved from `deps.edn`, plus GitHub Actions workflows.
4. Developer secrets risk leaking into the repository from local environment files, API tokens, and signing keys.

## STRIDE and ASVS L1/L2 mapped to executable checks

Still, prose alone cannot enforce a boundary. Each row below pairs one concrete failure mode with the exact script or linter that blocks it in local runs and CI.

| Threat ID | STRIDE | ASVS ref | Concrete failure mode | Executable check | Where it runs |
|---|---|---|---|---|---|
| TM-01 | Tampering / Elevation | V5.1, V5.5 | `clojure.core/read-string` or `eval` executes attacker-controlled forms | `.clj-kondo/config.edn` (`:discouraged-var` `:error`) + `scripts/sast_boundary_check.py` | `bb check:fast`, CI |
| TM-02 | Tampering | V5.3 | Shell command injection through `bash -c` string interpolation | `scripts/sast_boundary_check.py` (`shell-interp`) | `bb check:fast`, CI |
| TM-03 | Information Disclosure | V14.2 | Wildcard bind exposes a local-only service on every network interface | `scripts/sast_boundary_check.py` (`wildcard-bind`) | `bb check:fast`, CI |
| TM-04 | Information Disclosure | V2.10, V14.2 | Hardcoded API key or private key committed to source | `gitleaks dir src test scripts --no-banner` | `bb check:fast`, CI |
| TM-05 | Tampering / Supply Chain | V14.2 | Transitive Common Vulnerabilities and Exposures (CVE) passes unnoticed because `trivy fs` scans 0 targets on `deps.edn` | `scripts/sca_sbom_gate.py` (resolved classpath to CycloneDX SBOM, Trivy SARIF, and OSV; fails closed on 0 components) | `bb check:security`, CI and weekly schedule |
| TM-06 | Denial of Service | V5.1, V13.1 | Deeply nested JSON triggers `StackOverflowError` or unbounded memory growth | `scripts/hostile_boundary_gate.py` (`deep-json-nesting`) | `bb check:boundary`, CI |
| TM-07 | Repudiation / Integrity | V7.1 | `System/out` (`PrintStream`) swallows broken-pipe errors silently and exits 0 after truncated output | `scripts/sast_boundary_check.py` (`unchecked-stdout`) + `scripts/hostile_boundary_gate.py` (`closed-pipe-epipe`) | `bb check:fast`, `bb check:boundary`, CI |
| TM-08 | Tampering (HTTP) | V4.1, V13.2 | Undocumented route or broken Malli schema accepts invalid payloads or missing auth | OpenAPI + Schemathesis or OWASP ZAP baseline against the loopback interface | Nightly or pre-release (needs a live HTTP server) |

## Explicit residual risks and non-goals

We skip Java bytecode scanners such as SpotBugs and FindSecBugs on purpose, because empirical runs against Clojure ahead-of-time (AOT) uberjars produce compiler-generated noise with zero real security hits.

Sometimes a patched transitive JAR needs a compatibility flag, such as `-Dcom.google.protobuf.use_unsafe_pre22_gencode`, to keep binary decoding working. Document the trust boundary for every input that reaches that parser, and pin external binary inputs by SHA-256 digest.

Every `uses:` entry in `.github/workflows/ci.yml` is pinned to a 40-character commit SHA. Floating tags fail review.
