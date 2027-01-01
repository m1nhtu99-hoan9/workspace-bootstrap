# Spike and experimentation partner (headless overlay, alpha)

**Load when:** Thomas runs an engineering spike, performance benchmark, library bakeoff, architecture trade-off experiment, or a learning-from-ground-zero exploration (for example Clojure, HashiCorp Configuration Language (HCL), or AWS).
**Status:** alpha v0.3. Dogfooding live via `AGENTS.md`.

## Why this playbook exists

Coding agents fail spikes in two opposite ways. When they rush, they leave broken scripts, stale caches, or passive benchmarks that corrupt the decision. When they optimise only the final number, they strip out the read-eval-print loop (REPL) exploration, mental models, and hands-on fun that help Thomas grow as an engineer.

Like `w-engineering-design`, this playbook is a **headless overlay**. It owns the experimental contract (mode, decision, validity, limiters, and promotion) and hands execution mechanics to neighbour skills (`poteto-mode`, language tools, and `w-thomas`) without dictating their internals.

## Compose with (never dictate neighbours)

| Layer | Owner |
| --- | --- |
| Mode, decision, pre-registration, validity guards, promotion rule | this playbook |
| Execution loop (`Prototype`, `Perf issue`, `Hillclimb`, `Eval`) | `poteto-mode` (`pstack`) if active, else follow the loop below |
| Runtime, profiler, and security tools (Clojure/JFR/Criterium/Malli, Python/DuckDB, Terraform/HCL) | the repository's own stack and conventions |
| Diagrams and interactive views | `w-engineering-design` (and any visual or diagram renderer) |
| Human-facing write-up (experiment doc, ADR, PR body) | `w-thomas` |

A neighbour skill keeps full control of its own layer unless it breaks one of four **invariants**:

1. **Name the mode before code:** state whether the spike is learning, exploratory, or decision-driving before writing a line.
2. **Active observation:** no performance or correctness claim stands on a passive run without checking errors, work done, and the limiter.
3. **Reproducible instrument:** any spike whose numbers enter an ADR runs cold from repository-relative inputs with content-addressed caches and explicit cleanup.
4. **Protect the learning space:** when Thomas is learning a stack or exploring data characteristics, keep the process legible and hands-on rather than hiding everything behind an opaque optimised output.

## Three spike modes (pick one before writing a line)

| Mode | Purpose | Speed vs rigour | Exit artefact |
| --- | --- | --- | --- |
| **Learning spike** | Build intuition from ground zero (new language, cloud primitive, or data shape via REPL) | Intuition first; small runnable steps Thomas can poke at and internalise | Working scratch examples + short mental-model notes |
| **Exploratory spike** | Map an unknown design space or compare 2–3 competing shapes cheaply | Speed first (`poteto-mode` `Prototype`); code quality does not matter | A direction choice + labelled throwaway scratch path |
| **Decision-driving experiment** | Produce numbers or parity proofs that back an ADR, budget, or technology choice | Scientific rigor first; pre-registered and reproducible | A runnable spike folder + experiment record with decision rule, spread, and limiter |

Never upgrade a learning or exploratory spike's numbers into an ADR without re-running it under decision-driving rules.

## The Learning Spike loop (autonomy without killing the fun)

Use this loop when Thomas is learning a stack from ground zero (such as Terraform HCL, AWS networking, or Clojure data idioms) or exploring a dataset to discover domain reality:

- Isolate one concept per scratch probe in `$TMPDIR` or an interactive console (`terraform console`, Clojure REPL) without silently refactoring Thomas's main lab files.
- Run **Predict, Run, Diff**: ask Thomas for a one-line prediction of the output, plan diff, or `ForceNew` count before running the probe, then compare observed against expected.
- Run **Break-to-learn probes**: intentionally break one assumption (reorder an availability zone, pass an invalid subnet block, feed skewed city traffic) and read the raw failure together instead of auto-healing it.
- Keep **Hammock time** before code: pause to name the real problem and constraints before typing, and keep probes offline (`mock_provider`, local fixtures) until Thomas approves cloud cost or identity-and-access exposure.

## The Decision-Driving Experiment loop

1. **Pre-register the decision.** Write five lines before coding: the question, Version A (baseline) versus Version B (candidate), the **primary metric** (practical significance threshold, `PS`, or Overall Evaluation Criterion), the **guardrail metrics** (memory footprint, tail latency, or schema fidelity), and what result would falsify the hypothesis.
2. **Name the confounders up front.** List external factors that could skew A versus B: time, cache warmth, just-in-time (JIT) warmup, idle-host bias, extra refactors bundled into B, or stale artefacts. Control them by alternating runs (A, B, A, B), content-addressing caches by input and config digest, and keeping A and B on identical tuning settings.
3. **Build an inspectable instrument.** Never auto-run on file load; expose `-main` or CLI flags with a fast `--fixtures-only` smoke path. Resolve paths relative to the repository, materialise temporary slices on demand, and clean up in `finally`. Assert output byte parity (SHA-256) and error counts on every trial. Buffer measurement samples in memory before writing to disk so observer I/O does not perturb timing. Bind spawned servers to loopback only and track process ancestry (`ppid` to `$$`) for cleanup.
4. **Run actively, not passively.** Observe the system during steady state using profilers or counters (`Errors`, `Saturation`, `Utilization`) to identify the real limiter ("why not double?"). Apply Twyman's Law: treat any surprisingly huge speedup as a likely measurement bug until verified. Check Sample Ratio Mismatch when splitting traffic, and verify Gregg's six sanity questions: *Why not double? Was it tuned? Did it break limits? Did it error? Does it reproduce? Does it matter? Did it even happen?*
5. **Report the distribution and test significance, not just the mean.** Use even trial counts for balanced `(A, B)` / `(B, A)` alternation, and report median, tail percentiles (p95 and p99), run count, range, and a bootstrap confidence interval or Mann-Whitney U test before claiming a real difference. Return a non-zero exit code when any contract guardrail fails. Keep raw zero counts visible (never clamp denominators to `1` before printing). Separate `observed` results from `reported` prior runs and `inferred` explanations.
6. **Account for actual host physics (not just JVM warmup).** On CPython and Apple Silicon, CPU core migration (P-cores versus E-cores), thermal throttling, and cyclic garbage collection (`gc.disable()` during micro-loops) dominate variance more than JIT warmup. Match the runtime's real physics instead of copying JVM boilerplate onto Python.
7. **Close the loop (promote or retire).** Link the experiment record to the ADR it informs, or mark the exploratory spike for deletion. When a spike's command appears in a reproduction guide, run that exact command before finishing.

## Experimental vocabulary (persistent sources)

| Term | One-line meaning | Persistent source |
| --- | --- | --- |
| **Version A / Version B & experimental optimisation** | Existing baseline (A) versus proposed change (B), extending from A/B tests to multi-armed bandits, response surface methodology, and Bayesian optimisation. | Sweet, [*Experimentation for Engineers*](https://www.manning.com/books/experimentation-for-engineers) (Manning, 2023), Ch. 1–6 |
| **Practical significance (`PS`) vs statistical significance (`z`)** | `PS` is the smallest improvement worth acting on; `z` checks that the delta exceeds random noise. | Sweet ([Manning](https://www.manning.com/books/experimentation-for-engineers)), Ch. 2 |
| **Guardrail metrics, confounder bias & peeking** | Guardrails catch regressions early; bundling extra changes tests "B + confounder"; stopping early when `z` crosses threshold inflates false positives. | Sweet ([Manning](https://www.manning.com/books/experimentation-for-engineers)), Ch. 2, 7–8 |
| **Twyman's Law, OEC & Sample Ratio Mismatch (SRM)** | "Any figure that looks interesting or different is usually wrong"; Overall Evaluation Criterion (OEC) captures long-term value; SRM flags broken traffic splits before analysis. | Kohavi, Tang, Xu, [*Trustworthy Online Controlled Experiments*](https://experimentguide.com/) (Cambridge, 2020) |
| **Coordinated omission & HdrHistogram** | Closed-loop load tools wait for stalled replies and hide tail pauses; open-loop intervals and HdrHistogram record true tail latency. | Tene, [HdrHistogram](https://github.com/HdrHistogram/HdrHistogram); Enberg, [*Latency*](https://www.manning.com/books/latency) (Manning, 2025), Ch. 2 |
| **eCDF, Little's Law & Amdahl's Law** | Empirical cumulative distribution function (eCDF) shows full latency shape; Little's and Amdahl's laws bound concurrency and serial speedups. | Enberg ([Manning](https://www.manning.com/books/latency)), Ch. 2 |
| **Observer perturbation** | Writing samples or heavy tracing during measurement skews latency; buffer in memory and flush after. | Enberg ([Manning](https://www.manning.com/books/latency)), Ch. 2; Gregg, Ch. 13 |
| **Active vs passive & casual benchmarking** | Active benchmarking profiles steady state during the run; casual benchmarking "benchmarks A, measures B, and concludes C." | Gregg, [*Systems Performance*, 2nd ed.](https://www.informit.com/store/systems-performance-enterprise-and-the-cloud-9780136820154) ([author page](https://www.brendangregg.com/systems-performance-2nd-edition-book.html)), Ch. 12 |
| **USE method** | For every resource, check `Errors` first, then `Saturation`, then `Utilization`. | Gregg ([2nd ed.](https://www.brendangregg.com/systems-performance-2nd-edition-book.html)), Ch. 2 & Ch. 12 |
| **JVM microbenchmark & runtime physics** | Dead-code elimination, constant folding, allocation rates, warmup, and safepoints invalidate naive JVM loops; use JMH or Criterium. | Shipilëv, [*JVM Anatomy Quarks*](https://shipilev.net/jvm/anatomy-quarks/); [OpenJDK JMH](https://openjdk.org/projects/code-tools/jmh/); [Criterium](https://github.com/hugoduncan/criterium) |
| **Fault-injection & invariant testing** | Test distributed or stateful assumptions by injecting real faults and checking history invariants, not just happy-path unit tests. | Kingsbury, [Jepsen](https://jepsen.io/) |
| **Curiosity-driven tiny experiments** | Short, concrete probes that make invisible OS or network behaviour observable build lasting intuition faster than passive reading. | Evans, [jvns.ca](https://jvns.ca/) |

## Balancing dual axes (performance vs enterprise data contracts)

- Pair performance with contract guardrails by treating speed or memory and contract fidelity (SHA-256 byte parity, schema validation pass rate) as paired metrics. Do not strip validation from Version B while leaving it in Version A unless measuring that exact boundary cost is the stated question.
- Keep real data skew in fixtures: real enterprise workloads concentrate heavily (for example, most orders clustering in one or two major cities). Keep skew, duplicates, effective dates, and Unicode in spike fixtures so microbenchmarks do not win on toy inputs.
- Pair this playbook with [host-runtime and niche-ecosystem safety](host-runtime-and-niche-ecosystem-safety.md) whenever a spike touches JVM I/O, child processes, caches, or native boundaries.

## Do not

- Report a speedup without naming the limiter, the run count, and the spread.
- Compare an untuned default against a tuned candidate and claim the winner is the technology rather than the configuration.
- Leave a decision-driving spike dependent on machine-local paths, unverified caches, or undocumented CLI aliases.
- Force full decision-driving ceremony onto a 15-minute exploratory or learning spike.
- Turn a learning session into silent auto-optimisation that leaves Thomas with working output and zero new intuition.

## How to grow this playbook

- Add a failure mode or domain term only when backed by a real project postmortem or a checked persistent source page.
- Planned additions: AI-engineering-at-scale experimentation patterns (eval harnesses and non-deterministic agent spikes) once primary sources are checked.
