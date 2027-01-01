# Cheatsheet rules (`apps/dotfiles-cheatsheet`)

Thomas keeps the built page bookmarked beside his terminal to look up keys across four sheets: Neovim (default), lazygit, herdr, and Ghostty. It is one offline HTML page (`file://`, no network calls), built from the typed data in this app and installed with `bun run install-page` (see the README).
For general config rules, read `dotfiles/nvim/AGENTS.md` in the repository. For the interaction contract, token roles, and states, read [VIEW_SPEC.md](VIEW_SPEC.md).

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
- On the lazygit sheet, I found a dense layout suffocating: no number of rows per window is a goal. Each row shows its task, its keys and one line; the rest lives in its story and stays searchable. Three things stay visible without a click: the risk label, "Only for commits you have not pushed", and what `z` cannot bring back.

## An agent chose (reversible design system defaults)
- Three-column workbench at `>=1280px` (left sticky table of contents, center finder and 4-column table, right sticky learning rail), two-column at `1020–1279px`, compact table with header contents drawer at `600–1019px` (3-column on Neovim; 2-column with labelled Remember and Note below task on herdr and Ghostty), and stacked cards under `600px`.
- Sheet switching uses accessible tabs (`role="tablist"`, Left/Right arrows) in the top bar. Searching shows match counts on every sheet tab and surfaces cross-sheet match links or cards when another sheet holds the answer.
- Type scale with one job per size: `--text-title` 24px (`h1`), `--text-combo` 24px (grammar readout), `--text-section` 19px (`h2`), `--text-task` 15.5px (task, search, story body), `--text-key` 14px monospace (`kbd`), `--text-ui` 14px (controls, contents, notes, Visual Studio Code or Remember), `--text-meta` 12px (column heads, eyebrows, tags, counts).
- Keys on herdr and Ghostty render as Mac symbols (`⌃B w`, `⌃B z`, `⇧⌘P`) to match the prose; prefix chords in 2-step sequences use `.mod` styling and gold.
- On lazygit, sections are the panels of its screen, and a panel map (the group radios, laid out as lazygit is) replaces the group pills. A chosen box also shows "Any panel". The search box is not sticky there, because the map is tall. Keys are written as lazygit prints them (`A`, `Space`, `⌃O`), and a sequence has no prefix styling.
- A lazygit row that rewrites history or throws work away says so in a tag, has a double border on its keys, and shows without opening: "Only for commits you have not pushed." or what `z` cannot do. The row shows the undo sentence once.
- Group `All` uses a rectangular dashed control with a divider; when checked (`data-all="true"`), every group pill lights up with `--color-accent-soft`, `--color-accent-edge`, and a violet dot.
- The finder bar sticks only at `>=640px` wide and `>=704px` tall. A `ResizeObserver` updates `--sticky-offset` so jumped headings, focused elements, and open stories are never covered.
- Inline `<symbol id="fa-link">` from Font Awesome Free 6.7.2 carries the Creative Commons Attribution 4.0 licence comment.
- The lazygit sheet is calm before it is dense. At every width a row is one column (task and its one line, keys at the right) and no visible "Task / Key" row. On a risky row the line is the undo sentence (plus the pushed-commits sentence when it sits in the note); on any other row the first sentence of its note. The other sentences and the memory aid move into the row's story under "Remember", "Note", "Undo" and "Untested". Four rows keep a second sentence because the first would mislead without it: the `Esc` row (the double-`Esc` warning), the Status and Diff `|` rows, and the wide-diff recipe. The panel map has 32px boxes (28px in short windows) with quiet borders and gaps. Ask for no number of rows in any window, and do not tighten to gain one.

## Where the data comes from and what must not break
- Neovim data stays in `src/data/sheets/nvim.ts` and `nvim-stories.ts`; herdr, Ghostty and lazygit keep rows and stories in one file each under `src/data/sheets/`. `bun run manifest` exports them into `data.manifest.json`, and its `sourcesHash` is what `tools/tests/test_cheatsheet.py` holds current — change the data, run `bun run manifest`, commit both.
- Search, filters, tabs and links change the page only through `dispatch(action)`. Add a case to `reduce()`, and never set `state` or the address elsewhere.
- herdr and Ghostty data is written for herdr 0.9.0 and Ghostty 1.4.0. Its sources are my two configs, `herdr --default-config`, `ghostty +list-keybinds --default`, and the documentation and code of both. The Python test reads the manifest again after an upgrade.
- lazygit data is written for lazygit 0.69.0 with delta 0.25.0. A row's `binds` names the actions of `lazygit --config` behind its keys; `menu` lists the keys a popup offers. The check holds both against the installed lazygit and skips that part where there is none.
- Change the typed data, never a copy of the page: start from `src/data`, build, and compare with the last commit before you hand it over. A redesign once lost three fixes that way.
- One rule keeps targets clear of the sticky search: `scroll-padding-top` on `html`. A `scroll-margin-top` on a target adds to it, and links land too low.
- Neovim bookmarks (`#q=...&group=...&week=1&noserver=1&story=1&open=<id>`, `#h-git`, `#grammar`) stay backward-compatible; `#sheet=lazygit|herdr|ghostty` and `#h-lazygit-*` / `#h-herdr-*` / `#h-ghostty-*` bookmark the other sheets.
- Each sheet shows only controls that apply there: "How keys combine" and the language server filter appear on Neovim only; "Only keys with a story" is missing on lazygit, where every key has one; "First week" lists the sheet's `first` keys in order (10, 7, 6, 5).
- Keep all keyboard and mouse flows working (`/`, `Esc`, search marks, story snippets, filters, `Clear`, live count, grammar picker, stories, "Goes with", Back, `<noscript>` note) and meet the Web Content Accessibility Guidelines 2.2 at level AA (`>=4.5:1` contrast, `>=24x24` targets, logical Tab order, visible focus, zero horizontal overflow).

## Checks to run after edits
```sh
python3 tools/check.py --only cheatsheet   # from the repository root: the manifest hash, story quotes, herdr/Ghostty/lazygit keys
cd apps/dotfiles-cheatsheet && bun run build && bun run test:e2e   # the browser: search, filters, Back, landings, phone layout (needs Bun and Node)
```
Also look at all four sheets yourself at `1440x900`, `720x900`, `720x500`, and `390x844`: sheet tabs, cross-sheet search, filters, section links, stories, "Goes with", Back, and bookmarks.
