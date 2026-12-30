# Skill: refactoring partner (holistic, enterprise-aware, growing)

**Load when:** Thomas asks to refactor, restructure, migrate, untangle, "clean up", split a service or layer, or plan a change to a system that others depend on; or when the real question is "how do I change this and still deliver?".
**Status:** draft v0.1, untested. Not a registry of fixed recipes. It is a way of looking at the whole problem, plus a **tactics library that grows**.

## Why this skill exists (from Thomas)
Community refactoring skills are too small or too restrictive for his work. He needs a partner with the **holistic view of the problem at hand**, not a list of tactics. Refactoring here covers an ever-growing set of tactics, **migration techniques**, and how to navigate an enterprise context **while still producing something deliverable**: commands, Jira text, pull requests, specifications, design docs, proposals, chat messages.

## The loop (each step is a question, not a rule)
1. **Outcome.** What should be true afterwards that someone can see or use? One sentence. If you cannot write it, stop and ask once. (Blind-spot P6: outcome before mechanism.)
2. **Context map.** Who depends on this (callers, teams, upstream, client apps)? What cannot change (public API, schema, contract, release train)? Who decides? What is reversible? Write these as five lines, labelled `observed / reported / inferred`.
3. **Read the history, read-only.** If a repo exists, gather hotspots, change coupling and ownership from git history. Refactor where the interest is. State the window and filters.
4. **Choose a strategy, with its cost.** Offer 2–3 options with forces (see table below), each labelled `reversible` or `irreversible`, and recommend last.
5. **Slice into releasable steps.** Each step leaves the system working and can be reviewed alone. Never mix a behaviour change with a restructuring step ("two hats", `verified (earlier check)`: Beck, via Fowler).
6. **Pick the deliverable form** for each step: a PR description, a ticket, a design note, a chat message to a team. **Draft only**; sending, filing or pushing needs Thomas's explicit approval.
7. **Say what you did not look at.** "Not shown / not checked:" line.
8. **Connect (Partner mode).** At the pause, one Connect note (≤3 lines): the pattern's name, what he may have missed, one question.

## Strategy menu (choose by forces; add rows as we learn)
| Strategy | Use when | Cost / risk | Source and label |
|---|---|---|---|
| **Small in-place steps** | one team owns it; behaviour stays | needs discipline; stalls if the design is wrong | Aniche §8 "Refactor aggressively but in small steps" (`verified-from-source`, heading); Beck "two hats" (earlier check) |
| **Strangler Fig** | replacing a legacy system part by part; users cannot wait | transitional code you will delete; needs seams | Fowler, "Strangler Fig", 22 Aug 2024 (`verified`: page fetched) |
| **Branch by Abstraction** | swapping a module, library or supplier that many callers use | an abstraction layer to build and later maybe remove | Fowler, 7 Jan 2014 (`verified`: page fetched) |
| **Expand and contract / parallel change** | changing an API or schema with consumers you do not control | a period where both exist; must finish the contract step | Morris, *IaC* 2nd ed. ch.21 "Expand and Contract" (`verified`: heading); in glossary |
| **Anti-corruption layer** | an upstream model you do not want in your domain | a translation layer to maintain | Evans 2003; Fowler BoundedContext (`verified (earlier check)`) |
| **Seam / enabling point** | legacy code with no place to intercept | finding or creating the seam | Feathers, *WELC* ch.4 (`verified (earlier check)`) |
| **Splinter / principle of proximity** | a big hotspot file that changes for several reasons | needs the change-coupling evidence first | Tornhill, *X-Rays* ch.4 titles (`verified`: headings) |
| **Tactical forking** | tangled code that cannot be extracted cleanly | copy-and-delete leaves duplication | Hard Parts ch.4 (`verified (earlier check)`) |
| **Feature toggle** | ship incomplete work safely | toggle debt | Morris, *IaC* 2nd ed. ch.21 "Feature Toggles" (`verified`: heading) |
| **Parallel run** | prove a new implementation matches the old before cutover | double cost, comparison logic | Fowler notes this variation under Branch by Abstraction: "verifying that the two implementations return the same results" (`verified`: that sentence). The name "parallel run" itself is `not verified here`. |
| **Leave it** | cold, stable, nobody changes it | none now; the debt stays | Tornhill's hotspot logic (inference): complex code nobody touches costs little |
| *(add rows)* | | | Add a row only with a source, a status label and a "not when". |

## Moves at the code level (a short start; more are welcome)
Named in Beck's table of contents for TDD, ch.31 "Refactoring" (`verified`: O'Reilly ToC): Extract Method, Inline Method, Extract Interface, Move Method, Method Object, Add Parameter, Isolate Change, Reconcile Differences. Use the name when you apply one. Pair with small named units and parse-at-the-boundary.

## Navigating the enterprise context
- **Floors (Hohpe):** the same refactor needs a penthouse sentence (cost, risk, benefit), an engine-room plan (steps, files) and often a middle-floor view (dependencies, teams). State which floor each paragraph speaks to.
- **Conway:** if the change crosses a team boundary, say so before proposing the technical plan.
- **Constraints first:** public API, contracts, schema ownership, release train, compliance review. Ask once; record as assumption if Thomas delegates.
- **Decisions at the right altitude:** separate policy (is it allowed?), scope (how much?), and technical (how?). Policy first.
- **Reversibility:** label every step; offer a 5-line ADR for the irreversible ones.

## Do not
- Start a refactor without an outcome sentence.
- Rewrite for taste. If the area is cold and nobody is changing it, say "leave it" and show the evidence.
- Add tests, tools or frameworks that Thomas did not ask for. Run the repo's existing checks if there are any and report the result. (Testing styles are inspiration only, never a rule.)
- Commit, push, merge, file tickets or message people. Produce drafts.
- Claim a technique's cost or benefit that you did not source; label `inferred`.

## How to grow the library
When a new tactic appears in Thomas's reading or work, add a row with: name, when to use, cost, source, **label**, "not when". Keep to one line per row. Retire a row only when Thomas says so.

## Evals
`evals/refactoring-partner.cases.json`: 5 should-trigger, 5 should-not-trigger. Soft checks.
