# Host-runtime and niche-ecosystem safety (headless overlay, alpha)

**Load when:** Thomas builds, reviews, or hardens services or spikes in Clojure (JVM), ClojureScript, Jank (native C++ on `LLVM`), Elixir (BEAM), or any niche language sitting on top of a larger host runtime.
**Status:** alpha v0.1. Grounded in JVM/Clojure host-runtime failure modes and industry security references.

## Why this playbook exists

Coding agents often write clean high-level Clojure or Elixir while forgetting the underlying host runtime, missing Java I/O, process-lifecycle, and cache-integrity bugs that require veteran JVM and Unix engineering discipline.

Working in a smaller language community can feel isolating compared to Node.js or Go. You do not have to work alone. Niche languages inherit the battle-tested tooling, threat models, and runtime discipline of their host ecosystems (JVM, Node/Bun, C++, and BEAM).

Like `w-engineering-design`, this playbook is a **headless overlay**. It owns host-runtime boundaries, I/O invariants, and supply-chain feedforward checks without dictating language idioms or architecture.

## Feedforward checklist: never forget the host runtime

### 1. JVM and Unix I/O traps

- Wrap `System.out` and `System.err` in a checked writer that calls `.checkError()` on flush and throws on failure. Java's `PrintStream` swallows `IOException` (`EPIPE`, `ENOSPC`, `EFBIG`) and exits `0` with truncated output.
- Check file identity (`dev`, `ino`, and `Files/isSameFile`) before opening any truncating output file. String path equality misses symlinks, hardlinks, and `/dev/fd/{0,1}`, and macOS `/dev/fd` behaves differently from Linux `/proc/self/fd`. Fail closed when stream identity cannot be confirmed.
- Set all Jackson `StreamReadConstraints` limits (`maxStringLength`, `maxNumberLength`, `maxNestingDepth`) together at the boundary and test above the 20,000,000-character string default.
- Never write artefacts or downloads directly to their final target path. Take an OS `FileChannel.lock` for concurrent builds, stage into a temp file in the same directory, check SHA-256 on downloads, and publish with `Files/move` (`ATOMIC_MOVE`, `REPLACE_EXISTING`).
- Refuse recursive delete on a user-supplied directory if it is a symlink or lacks an expected sentinel (such as `pyvenv.cfg`). Never kill a process by port alone; check `ppid` ancestry back to `$$` before signalling, and keep `System/exit` outside `try` blocks so `finally` cleanup always runs.
- Pass literal argument vectors to `babashka.process` or `ProcessBuilder` instead of shell-interpolated pipelines so spaces and apostrophes never break quoting, and check exit codes for every stage.
- Watch modern JVM production traps on JDK 21+: **virtual-thread pinning on `synchronized` blocks** (when mixing Clojure and Java libraries), container off-heap and `MaxRAMPercentage` cgroup limits, and Java deserialization gadgets on untrusted inputs.

### 2. Supply-chain and security tooling across niche ecosystems (empirically calibrated)

| Ecosystem | Static analysis | Dependency & SBOM scanning | Host runtime & real caveats |
| --- | --- | --- | --- |
| **Clojure (JVM)** | [`clj-kondo`](https://github.com/clj-kondo/clj-kondo) across `src`, `test`, `scripts`, and `dev/spikes`. Avoid [SpotBugs](https://spotbugs.github.io/) + [FindSecBugs](https://find-sec-bugs.github.io/) on Clojure AOT `.class` files: Clojure compiler bytecode patterns (`DLS` locals-clearing, `SnVI` `defrecord`) generate heavy false-positive noise with low security signal. | `trivy fs` and `osv-scanner` silently skip `deps.edn` (`0` files scanned). Resolve JARs via `clojure -Spath` and scan them with [`trivy rootfs`](https://trivy.dev/), plus [`osv-scanner`](https://github.com/google/osv-scanner) on any `pom.xml` or Python lockfiles. Prefer these over CPE-based [`nvd-clojure`](https://github.com/rm-hull/nvd-clojure) / [Dependency-Check](https://owasp.org/projects/dependency-check), which suffer heavy false-positive noise. | Transitive Java JARs frequently carry CVEs in common libraries (such as `protobuf-java`, Netty, Jackson, or Logback). Always assert scanned target count `> 0`. |
| **ClojureScript & modern JS** | `clj-kondo` plus JS bundler/runtime checks | `osv-scanner` or `trivy` on `package-lock.json` / `bun.lock` | [`shadow-cljs`](https://github.com/thheller/shadow-cljs) improves npm/Bun workflows, but `:advanced` dead-code elimination is still coupled to Google Closure Compiler on the JVM, externs inference still breaks on modern npm packages, and ecosystem momentum has shrunk. For server-driven HTML deltas without heavy client JS, evaluate [Datastar](https://data-star.dev/). |
| **Jank (native C++ on `LLVM`)** | `clj-kondo` plus Clang static analyzer and sanitizers (`ASan`, `UBSan`) | OS/C++ package SBOM via Trivy | Pre-1.0 alpha ([jank-lang.org](https://jank-lang.org/)) using Boehm conservative GC. Mixing conservative GC with C++ RAII and `LLVM` JIT macro-expansion debugging carries severe debugging and bus-factor costs that sanitizers do not cure. |
| **Elixir (BEAM)** | [`sobelow`](https://github.com/nccgroup/sobelow) (Phoenix security) | [`mix_audit`](https://github.com/mirego/mix_audit) and built-in [`mix hex.audit`](https://hex.hexdocs.pm/Mix.Tasks.Hex.Audit.html) | Real BEAM production traps: **atom table exhaustion** (`String.to_atom/1` crashes the VM at ~1M atoms because atoms are never GC'd), **NIFs** crashing or blocking dirty schedulers, **ETS** memory leaks, **EPMD** / Erlang distribution cookie exposure, and unsafe `:erlang.binary_to_term/2` without `:safe`. |

### 3. Boundary threat modelling (before calling a core project done)

Run a short Open Web Application Security Project (`OWASP`) [Threat Modeling](https://community.owasp.org/Threat_Modeling) pass using the six-category `STRIDE` checklist (`Spoofing`, `Tampering`, `Repudiation`, `Information Disclosure`, `Denial of Service`, `Elevation of Privilege`) on every trust boundary (command-line inputs and files, HTTP and Server-Sent Events endpoints, caches, child processes, and native or LLM bridges).

- Map each boundary to concrete controls from the Application Security Verification Standard ([`ASVS`](https://asvs.owasp.org/)) and Supply-chain Levels for Software Artifacts ([`SLSA`](https://slsa.dev/)).
- Turn every recurring review finding into a deterministic feedforward check (linter rule, pre-commit check, or boundary test) rather than another paragraph of prose.

## Do not

- Assume a niche language's small community means fewer vulnerabilities; transitive host libraries (Maven, npm, C++) carry the full supply-chain surface.
- Trust a green build without testing hostile boundaries (closed pipes, symlinks, apostrophe paths, concurrent builds, corrupted caches, oversized inputs).
- Mix threat-model speculation with verified findings; label every risk `observed`, `reported`, or `inferred`.

## How to grow this playbook

- Add a host-runtime trap only when backed by a real postmortem or a checked persistent source page.
- Pair with [spike and experimentation](spike-and-experimentation.md) when testing performance optimisations so security and I/O guards remain active guardrails.
