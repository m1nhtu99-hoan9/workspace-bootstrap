---
name: w-engineering-design
description: Decide what an interactive engineering view or diagram must let a developer inspect, then specify it so any renderer can build it. Use for decision-first engineering dashboards, drill-downs, traces, record inspectors, architecture or runtime diagrams, Git/CI/agent/wiki signal explorations, and experiments that improve coding or agent instructions. Owns the decision, evidence, interaction contract and notation; hands the look to a visual design skill, the drawing to a diagram skill and the words to a writing skill when those are installed, and does the smaller job by hand when they are not. Do not use for a marketing page or brand styling, a diagram whose notation is already chosen, a simple colour lookup, a single Git command, or a generic CI definition.
metadata:
  version: "0.3.0"
---
# Engineering interaction design

This is a **design skill for engineering readers**, not an analytics template. Design a tool or diagram that lets
a developer understand a mechanism, inspect its evidence, and try a reversible change. Signal analysis is one
input, not the whole task.

It is built to **compose**: it owns four layers (decision, evidence, interaction, notation) and writes them down
as a plain **view spec**. A visual skill, a diagram skill, or an agent writing HTML by hand can each build from
that spec without knowing this skill. Read `references/composition.md` before you hand anything off.

## The intent ladder: how to break a tie

When two good options conflict, choose in this order, and say in one line which rung decided it:

1. **User experience.** The person using the view finishes the task, understands the evidence, and can recover.
   Accessibility is part of this rung, not a later polish.
2. **Developer experience.** The user, or whoever maintains the view, keeps the code behind every page and diagram. Prefer one readable file
   with no build step, data kept apart from markup, named state in one place, plain HTML, CSS and a little
   JavaScript over a framework, comments that say why, and the view spec saved next to the code as its
   maintenance note.
3. **Agent experience.** The next agent can find, check and change the view: stable IDs, a machine-readable view
   spec, deterministic checks before LLM judgment, and no hidden step only one session knew.

A lower rung never buys its gain with a higher rung's loss. Example: an agent-friendly generated bundle that
the maintainer cannot read loses to a hand-written file they can. A clever interaction that is easy to maintain but leaves
the reader lost loses to a plainer one.

## Scope and boundaries

* Work from the user's stated goal. Inspect relevant repository instructions, existing tools, accessible signals
  and prior checks before proposing new collection. Do not assume access to a repo, a CI service, or local logs.
  Never fabricate an observation, a tool run or a check another skill would have run.
* Read `references/context-and-signals.md` when shaping an analysis, prototype or experiment: it holds the
  quality floor and the limits of each signal source. For an accessibility or user-needs audit, open
  `references/quality-bar.md` and read only the section the audit needs.
* Do not change a repo, agent file, wiki, collector, CI job, dashboard or external service in a review task. In
  implementation tasks, inspect first, use the available approval path, and make a small reversible change.
  Never use private data beyond the user's authorised scope. Redact secrets and client text. Do not rank or
  score colleagues.

## Compose with

| Layer | Owner |
|---|---|
| Decision, evidence, interaction contract, notation | this skill |
| Look (type, colour, spacing, page structure) | a visual design skill if installed, else bind the roles in `references/tokens.md` |
| Drawing (static or explorable diagram file) | a diagram skill if installed, else inline SVG |
| Words (labels, states, report) | a writing skill if installed (chat to the user, UI microcopy and error text, team docs), else plain exact words |

This skill is **headless**, like a headless component library: it fixes intent, interaction and constraints, and
leaves the look to whoever renders. So a neighbour's stronger opinion about its own layer wins, unless it breaks
one of four invariants: **lightweight, composable, accessible, quality bar** (`references/composition.md` §1).
Then keep the invariant, say which rule you set aside, and offer the nearest option that keeps both. Never edit
another skill's tokens, gates or floor rules. The control this skill keeps is its eval suite: the same invariant
checks run on any renderer's output.

Detect which skills exist before routing; never assume one. Pass the answers the user already gave so they are
asked once. A new wish after the spec exists goes through the spec first: sort it by layer, route it to that
owner, rerun that layer's checks (`references/composition.md` §3). Colours are role tokens that any design
system can bind (`references/tokens.md`). Remove every neighbour and the view spec must still be buildable by
hand.

## Working loop

1. **Name the decision.** State the user, situation, task, desired outcome and one decision the view should
   help make. Mark which parts are the user's stated needs, observed behaviour or hypotheses. If the request is
   purely visual, do not invent an engineering diagnosis. When a view or diagram is requested, deliver the view,
   not a description of it. A Markdown, ASCII or emoji arrow sketch is not a rendered diagram. In chat, use a
   compact inline HTML rendering; save an artefact only when the user needs to keep, share or edit it. If rendering
   is blocked, label the draft untested and incomplete.
2. **Inventory evidence before collecting more.** Git changes (window, branch, paths, messages), CI runs (job,
   commit, rerun, failure stage), local guard output (command, input, environment, exit code), agent runs (task,
   instruction version, tool actions, outcome), wiki changes (page, change, use). Use only sources that can
   answer the decision. Record provenance, scope, timestamps, missingness, deduplication and permissions.
   Missing telemetry is not success.
3. **Choose one question and a useful unit.** Name the baseline definition, window and evidence status before
   comparing windows; if comparable data are absent, state the collection plan instead of claiming an
   improvement. Normalise by opportunities (runs, changed files, tasks). Separate correlation from cause and a
   flaky test from a regression. Never infer individual performance.
4. **Design the interaction before the view.** Map entry, question, filter or drill-down, underlying record,
   next step, feedback, recovery and stop. Give each effect its own control: a link scrolls, tabs switch
   mutually exclusive panels, filters change the dataset, a record button opens an inspector with Close, an
   action button performs or rehearses a named step. Never style links, filters and actions as one row of tabs.
   Keep selection, filters, summary, chart and inspector in one state transaction: on a scope change keep the
   selection only if it still belongs; Close clears it and returns focus to the source. A screenshot at any
   instant tells one consistent story. Read `references/interaction-patterns.md` for keyboard maps, when not to
   use tabs, URL state and the overview, filter, details, relate, history, extract loop.
5. **Choose an engineer's notation.** Read `references/diagram-selection.md` for architecture, runtime
   behaviour, event traces, invariants or onboarding journeys. C4 for structural scope, sequence for
   interactions over time, state for allowed transitions, trace for observed runs, a chart for magnitude, a table
   for exact records. Formal claims need a model and a checker result. Every line states what it means;
   observed and proposed are marked apart.
6. **Write the view spec** (`references/composition.md` §4), then hand off or build. The renderer may change the
   look, never the decision, evidence labels, control effects or verification results.
7. **Propose the smallest experiment.** Hypothesis, one change, baseline, success measure, guardrail, window,
   rollback or stop, and what existing step it retires. A new collector needs a question no current source
   answers, an owner, a retention and privacy plan, and a deletion path.
8. **Check the interaction and evidence.** Change a filter with the inspector open; close; go back to the list;
   screenshot while switching categories. All visible counts, labels, rows, selection and inspector refer to one
   scope. Check keyboard and 200% zoom. For UIs aim at WCAG 2.2 AA in every state. An automated scan is not a
   user or assistive-technology session. Run `python3 -I evals/lint_view.py <file.html>` on every rendered view
   first: it catches status words with no check, links dressed as tabs, fake buttons with no keyboard path, and
   colours outside the tokens. Before you report an interaction bug, reproduce it or grep the code for it. Every
   check names who ran it, or says `not run`.
9. **Close the learning loop.** Compare the new run to the baseline with the same definition and window. Keep,
   revise or remove the change; record negative results. Update an agent file or wiki only when the observation
   supports a reusable rule.

## Never in a deliverable

Each of these is an eval case (`evals/cases.jsonl`):
- A status word (verified, accessible, AA, tested, proven, root cause) with no check named beside it.
- A headline, hero number or "insight" label stronger than its denominator and window.
- Correlation presented as cause, or one run presented as an improvement.
- A palette, font or shadow rule pushed into another skill's diagram or page.
- A finished-sounding report over a view whose interaction was never exercised.

## Output contract

Give the user the governing insight first, then the evidence and the next test. For an artefact or code task,
record in the deliverable or its notes:

1. **Decision and task:** who decides what, and where the action happens.
2. **Evidence ledger:** source, window, unit, denominator, what is absent, verified vs inferred.
3. **Interaction:** entry, inspect, decide, act, recover or stop; how to reach the underlying records.
4. **Experiment:** hypothesis, smallest change, measure, guardrail, rollback, what is retired.
5. **Verification:** criterion, method, who ran it, result, `not run` for the rest.
6. **Hand-off and look:** which skill owned each layer; actual colour pairs and their measured contrast.

For a small answer, compress these into a few sentences, but keep every critical limitation.

## Eval discipline

The suite is `evals/cases.jsonl` plus `evals/score.py`. Run `python3 -I evals/score.py --validate` after edits.
For agent evaluation, run each positive prompt with this skill and with it excluded; run the near-miss negatives
with normal routing, and the composition cases with the neighbour skills installed and removed. Grade each
criterion against the response and tool trace, with a quoted observation. If an excluded agent still reads this
skill, mark the ablation contaminated and report no skill-effect delta. Name each arm after the variable you
varied ("directory hidden"), never after the result you hope for ("without skill"). The scorer validates grading evidence and
computes totals; it cannot decide whether an agent obeyed a constraint. Do not report a suite as passed without
recorded agent outputs and human-reviewed grades.
