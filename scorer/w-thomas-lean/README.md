# w-thomas-lean

So this repository holds the Lean 4 specification and compiled native scorer (`w-thomas-score`) for the `w-thomas` writing skill (`2.1.1rc1`). Every module in `WThomas/` is pure, total, and free of floating-point math. No `sorry`, custom axiom, `partial` definition, or `Float` type appears in the library.

## Module layout

| Module | Responsibility |
|---|---|
| `WThomas/Core.lean` | Core types (`Reader`, `Verdict`, `ExitCode`, `CheckResult`), `ExactMath` (exact rational binomial tails and sentence-length coefficient of variation (CV)), `isClauseDense`, and 9 core theorems |
| `WThomas/Spec.lean` | Step 0 `ReaderCard`, §5 `InformalityGate`, §7 17-row `voiceWinsTable`, rule registry (`H1` to `H19`, `AS1` to `AS45`, `L1` to `L8`), and 3 spec theorems |
| `WThomas/DocCheck.lean` | Semantic `--check-docs` verifier for `SKILL.md` and `references/anti-slop.md` |
| `WThomas/Scan.lean` | Unicode-aware `Array Char` scanner combinators |
| `WThomas/Tokenizer.lean` | `nonProse`, `units`, `prose`, `diagramIssues`, `undefinedAcronyms`, and `bareNumbers` |
| `WThomas/Baseline.lean` | Baseline, register (§5), Hohpe (§6.1), diagram, referent, and two-stage `AS13` checks |
| `WThomas/Slop.lean` | 41-rule anti-slop rule set (`AS1` to `AS45`) |
| `Main.lean` | CLI boundary (`--reader`, `--known-terms`, `--check-docs`, `--help`, `--version`) |

## Machine-checked theorems

All 12 theorems compile with standard Lean axioms only:

1. `WThomas.warn_never_fails`
2. `WThomas.skip_soundness_reader_a`
3. `WThomas.skip_soundness_non_prose`
4. `WThomas.soft_demotion_never_fails`
5. `WThomas.soft_demotion_monotone`
6. `WThomas.binomial_tail_monotone`
7. `WThomas.cv_exact_equiv`
8. `WThomas.cvAtLeastTwoFifths_iff`
9. `WThomas.clause_dense_implies_long`
10. `WThomas.Spec.register_monotonicity`
11. `WThomas.Spec.forbidsFormalViolations_sound`
12. `WThomas.Spec.voice_wins_consistent`

## Fresh-machine install

Install `elan` via `mise` first, falling back to Homebrew when `mise` does not provide it:

```sh
mise use -g elan || brew install elan-init
```

## Build and verify

Run four commands from the repository root:

```sh
lake build
.lake/build/bin/w-thomas-score --version
.lake/build/bin/w-thomas-score --check-docs "$HOME/repos/thomas-workspace/skills/w-thomas"
python3 -I "$HOME/repos/thomas-workspace/skills/w-thomas/evals/test_score.py"
```

Zero build warnings are expected. The compiled binary lives at `.lake/build/bin/w-thomas-score`.
