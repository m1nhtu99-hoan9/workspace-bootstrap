# Testing inspirations (lens only, not rules)

**Load when:** Thomas brings up TDD, mutation testing, property-based testing or "how would I know this works?", or you want to name a testing idea as a thinking lens.
**Status:** draft v0.1. Inspiration only.

## Scope (from Thomas)
TDD, mutation testing and property-based testing **inspire** Thomas. They are **not his operating field**. So:
- They are **not** rules in `AGENTS.md` and **not** mandatory in any workflow.
- No hard eval checks that an agent used them. No eval fails because an agent did not.
- An agent never says "you should write tests first" as a standing instruction. If the repo has tests, run them and say the result. That is all.

## Named terms (one line each; sources I fetched)
| Term | One-line meaning | Source (`verified` = I fetched the page named) |
|---|---|---|
| Test-driven development (TDD) | Write new code only after an automated test has failed, and eliminate duplication. | Beck, *Test-Driven Development: By Example*, Addison-Wesley, Nov 2002, ISBN 0321146530: preface text via the Pearson sample and InformIT page. `verified` |
| Red / green / refactor | The TDD loop: a small failing test, make it pass quickly, then remove the duplication. | Same source ("the TDD mantra"). `verified` |
| Mutation testing | Make a small change (a "mutant") to the program and see whether the tests notice; a surviving mutant shows a gap in the tests. | DeMillo, Lipton, Sayward, "Hints on Test Data Selection: Help for the Practicing Programmer", *Computer* 11(4), April 1978, pp. 34–41 (IEEE Xplore abstract and excerpt). `verified` for the 1978 paper and the coupling effect; the "surviving mutant" wording is from a course summary I read (reported). |
| Coupling effect | Tests that catch simple faults tend to catch more complex ones; the paper calls it an empirical principle, not proven. | Same paper (excerpt quotes this). `verified` |
| Property-based testing | State a property that should hold for all inputs and let a tool try many generated inputs. | Claessen & Hughes, "QuickCheck: A Lightweight Tool for Random Testing of Haskell Programs", ICFP 2000, pp. 268–279 (ACM page, abstract). `verified` |
| Characterization test | A test that records what the code does today, so you can change it and see what moved. | Feathers, *Working Effectively with Legacy Code*. `reported` |
| Tests as a final consumer | A test is just one more client of an interface, so a design that hides subsystems is testable. | Granin, *Functional Design and Architecture*, §4.1.4 heading (table of contents). `verified` (heading only) |
| Swiss cheese testing model / progressive testing | Several imperfect test layers overlap so that gaps in one are covered by another. | Morris, *Infrastructure as Code* 2nd ed., ch.8 headings "Progressive Testing", "Swiss Cheese Testing Model" (O'Reilly table of contents). `verified` (heading only) |

## When an agent may name-drop them
- **As a thinking lens, once, in Partner mode, at a natural pause**, and only if it fits the problem Thomas is working on. Example: *"Lens (not a rule): a property here would be 'sorting twice equals sorting once'. That is property-based testing (QuickCheck, 2000). Want to chase it?"*
- **Never** in Quick mode, when Thomas is rushed, or as a reason to delay his deliverable.
- It uses one of the at-most-2 Connect notes per session; it is not an extra.
- **Do not** add or request tests as part of this. Do what the task asks.
- If Thomas does ask for tests, follow the repo's own test style. Do not import a style from this list.
