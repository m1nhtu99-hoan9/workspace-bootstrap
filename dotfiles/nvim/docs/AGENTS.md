# Cheatsheet rules (`docs/cheatsheet.html`)

Thomas keeps `cheatsheet.html` bookmarked beside his terminal to look up keys across three sheets: Neovim (default), herdr, and Ghostty. It is one offline HTML page (`file://`, no build step, no network calls).
For general config rules, read `../AGENTS.md`. For the interaction contract, token roles, and states, read the `VIEW SPEC` comment at the top of `cheatsheet.html`.

## Thomas said (hard preferences)
- Keep the Celestial palette in `:root`: violet (`--color-accent`) marks the selected choice, and gold (`--color-key`) marks keys. Keep borders quiet (`--color-rule`) and spacing uncrowded.
- Visual hierarchy and typography must separate title, section, key, task, and detail at a glance.
- Small screens come first: Thomas drags the browser beside his terminal (`~720px` wide or shorter) and needs key rows visible without scrolling.
- Section headers have a Font Awesome Free `link` icon on the left. On hover, show a pointer cursor, an underline, and the visible icon; clicking gives a link to that section.
- Every clickable control needs a pointer cursor and a clear hover state. Plain non-story rows must not look clickable.
- In the group filter, `All` is an inclusive switch that turns on every other group and must look distinct from single-group pills.
- Keep a sticky table of contents on the left while the page scrolls.
- Neovim stays first, and daily lookup must stay fast. On herdr and Ghostty, keep facts, memory aids ("Remember"), and "Untested" visibly apart (always saying "Untested" in words).
- Write plain, direct English, and assume a Mac (Control, Option, Command). Never regress daily workflows.

## An agent chose (reversible design system defaults)
- Three-column workbench at `>=1280px` (left sticky table of contents, center finder and 4-column table, right sticky learning rail), two-column at `1020–1279px`, compact table with header contents drawer at `600–1019px` (3-column on Neovim; 2-column with labelled Remember and Note below task on herdr and Ghostty), and stacked cards under `600px`.
- Sheet switching uses accessible tabs (`role="tablist"`, Left/Right arrows) in the top bar. Searching shows match counts on every sheet tab and surfaces cross-sheet match links or cards when another sheet holds the answer.
- Type scale with one job per size: `--text-title` 24px (`h1`), `--text-combo` 24px (grammar readout), `--text-section` 19px (`h2`), `--text-task` 15.5px (task, search, story body), `--text-key` 14px monospace (`kbd`), `--text-ui` 14px (controls, contents, notes, Visual Studio Code or Remember), `--text-meta` 12px (column heads, eyebrows, tags, counts).
- Keys on herdr and Ghostty render as Mac symbols (`⌃B w`, `⌃B z`, `⇧⌘P`) to match the prose; prefix chords in 2-step sequences use `.mod` styling and gold.
- Group `All` uses a rectangular dashed control with a divider; when checked (`data-all="true"`), every group pill lights up with `--color-accent-soft`, `--color-accent-edge`, and a violet dot.
- The finder bar sticks only at `>=640px` wide and `>=704px` tall. A `ResizeObserver` updates `--sticky-offset` so jumped headings, focused elements, and open stories are never covered.
- Inline `<symbol id="fa-link">` from Font Awesome Free 6.7.2 carries the Creative Commons Attribution 4.0 licence comment.

## Where the data comes from and what must not break
- Neovim data stays in `// KEYS:BEGIN` to `// KEYS:END` and `const STORIES` (checked by `tools/check.py`).
- Search, filters, tabs and links change the page only through `dispatch(action)`. Add a case to `reduce()`, and never set `state` or the address elsewhere.
- herdr and Ghostty data lives in `// EXTRA_SHEETS:BEGIN` to `// EXTRA_SHEETS:END`, written for herdr 0.9.0 and Ghostty 1.4.0. Its sources are my two configs, `herdr --default-config`, `ghostty +list-keybinds --default`, and the documentation and code of both. The same `tools/check.py` reads the block again after an upgrade.
- Start from the live page, never from an older copy: a redesign once lost three fixes that way. Compare your version with the last commit before you hand it over.
- One rule keeps targets clear of the sticky search: `scroll-padding-top` on `html`. A `scroll-margin-top` on a target adds to it, and links land too low.
- Neovim bookmarks (`#q=...&group=...&week=1&noserver=1&story=1&open=<id>`, `#h-git`, `#grammar`) stay backward-compatible; `#sheet=herdr|ghostty` and `#h-herdr-*` / `#h-ghostty-*` bookmark the other sheets.
- Each sheet shows only controls that apply there: "How keys combine" and the language server filter appear on Neovim only; "First week" lists the sheet's `first` keys in order (10, 6, 5).
- Keep all keyboard and mouse flows working (`/`, `Esc`, search marks, story snippets, filters, `Clear`, live count, grammar picker, stories, "Goes with", Back, `<noscript>` note) and meet the Web Content Accessibility Guidelines 2.2 at level AA (`>=4.5:1` contrast, `>=24x24` targets, logical Tab order, visible focus, zero horizontal overflow).

## Checks to run after edits
```sh
tools/check.py --only cheatsheet    # from my dotfiles repository: keys, quotes, where links land, and search, filters and Back
python3 -I skills/w-engineering-design/evals/lint_view.py dotfiles/nvim/docs/cheatsheet.html
```
Also test all three sheets in a real browser at `1440x900`, `720x900`, `720x500`, and `390x844`: sheet tabs, cross-sheet search, filters, section links, stories, "Goes with", Back, and bookmarks.
