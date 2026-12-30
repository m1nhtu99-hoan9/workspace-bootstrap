# Token roles: a contract, not a palette

This skill is headless. It names the **roles** a view needs and the rules each role must keep. Any design system,
or a mix borrowed from several, binds real values to those roles. Swap the binding as often as you like; the
roles, the checks and the view spec stay the same.

## The roles

| Role token | Job in an engineering view | Rule it must keep |
|---|---|---|
| `--canvas` | page background | ink on it passes 4.5:1 |
| `--surface` | panels, cards, the inspector | ink on it passes 4.5:1; its edge against canvas passes 3:1 or has a border |
| `--ink` | running text | 4.5:1 on canvas and surface |
| `--ink-muted` | secondary text, captions | still 4.5:1; never the only cue |
| `--ink-on-fill` | text on a filled control or badge | 4.5:1 on `--select` and `--attention` |
| `--select` | the current selection and the one primary action | used for nothing else; 3:1 against neighbours |
| `--attention` | at most one item per view that needs the user | never decoration; paired with a word or icon |
| `--border` | structural edges and control boundaries | 3:1 where it is the only boundary |
| `--focus` | the focus ring | 3:1 against both the control and the canvas |
| `--ramp-from`, `--ramp-to` | optional gradient stops | see "Gradients" below |

Semantic states (good, warning, failing) get their own tokens and never reuse `--select` or `--attention`.

## Binding a design system

1. Map each role to a token the chosen system already has. Keep the role names in the page; alias them:
   `--select: var(--brand-primary-500);`.
2. If a visual design skill owns the look, hand it the role table and let its theme and floor rules decide the
   values. Its opinions win, unless they break one of this skill's invariants (SKILL.md, "Compose with").
3. Mixing systems is allowed. One role, one source: do not let two systems both define `--select`.
4. Rerun `evals/lint_view.py` after every rebinding. A role name is not a contrast test.

## Gradients

A gradient is two role tokens and a job. Write the job in the view spec (for example "fades the right edge to
show more rows off-screen", or "older records sit on the darker end"). Then:
- Text sits on a gradient only if the ink passes 4.5:1 at **every** stop. The linter checks the default theme;
  check the other themes by hand.
- A gradient is never the only cue for a state or a value.
- The visual design skill decides which hues and how many stops are allowed.

## Example binding (one of many)

The author's dark violet binding, kept as a worked example of the measurements a binding needs:

```css
:root {
  --canvas: #1B171D; --surface: #242124; --ink: #F5F0FA; --ink-on-fill: #0E0B10;
  --select: #A78BFA; --attention: #F6D365; --border: #725A90;
}
```

Measured: dark ink on `#F6D365` is 13.43:1 and on `#A78BFA` 7.18:1; light ink on `#1B171D` is 15.78:1. Dark ink
on `#725A90` is 3.33:1, so a `#A78BFA` to `#725A90` gradient cannot carry dark text. A lavender `#BBA6D6` on
yellow measured 1.51:1 and fails.
