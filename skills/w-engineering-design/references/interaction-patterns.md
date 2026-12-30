# Interaction patterns for drill-down views

Read this when a view has more than one control: tabs, filters, a records table, an inspector, a diagram you
can select. It turns step 4 of the working loop into rules you can check. Labels: **observed** means the page
was read on 2026-10-23; **reported** means a secondary summary only.

## 1. The loop a drill-down must close

Shneiderman's "visual information-seeking mantra" orders the work: overview first, then zoom and filter, then
details on demand. His task list adds **relate**, **history** and **extract** (Shneiderman 1996, "The Eyes Have
It"; reported, paper text not read). For an engineering view that means:

| Task | What the view must offer | Fails when |
|---|---|---|
| Overview | one summary that answers the decision question, with its denominator and window | a hero number with no scope |
| Zoom and filter | filters that change the dataset, shown on screen as the current scope | the active filter is only in the control's state |
| Details on demand | a record inspector with the raw fields and source IDs | the inspector shows a paraphrase of the record |
| Relate | a link from a record to its neighbours: same commit, same run, same task | records are islands |
| History | Back returns to the previous scope; Close returns focus to the source | Back leaves the page; Close loses the place |
| Extract | copy or export the filtered set, or its query | the reader must retype what they see |

Keep the selected view and the filters in the URL (a fragment or query string). Back then works, and a link
you send reproduces the screenshot. The GOV.UK tabs component stores the selected tab in the fragment for this
reason (observed).

## 2. Pick the control by its effect

| Effect | Control | Semantics | Keyboard (WAI-ARIA Authoring Practices, observed) |
|---|---|---|---|
| Scroll within the page | link, "Jump to … ↓" | `<a href="#id">` | Tab, Enter |
| Switch between mutually exclusive panels | tabs | `tablist` > `tab` (`aria-selected`, `aria-controls`) > `tabpanel` (`aria-labelledby`) | Tab into the list, then Left/Right; Tab again moves into the panel. Activate on focus only when the panel shows without delay; otherwise Enter or Space |
| Show or hide one block in place | disclosure | `<button aria-expanded>` | Enter, Space |
| Change the dataset | filter | form controls with a visible label; the result count updates in a status region | standard form keys |
| Open one record | record button, then an inspector | non-modal side panel by default; a modal dialog only when the rest of the page must be blocked | Dialog: focus moves in, Tab cycles inside, Escape closes, focus returns to the opener (or a logical element if the opener is gone) |
| Move through cells that hold controls | grid | `role="grid"`; one tab stop, arrows move; no wrap at the edges | Enter or F2 into a cell; Escape back to grid navigation |
| Perform or rehearse a step | action button | `<button>` with a verb label | Enter, Space |

Rules that follow (observed, sources in §4):
- **Do not use tabs** for page navigation, for steps read in order, or when the reader must compare across
  panels (GOV.UK tabs). Try fewer sections, headings or a contents list first. One or two short sections: a
  disclosure is enough.
- **One material is not a substitute for another** (Pickering, Inclusive Components): a link styled as a tab
  breaks both the keyboard model and the reader's expectation. In a single-page view, a view switch that changes
  the URL is navigation: use links, move focus, update the `<title>`.
- **Do not disable a tab.** Remove an empty one, or say in the panel why it is empty (GOV.UK tabs).
- **Start each panel with a heading** that repeats its tab label (GOV.UK tabs).
- **Read-only records go in a plain `<table>`.** Use a grid only when cells hold controls (APG grid).
- **The inspector's field list is a summary list**: key, value, optional row action whose hidden text names the
  target (GOV.UK summary list). It is for the facts of one record, not for tabular data.
- Prefer inline disclosure over a modal for a stack frame, a JSON record or a log excerpt. A modal is the last
  answer.

## 3. System status and recovery (Nielsen's heuristics, observed)

- **Visibility of system status:** show loading, empty, stale and partial states in words, with the time of
  the data.
- **User control and freedom:** every drill-down has a visible way back to the list and a Close.
- **Recognition rather than recall:** the current scope (filters, window, cohort) is on screen next to the
  numbers it changes.
- **Error recovery:** a failed load says what failed and the next step, in the domain's words.

Laws of UX (observed) give names for the budget: **Hick** (fewer choices per decision, so cap the facets),
**Miller** (about seven items to hold), **Doherty** (feedback fast enough that nobody waits; show progress
for slow work), **Jakob** (behave like the tools the reader already uses: tables, tabs, breadcrumbs).

## 4. Sources

- WAI-ARIA Authoring Practices: tabs https://www.w3.org/WAI/ARIA/apg/patterns/tabs/, disclosure
  https://www.w3.org/WAI/ARIA/apg/patterns/disclosure/, modal dialog
  https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/, grid https://www.w3.org/WAI/ARIA/apg/patterns/grid/
- GOV.UK Design System: tabs https://design-system.service.gov.uk/components/tabs/, summary list
  https://design-system.service.gov.uk/components/summary-list/
- Heydon Pickering, Inclusive Components, "Tabbed Interfaces" https://inclusive-components.design/tabbed-interfaces/
- Nielsen Norman Group, "10 Usability Heuristics" https://www.nngroup.com/articles/ten-usability-heuristics/
- Jon Yablonski, Laws of UX https://lawsofux.com/
- Ben Shneiderman, "The Eyes Have It: A Task by Data Type Taxonomy for Information Visualizations", IEEE
  Symposium on Visual Languages, 1996 (reported; read the paper before quoting it)
