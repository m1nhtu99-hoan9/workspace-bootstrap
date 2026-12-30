# Context and signal contract

Read this when shaping an analysis, prototype or experiment. It holds the quality floor and the source-specific
limits of engineering signals.

## The quality floor

This is the short form of `quality-bar.md`. Read it every time. Open `quality-bar.md` only for an
accessibility or user-needs audit, and then only the section you need. Both borrow the public Government Design
Principles (https://www.gov.uk/guidance/government-design-principles), not GOV.UK's look.

1. **Know who it is for and what they are trying to get done.** Write the need from the user's side and check it
   with the real person. Until then it is a hypothesis.
2. **Simple to use, not only simple to look at.** The system absorbs complexity; the surface says what happened
   and what is needed next, with the technical detail one click away.
3. **Nobody is shut out.** WCAG 2.2 AA is a floor. Automated tools find a minority of problems, so also test by
   keyboard, at 200% zoom and, when possible, with a screen reader.
4. **Show your evidence.** Every claim that something works has a test, a measurement or a screenshot behind it.
   Unchecked means `not run`.
5. **Ship small, look at what happens, change it.** Delete what does not work.
6. **Consistent, not uniform.** The same action keeps the same name through a flow.
7. **Open about what is still wrong.** Every deliverable lists its known gaps.

For a personal engineering tool, the floor becomes: what changed, what needs investigation, why it may matter,
what evidence would disprove the interpretation, and what small change to try next. Do not turn a tool into an
endless feed of activity.

## Signal interpretation and failure modes

| Source | Good question | Required provenance | Do not infer |
|---|---|---|---|
| Git history | Which changed paths are hotspots or often change together? | Repository, branch, commit window, path filters, merge/squash policy | A person is productive or unproductive |
| CI | Where do runs fail or repeat after a change? | Job, commit SHA, result, retry count, period, distinct attempts | A single failure was caused by that commit |
| Local guard | Which check catches a mistake before CI? | Version, command, input scope, exit status, platform, whether logs are retained | An absent log means a pass |
| Agent run | Which tasks needed human correction, and under which instruction version? | Task, prompt/instruction revision, tool trace, human verdict, outcome | Tokens/time saved without a measured baseline |
| Wiki or agent file | Which instructions are repeatedly needed or misunderstood? | Page/file revision, use context, observed question or failure | Page views equal comprehension |

Use a join key only when two sources refer to the same run, commit, task, or change. Preserve event IDs to let the user inspect raw records. Record late events and missing data. Prefer local aggregation and least data needed; client text, secrets and personal activity should not become chart labels or exported examples.

If a repeated guard failure is all you have, say it is a candidate. Check whether that guard is also noisy before encoding a new instruction. A new signal collector should answer a named question that existing logs cannot answer; specify its cost, owner, retention and deletion before proposing implementation.

Visual tokens live in `tokens.md`; the look belongs to whichever skill owns that layer (`composition.md`).
