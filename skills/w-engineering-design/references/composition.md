# Composition: one owner per layer, one hand-off format

This skill must work next to other skills it does not know, and alone when none is installed. In software terms,
it depends on an **interface**, not on its neighbours: it produces a small, plain **view spec**, and any
renderer that can read plain text can consume it. A visual skill, a diagram skill, or the agent writing HTML by
hand are all renderers. None of them needs to know this skill exists.

## 1. Layers and owners

| Layer | Question it answers | Owner |
|---|---|---|
| Decision and evidence | Who decides what? Which records support it? What is not known? | **this skill** |
| Interaction contract | Which controls, which states, what each control changes, how to recover | **this skill** (`interaction-patterns.md`) |
| Notation | C4 level, sequence, state machine, observed trace, or a chart | **this skill** (`diagram-selection.md`) |
| Look | type, colour, spacing, motion, page structure | a visual design skill if one is installed; else this skill's minimal tokens (`tokens.md`) |
| Drawing | the static or explorable diagram file | a diagram skill if one is installed; else inline SVG by hand |
| Prose | headings, labels, empty and error states, the report | a writing skill if one is installed; else plain, exact words |

### Whose opinion wins

This skill is headless: it holds intent, interaction and constraints, and keeps few opinions about look. So when
a neighbour has a stronger opinion about its own layer (a visual skill's floor, a diagram skill's node budget),
**the neighbour's opinion wins**, with one condition. It must not break any of the four invariants:

| Invariant | Broken when |
|---|---|
| Lightweight | the output needs a build step, a framework, or more weight than the reader's task needs |
| Composable | the output only works with that neighbour present, or overwrites another layer's decisions |
| Accessible | any state fails WCAG 2.2 AA: contrast, keyboard path, focus, zoom and reflow, reduced motion |
| Quality bar | a claim has no evidence beside it, or the evidence ledger and view spec no longer match the output |

When an opinion breaks an invariant, keep the invariant, tell the user which rule of which skill you set
aside and why, and offer the nearest option that keeps both. This skill never edits a neighbour's floor rules,
gates or tokens. Its control is the eval suite: the same invariant checks run on whatever any renderer
produces.

## 2. Detect, do not assume

Before you hand off, check which skills are actually available in this session (the skill list, or the skills
folder). Then:
- **Present:** hand off with the view spec, and pass the answers you already have so the other skill does not
  ask the user the same questions again (audience, use, tone, palette).
- **Absent:** do the smaller job yourself: plain HTML with the tokens in `tokens.md`, or inline SVG that follows
  `diagram-selection.md`. Say in one line that you did so. Never claim a render or a check another skill would
  have run.

Example neighbours, all public skills, as a routing hint only. Verify each is installed before use:

| Need | Likely neighbour | What to pass | What comes back |
|---|---|---|---|
| A styled page or app screen | `hallmark` | the view spec; the palette as a `design.md` (it reads a `design.md` first) | page files plus its own checks |
| A static diagram for a doc | `diagram-design` | the notation, nodes, labelled edges, "Not shown:" line | one HTML/SVG file; no hard shadows inside |
| A diagram the reader explores (select, focus, deep link) | `archify` | the notation, nodes, labelled edges, the source ID per element | a finalised HTML viewer and its validation result |
| Words in the view or the report | a writing skill | the reader (the user in chat, UI microcopy and errors, team docs) | prose in that register |

Notes from those skills' own rules: the static diagram skill keeps a node budget and allows script only for
animation, so an interactive diagram goes to the explorable one. The visual skill bans tracked capital labels;
the static diagram skill uses them inside diagrams. Follow each skill inside its own file.

C4 is not a type in either diagram skill. Map it yourself: a C4 context or container view becomes an
architecture diagram with typed elements and labelled, directed relationships; keep the C4 level in the title.

## 3. A new requirement after the spec exists

A wish often arrives mid-piece ("make the gradients creative", "add a timeline", "borrow that design system's
cards"). Handle it as a change to the spec, not as a direct edit to the output:

1. **Sort it by layer.** Name the layer the wish touches. A wish can touch two: "use gradients effectively" is a
   look question (which gradient) and an interaction question (what the gradient tells the reader).
2. **Write it into the spec** under that layer, with its job in one line.
3. **Route it to that layer's owner**, with the answers the user already gave.
4. **Rerun only that layer's checks**, then the invariant checks, which always run.
5. **Report** what was taken, what a neighbour refused and under which of its rules, and what was set aside to
   keep an invariant.

## 4. The view spec

Write it before any HTML. It is the contract between this skill and the renderer, and it is also the review
checklist. Keep it short; omit a field only by writing `none` and why.

```text
VIEW SPEC
decision:      <who> decides <what> by <when>; the view helps by <how>
reader:        <role, situation, device>; reads it <how often>
question:      <one question>; unit <unit>; window <from–to>; denominator <opportunities>
evidence:      <source> | scope | key | missing | verified/inferred/not run   (one line per source)
records:       <record type> with fields <…>; raw link <path or ID pattern>
states:        loading | empty | partial | stale | error | selected — wording for each
controls:      <control> → <effect> → <semantics>      (one line each; see interaction-patterns.md)
url state:     <which filters and selection live in the URL>
notation:      <chart | C4 level | sequence | state | observed trace> because <question>
lines:         solid = <one meaning>; dashed = <one meaning or "unused">; every line labelled in place
tokens:        role table bound to <design system or "example binding">; gradients: <job or "none">
experiment:    hypothesis | change | baseline | measure | guardrail | stop | retires
verification:  <criterion> → <method> → <result or "not run">
hand-off:      look → <skill or "self">; drawing → <skill or "self">; prose → <skill or "self">
```

A renderer may change how the view looks. It may not change the decision, the evidence labels, the control
effects or the verification results. If it must, it says so and the spec is updated first.

## 5. Composition checks

1. Each layer has exactly one owner in the `hand-off` line, and each invariant has a passing check or `not run`.
2. No palette, font or shadow rule from this skill reaches inside a diagram another skill drew.
3. Every check the final report mentions names who ran it: this skill, a neighbour, or `not run`.
4. The user answers each question once. If a neighbour has an ask-first step, you pass the answer down.
5. Remove every neighbour from the session and read the spec again. It must still be buildable by hand.
