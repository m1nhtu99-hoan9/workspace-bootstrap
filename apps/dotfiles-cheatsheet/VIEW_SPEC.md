# View spec

Moved from the comment at the top of the old page.

```text
VIEW SPEC
decision:      Thomas decides which key to press for the task he wants now, across Neovim, herdr, and Ghostty, while his terminal is open beside the page.
reader:        engineer on a Mac (from VS Code, learning Neovim and herdr keys); plain English; often ~720 px beside a terminal.
question:      "Which key does <task> in my Neovim, herdr, or Ghostty?"; unit one key row; denominator all rows of the active sheet (plus cross-sheet search counts).
evidence:      Neovim: live config (maparg in headless Neovim) | Neovim 0.13 help tags | README wording | VS Code keys inferred.
               herdr & Ghostty: herdr-default-config.toml, ghostty-default-keys.txt, ghostty-mine.txt, herdr 0.9.0 / Ghostty 1.4.0 docs & source.
               Three statement kinds stay visibly separate on herdr & Ghostty: facts (note/story), memory aids (Remember), and untested inferences (explicit "Untested" label).
records:       Neovim: KEYS rows + STORIES.
               herdr & Ghostty (EXTRA_SHEETS block): GROUPS, HERDR, GHOSTTY with intro, first, KEYS {id, group, task, keys, origin, also, note, remember, untested, words, sources, tried}, STORIES {text, untested, sources, see}.
               lazygit (same block): LAZYGIT with intro, leftOut, footer, summary, first, KEYS {id, group, view, task, keys, remember, note, risk, undo, untested, words, binds, menu, nvimIds}, STORIES {text, steps {panel, keys, does}, untested, sources, see}.
states:        empty: "No key matches" + Clear; matches that a filter hides on this sheet are offered first (button keeps the search, drops the filters), then cross-sheet match cards + one-click switch buttons |
               cross-sheet hits: live match counts on sheet tabs + quiet "Also on ..." bar when current sheet also matches; they ignore filters |
               error: banner names each bad row or story | no script: a note |
               story open: one row at a time, right under its row | search hit only in a story: snippet under task ("Untested" when the word is in that part) + count note.
controls:      sheet tabs (Neovim | lazygit | herdr | Ghostty, WAI-ARIA tablist with Left/Right/Home/End) -> switch sheet; during a search the filters go off, so every counted match shows |
               lazygit panel map: the group radios drawn as lazygit's screen (boxes 1-5 and 0, plus "All panels") -> a box shows its section and "Any panel"; the finder is not sticky there |
               a key that rewrites history or throws work away: tag in words + double border; its "z" sentence shows without opening |
               search -> filter rows across all sheets, show matches on current sheet and counts/links for other sheets |
               "/" -> focus search | Escape -> clear search or close open story |
               group radios -> All (distinct inclusive switch lighting every group) or one group of the active sheet |
               week checkbox -> first set (10 on Neovim, 6 in HERDR.first, 5 in GHOSTTY.first) |
               server checkbox -> hide server rows (Neovim only) | story checkbox -> only rows with a story (not on lazygit, where every row has one) | Clear -> reset filters on current sheet, focus search |
               TOC links -> jump to a section and track scroll | section header links -> Font Awesome Free link icon on the left, permalink on click |
               grammar verb + object radios -> combined key and meaning (Neovim only) |
               story row: click or Enter/Space -> open/close, focus stays on button | "Goes with" -> open target row, clearing hiding filters with a notice.
url state:     Neovim bookmarks unchanged: #q=...&group=...&week=1&noserver=1&story=1&open=<id> and #h-<group> / #grammar / #week-panel.
               Other sheets: #sheet=lazygit|herdr|ghostty plus q, group, week, story, open, section (or plain #h-lazygit-<g> / #h-herdr-<g> / #h-ghostty-<g> / #open=<id> which auto-select the sheet).
               Back and Forward restore sheet switches, section jumps, and filters. Each click or Escape that changes the search or a filter adds a history entry; typing does not.
design system: type scale (--text-title, --text-combo, --text-section, --text-task, --text-key, --text-ui, --text-meta);
               spacing (--space-3xs..2xl); Celestial palette + semantic --color-untested/--color-untested-bg for untested statements;
               breakpoints: >=1280px 3-col (TOC | keys | side), 1020-1279px 2-col (TOC | keys), 600-1019px compact grid-table + header TOC drawer, <600px stacked cards;
               sticky finder only when >=640px wide and >=704px tall, with ResizeObserver --sticky-offset.
notation:      table of exact records (Remember stands in the VS Code slot on herdr & Ghostty); Mac symbols (⌃B w, ⌃B z, ⇧⌘P) consistently on herdr & Ghostty; grammar picker on Neovim; sticky TOC.
tokens:        Celestial theme roles in :root; gradients: none.
icons:         inline SVG symbol from Font Awesome Free 6.7.2 (CC BY 4.0) for section link anchors; zero network requests.
verification:  tools/tests/test_cheatsheet.py checks the manifest, Neovim story quotes and herdr, Ghostty and lazygit keys. The Neovim suite checks Neovim keys. apps/dotfiles-cheatsheet/tests/e2e (bun run test:e2e) holds the browser: search, filters, Back and Forward, landings, the phone layout. The rules live in AGENTS.md beside this file.
hand-off:      interaction & design system -> w-engineering-design + Celestial tokens; drawing -> inline SVG; prose -> w-thomas.
```
