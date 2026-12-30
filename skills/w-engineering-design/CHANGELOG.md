# Changelog

All notable changes to the w-engineering-design skill are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the skill uses [Semantic Versioning](https://semver.org/).

## [0.3.0] - 2026-10-23

The skill is now explicitly **headless**: it fixes intent, interaction and constraints, and lets more opinionated
skills decide their own layers. Their opinions win unless they break one of four invariants (lightweight,
composable, accessible, quality bar). So the one thing this skill must control tightly is its eval suite, and the
suite now checks those invariants on any renderer's output. Every change below came from a dry run of a real
request ("use hallmark and this skill together; make the gradients creative") traced through the skill texts.

### Added
- **Invariant tie-break** (SKILL.md "Compose with", `references/composition.md` §1): a neighbour's stronger
  opinion about its own layer wins unless it breaks an invariant; then the invariant holds, the set-aside rule is
  named, and the nearest option is offered.
- **Intake for a new requirement** (`composition.md` §3, gap G1): a wish that arrives after the view spec exists is
  sorted by layer, written into the spec, routed to that owner, and only that layer's checks rerun.
- **Line grammar** (`references/diagram-selection.md`, view spec field `lines:`, gap G3): one meaning for dashed
  per diagram, every line labelled in place, a legend never standing in for a line label.
- `lint_view.py`, four new checks: text over a gradient passes 4.5:1 at every stop (gap G2); lightweight (no
  framework script, under 500 KB, WARN); view spec saved with the view (WARN). Tests for each in
  `test_lint_view.py` (8 tests).
- Eval cases (17 in total, from 14): a creative-gradient wish through two composed skills, a theme swap across
  three design systems, and a diagram with async and proposed edges. New criteria: `invariants`, `intake`,
  `no_lock_in`.

### Changed
- `references/tokens.md` is a **role contract** (canvas, surface, ink, select, attention, border, focus, ramp
  stops), with rules per role and steps for binding any design system or a mix of several. The author's violet
  palette is kept only as one measured example binding.
- View spec: new `lines:` and `tokens:` fields.
- `lint_view.py` reads every `:root` token block, including dark-theme variants inside media queries (gap G4:
  they were reported as colours outside the tokens).
- `test_package.py`: the email pattern no longer matches package versions such as `name@1.2.3`.

### Removed
- The neo-brutalist style guidance from `tokens.md`. Style belongs to whichever visual skill owns the look.

### Known limits
- The gradient check resolves the default theme only, and only hex values or `var()` of hex tokens.
- The lightweight and view-spec checks are heuristics and only WARN.
- No agent was run on the 0.3.0 cases.

## [0.2.0] - 2026-10-23

The skill now composes. It owns four layers (decision, evidence, interaction contract, notation), writes them
as a plain view spec, and hands the look, the drawing and the words to whichever skills own those layers. With
no neighbour installed, it builds the smaller version by hand. Still, nothing in it names a person or a local
file, so it can be published.

### Added
- **Intent ladder** (SKILL.md): when two good options conflict, decide by user experience first, then the
  developer experience of whoever maintains the view's code, then agent experience; say which rung decided. A
  lower rung never wins at a higher rung's cost.
- **Compose with** (SKILL.md) and `references/composition.md`: one owner per layer, a tie-break (the skill closest
  to the file format owns the layer), detect-before-routing, pass known answers down so the user is asked once,
  and the view spec format. A C4 view is mapped to an architecture diagram by this skill, because the common
  diagram skills have no C4 type.
- `references/interaction-patterns.md`: the overview, filter, details, relate, history, extract loop; a control
  table with semantics and keyboard maps from the WAI-ARIA Authoring Practices (tabs, disclosure, modal dialog,
  grid); when not to use tabs (GOV.UK Design System); summary lists for inspectors; system status and recovery
  (Nielsen); Laws of UX budgets. Sources are public, persistent links with a read date.
- `references/tokens.md`: the default palette as `:root` tokens with roles (violet for selection and primary
  action, yellow for one item that needs the user), measured contrast, and the rule that hard shadows stay on
  page chrome, never inside diagrams.
- `references/quality-bar.md`: a 138-line generic quality bar for engineering views (the eleven Government
  Design Principles with a check line each, accessibility testing facts, a WCAG 2.2 AA checklist). It is opened
  only for an audit, one section at a time; `context-and-signals.md` carries its seven-line short form.
- `evals/lint_view.py` with `evals/test_lint_view.py`: deterministic checks for one rendered view (a status word
  with no check beside it, an in-page link dressed as a tab, `role=button` with no keyboard handler or focus, and
  colours outside the tokens). On its first outside run it flagged "proven today" and "tested on your logs" on
  two real report pages, with no check beside either.
- `evals/test_package.py`: the package has no local paths, session or run identifiers or email addresses; links
  are public; every reference SKILL.md names exists. Names of people, employers and projects are checked from a
  local `evals/.private-terms` file that `.gitignore` keeps out of the package, so the guard leaks nothing itself.
- Eval cases (14 in total, from 6): two composition cases (a visual skill installed; no neighbour installed),
  three cases mined from real agent output (numbers restated outside their window, "finished" over thin work, a
  false bug report), and three near-miss negatives (a brand landing page, a schema diagram with its notation
  chosen, PR text). New criteria: `composes`, `intent_ladder`, `no_overclaim`.
- A "Never in a deliverable" list in SKILL.md, each item backed by an eval case.

### Changed
- Description: names this skill's own slice and its hand-offs, and excludes brand pages and diagrams whose
  notation is already chosen, so it no longer competes for the same triggers as a visual or diagram skill.
- The quality floor is distilled into `context-and-signals.md`; the skill no longer depends on an attached file
  outside the package.
- Palette and neo-brutalist style moved from SKILL.md to `tokens.md`, as a default the visual skill may replace.
- Working loop: a view-spec step before building; the linter runs before any human or model grading; an
  interaction bug is reproduced or found in the code before it is reported.
- Eval discipline: name each arm after the variable you varied, not the result you hope for.
- Every mention of a person is now "the user" or "the maintainer".

### Removed
- The dependency on an attached `quality-bar.md` outside the package, and the visual-layer section of
  `context-and-signals.md` (now `tokens.md`).
- The sandbox run records of 0.1.0 (`eval_raw*.json`, `grading*.json`, `grades.json`, `benchmark.json`). They
  graded the six 0.1.0 cases in a different sandbox and named the author. The package now ships cases, criteria
  and checks only; graded runs live with whoever runs them.

### Known limits
- No agent was run on the 0.2.0 cases. Grade your own runs and pass them with `score.py --results <file>`.
- Shneiderman's 1996 taxonomy is cited from secondary summaries; read the paper before quoting it.

## [0.1.0] - 2026-10-23

The version received for review: a nine-step working loop, an output contract, two references
(`context-and-signals.md`, `diagram-selection.md`), and six eval cases with a validator.
