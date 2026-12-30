# Changelog

All notable changes to the w-thomas skill are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the skill uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- Writing exercises use fictional workflow commands and explicitly illustrative build timings. Case IDs and scoring expectations are unchanged.

## [2.1.1rc1] - 2026-11-26

### Changed
- **Two-stage `AS13` (`clause-density`).** Sentences over 30 words now emit an advisory `WARN` so writers keep clear one-idea sentences in long-form docs. A hard `FAIL` triggers only on clause-dense sentences (`> 30` words and `>= 3` clause joiners), calibrated on `cases.jsonl` with 0 false positives and proved via `WThomas.clause_dense_implies_long` (case `cd1`).

### Added
- **`AS45` (FAIL for team readers, raw scope).** Blocks private writing-framework mnemonics (`elevator floor`, `Architect Elevator`, `Hohpe's elevator`, and `floor:` in diagram legends or Mermaid blocks) in team-facing text (`team-in-public` and `team-by-choice`, case `ef1`).

## [2.0.0rc1] - 2026-11-26

Breaking-change release candidate replacing the Python heuristic scorer with a Lean 4 specification and compiled native binary (`w-thomas-score`).

### Added
- **Lean 4 `spec-and-scorer` (`scorer/w-thomas-lean`).** Pure, total, float-free scoring kernel with 11 machine-checked theorems covering verdict monotonicity, skip soundness, exact rational binomial and CV thresholds, register ordering, and `VoiceWins` consistency.
- **Semantic `--check-docs` verifier.** Checks Hohpe moves (`H1`–`H19`), AntiSlop rules (`AS1`–`AS44`), and all 17 `VoiceWins` overrides in `SKILL.md` and `references/anti-slop.md` against `WThomas.Spec`.
- **Flexible CLI and runtime `--known-terms`.** Supports `--reader=<r>`, `<file> --reader <r>`, `--known-terms <path>` (loading `references/known-to-reader.txt` at runtime), `--help`, and `--version`.
- **Fresh-machine guide.** `README.md` documents `elan` (`mise` first, `brew` second), `lake build`, binary symlinks, and harness linking.

### Changed
- **`evals/score.py` compatibility launcher**: now delegates directly to `w-thomas-score` while preserving existing `python3 -I evals/score.py --reader ...` callers.
- **Harness symlinks**: linked `w-thomas` into all installed local harness skill directories.

## [1.5.0] - 2026-11-20

From a session review: eight writing rules lived only in one harness's memory, so the other harnesses never saw
them.

### Added
- **Names and pointers block in §1.** Pointer words, mnemonic labels, real component names, roles not names,
  persistent links, verbatim unusual evidence, terse in-method comments, team docs without the evidence trail.
- **AS42 (WARN):** a pointer word opens a sentence. A FAIL would fail 16 approved `after` texts, so it starts as a
  WARN; promote it once those cases are re-approved or rewritten.
- **AS43 (FAIL):** letter labels such as "Option B" or "Part D".
- **AS44 (WARN, engineer-in-code and team readers):** "the ledger", "the host", "the backend", "upstream".
- Cases `pw1`, `ml1`, `nn1`, each with the lint firing on `before` and quiet on `after`.

### Known
- Cases `fx-vpn-noise-para` and `fx-chat-retro-workers` still fail: both expect a FAIL the scorer cannot detect
  (judgment calls). They were red before this release.

## [1.4.0] - 2026-11-05

From the second feature retro: 5 of 6 logged complaints named an input the writer never had (reader, surface, diagram
need, lifetime, referents), and 57 of 66 scorer checks never fired on 21 real texts. The fixes add the missing
inputs and stop punishing approved text.

### Added
- **Reader card (Step 0).** The reader is now a typed card: `reader` · `surface` · `lifetime` · `diagram`. Readers
  have mnemonic names — `agent-brief`, `thomas-in-chat`, `engineer-in-code`, `team-in-public`, `team-by-choice`,
  `thomas-journal` — replacing the A–E letters everywhere in SKILL.md and `references/`. The letters stay as
  aliases in `score.py` (one named adapter, `READER_NAMES`) because callers such as the site lint script
  `lint-words.mjs` still pass "B"; remove them when no caller does.
- **Diagram-when rule.** One line in Step 0 (H8, H9): a flow with 3+ actors or steps gets a diagram, or one line
  says why not. The scorer WARNs on "a diagram would" with no mermaid fence.
- **Referent sensor.** WARN for team-in-public text that cites "check N" or "the allowlist" with no definition in
  place; the PR reviewer cannot see the epic thread.
- **Precedence field** in the SKILL.md header: w-thomas (reader, form, diagram) first, then any structure
  editor, then any word-level editor. It names no other skill, so the skill stays self-sufficient; workspace
  `AGENTS.md` §3 names them.

### Changed
- **AS39 (status without evidence) is a WARN.** It FAILed an approved status report.
- **The acronym check no longer FAILs on URL anchors.** Tokens that are all URL fragments (for example
  `#L204-L209`) WARN instead of FAIL.
- Synthetic eval cases `fx-*` appended to `evals/cases.jsonl`;
  `m2` and `m3` now expect the before text to WARN (`rule_status: WARN`), because AS39 no longer FAILs.
- The AS14 message names `thomas-journal` and `agent-brief` instead of the letters.
- The referent sensor skips `team-by-choice`: a chosen read can build its own terms.
- SKILL.md stays at the 408-line cap: the card and its table replace prose they made redundant.
- Suite: 16 tests, with 2 known-red subtests and no gate edited. `fx-vpn-noise-para` and
  `fx-chat-retro-workers` are known-red pins: rejected texts the scorer still passes, red until the reader card
  exists as an agent input, not just a skill file.

## [1.3.0] - 2026-11-02

### Added
- **AS41, raw identifiers where a logical name serves** (`references/anti-slop.md` section F, SKILL.md §4). Team-facing docs and code comments should name a logical profile, host name or config link instead of raw IP addresses or CIDR ranges; raw values belong in hands-on chat or personal notes, and CI data scanners flag raw addresses.
  - Scored: FAIL for readers C and D on an IPv4, CIDR, IPv6 or MAC literal, code blocks included. Reader B and E
    keep concrete values.
  - Eval cases `ab1` to `ab5` using RFC 5737 documentation addresses: three before/after pairs that FAIL then pass, one reader-B case that stays quiet, and one guard
    against false hits on version numbers and clock times. Suite: 16 tests, 449 subtests, all passing.

## [1.2.1] - 2026-10-29

### Fixed
- The acronym check no longer pushes agents to define the team's own words. It hard-failed reader-D text that
  used a domain acronym, so agents expanded familiar team acronyms into full definitions in team docs.
  Terms in the new `references/known-to-reader.txt` are skipped, and ticket keys such as `<ticket key>` no longer
  count as acronyms. Unknown terms still FAIL for reader D (eval cases `cb2` and `h6`).

## [1.2.0] - 2026-10-23

Agents read the creator references as permission to sound casual: hot-take labels, teaser titles, slang. That
was never the point. Thomas likes Theo, ThePrimeagen, Casey Muratori and Mitchell Hashimoto because they hold one
engineering topic for half an hour and stay coherent and entertaining. This release teaches their plan, makes
the surface a by-product of it. So the evals now hold real failures from past agent replies, not invented ones.

Not built test-first: the SKILL.md wording came before the detectors. Each scored detector was then shown to FAIL
on its real mined text and to stay quiet on the rewrite, and the full suite passes (16 tests, 421 subtests).

### Added
- **Long-form planning** (SKILL.md §6.12, `references/long-form-moves.md`): a nine-step planning card filled before
  the first sentence (pattern, reader and transfer, educational core, a thesis about one named artefact, a
  question list, evidence per question, what the reader knows, the disconfirming number, title last).
  - Creator moves L1 to L8: thesis scoped to one artefact; the other side stated first; a declared question
    list; one experiment per step with one metric; naive next to improved; report the number that hurts your
    claim; the thesis as a refrain with a verdict at the end; humour between claims, never inside them. Plus the
    read, pause, react loop for reviewing someone else's document.
  - The seven post patterns of *Writing for Developers* (Sarna, Dunlop), each with its slots and its trap.
  - Seven knowledge moves from *Living Documentation* (Martraire): transfer not coverage, tell only what is
    unknown, stable apart from volatile, record the rationale, one diagram one story, guided tour, known gaps.
- **Anti-slop group G, "Borrowed surface and overreach"** (`references/anti-slop.md`):
  - AS37 teaser headings and openers, judged by how the piece is consumed (scored: FAIL for chat and code prose;
    WARN for team text, where a chosen read may keep a hook title if the first screen pays it).
  - AS38 streamer slang and contempt (scored: slang FAILs for C and D; contempt FAILs for B, C and D).
  - AS39 status without evidence (scored: a status word with no run, output, count or log in the sentence).
  - AS40 pointers and waits the reader cannot follow (Read).
- **Mined eval cases m1 to m8** (`evals/cases.jsonl`): exact agent text from past replies and one agent-built
  report page, dated, with names and identifiers anonymised. Each was checked as an exact substring of its
  source by script, then judged by a separate model run with no stake in the mining.
  - Kept: m2 and m3 (AS39 scored), m6 and m6b (AS37 scored), m1 and m8 (AS39, Read), m4 and m5 (AS40, Read).
  - m9 is a labelled synthetic case for AS38. A search of past agent transcripts found
    no real streamer slang in agent prose, so no real case exists yet. The failure is reported by Thomas and
    guarded, not observed.
- `references/sources.md`: rows for Muratori, Hashimoto, the two books, and the creators as planning sources,
  each with its own V or P label. Two new "do not quote" entries.
- Privacy guard checks for session identifiers and UUID-shaped ids.

### Changed
- **Step 0 asks how the piece is consumed before anything else** (Thomas's ladder: consumer and consumption
  first, point of view and mechanics after). A new column says how each reader meets the text, and reader D is
  split into "scanned for one answer" (README, `--help`, ticket) and "chosen to read" (retrospective, design
  doc, proposal, post, slides). This sharpens the existing "pick the reader first" rule; it contradicts no other
  rule, and Hohpe's own metaphor titles are the precedent.
- §3 and §5: the creators shape the **plan** of a long explanation; their tone is at most one earned reader-B
  beat on top of a planned piece. The reader-B register row no longer lists "a hot take" or "ngl"; it allows a
  dry joke or an owned stance next to its evidence, never in a title, heading or status.
- §6.0 "Who shapes what": Theo and Prime now share a row with Muratori and Hashimoto (shape: plan; not shape:
  voice, slang, titles), and the two books have their own row.
- Case r2, the old model of good reader-B voice, opened with the label "Hot take:". It taught the exact surface
  this release retires. Its opener is now an owned stance; the evidence sentence is unchanged.
- AS4 voice-wins note: a "Hot take:" label is no longer treated as a bridge.
- The existing slang and rant checks in `score.py` now carry the AS38 tag and a few more words; no new
  duplicate check was added.

### Decisions and dissent
- m6 (a retrospective page heading: "The numbers that worried you were my sensor's fault") was ruled "taste,
  not a failure" by the judge. Thomas's rule settles it: on a retrospective the reader chose to read, a hook title
  is fine when the first screen pays it. So m6 is an AS37 WARN for reader D, and the new case m6b (the same
  heading sent as a chat status) is a FAIL.
- m2 was relabelled from overreach to unbacked status on the judge's advice; AS39 covers exactly that.
- A ninth mined candidate was dropped as garbled. A tenth, a claimed keyboard bug in a report page, was false:
  the page ships the handler. It became a design-skill eval case about checking before reporting.

### Known limits
- *Living Documentation* body text was not read; its moves are readings of section titles checked on the publisher's page (label P).
- Theo and ThePrimeagen moves rest on third-party transcripts (label P).
- No agent was run with and without this release; the tests prove the detectors, not a change in agent output.

## [1.1.0] - 2026-10-22

w-thomas is now self-sufficient: it carries its own anti-slop layer and no longer composes with `humanizer` or
`unslop`. Built test-first: the new cases and checks failed before the skill changed (44 failing subtests), then
passed after it (0 failing).

### Added
- **Anti-slop layer** (SKILL.md §7, `references/anti-slop.md`): 36 rules, AS1–AS36, in six groups (staging, rhythm,
  inflation, formatting, leftovers, wrong reader). The order is detect, then rewrite in Thomas's voice under the
  Hohpe register, readers A–E and the Craft Bar.
- **"Where his voice wins" table**: stance bridges, one corrective contrast, cited Hohpe metaphors and named
  concepts, earned reader-B informality, real warmth, number-range dashes and colons are voice, not slop.
- `score.py`: a declarative `SLOP_RULES` registry (one data row per check) with every check tagged by its AS id.
  Existing checks for dashes, filler, hedges, contrasts, slogans and article rate now carry AS ids too.
- Eval cases: one per registry rule, four slop-to-Thomas composites (a PR description, a chat status, a docstring
  and a design-doc opening), and four voice-wins cases. Rule cases assert that the named rule fires on the slop
  and stays quiet on the rewrite.
- Tests: every registry rule has a case, every scored rule is in the registry, and no file except this
  changelog and the registry's source list names another editing skill.
- **Surprises** (beyond both public skills):
  - *Surprise:* AS35 catches leftover model citation markup (`oaicite`, `turn0search0`, `[cite: 1]`) and template
    placeholders, for every reader including the journal. Taken from Wikipedia's markup sections.
  - *Surprise:* AS30 heading structure (skipped levels), from Wikipedia's "Heading errors".
  - *Surprise:* the voice-wins cases (v1–v4) act as regression tests against over-cleaning: any future slop rule
    that flags Thomas's bridges, a cited Hohpe metaphor, his one deliberate contrast or a number range fails the
    suite.

### Changed
- The skill description says w-thomas de-slops drafts itself.
- Reader A hands off to a terse brief; caveman is now stated as an optional, separate companion for readers A
  and E only.
- The k1 and c10 cases describe an over-cleaning anti-slop pass instead of a named skill.

### Removed
- The "Composition with humanizer and caveman" section, its ownership table and the conflicts table that cited
  other skills' rule numbers. Their content now lives in §7 and the voice-wins table.

## [1.0.0] - 2026-10-22

A rewrite of 0.3.0 as a standalone skill built around Gregor Hohpe.

### Added
- **Hohpe at the centre of the Craft Bar** (SKILL.md §6.1, `references/hohpe-moves.md`): selling options, Gregor's
  law and "Every System Is Perfect…" as attitude anchors, plus the twelve moves Thomas holds closest: zombies,
  machine's job, coffee shop, ramp, pirate ship, five-second test, diagram-driven design, drawing the line,
  black markets, standing in line, economies of speed, and folding a complex space (a blog section title, not a
  rule). Each has use-it-when, misuse and a verified source label.
- **Register rule** (§5): Hohpe's formal-with-wit register is the floor for readers B–D; ThePrimeagen-style
  informality is reader-B spice that must pass four tests. Attitude beats register.
- **RFC 9413 as a wording anchor** (§6.2): robustness principle, virtuous intolerance, protocol decay, active
  maintenance, applicability.
- **Tornhill's code-as-data lens** (§6.3) as a writing move for any text about a codebase or team.
- **Style versus audience** (§6.0): Lopp shapes style, Fournier shapes audience, Hohpe shapes both.
- **Surprises** (moves Thomas did not name, chosen to fit his voice):
  - *Surprise:* H17 "Architects live in the first derivative" (ch. 3): describe how a design behaves under change.
  - *Surprise:* H18 "Sketching bank robbers" (ch. 24): draft system pictures with the people who know, then redraw.
  - *Surprise:* H19 "Dissecting IT slogans" (ch. 26): answer the belief behind a slogan, not the slogan.
  - *Surprise:* RFC 9413's "broad but not unanimous" note as an honest-consensus move (§6.2).
- `references/sources.md`: one compact list of public sources with V/P/I labels and a short "do not quote" list.
- Score checks: register (slang, shouting caps, informal share in B), rant words, blame phrasing (H3), options that
  name their decision (H1, H2), pirate ship first (H5), opening-sentence length (H7), labelled diagram lines and no
  boxes-only diagrams (H9), unverified wording, and local paths in public text.
- Eval cases for every Hohpe move, register balance and private-path leaks; package tests that assert no private
  mention anywhere, history only in this file, and SKILL.md under 500 lines.

### Changed
- All examples and eval cases use neutral, public-safe scenarios.
- Craft Bar sections renumbered (§6.0–§6.11); composition with humanizer and caveman is §7 and w-thomas stays the
  final arbiter.
- Merged overlaps: Hohpe's "First, Create a Language" folds into the ramp move (H6); "Let Arrows Point" and
  "Legends Are Crutches" fold into drawing the line (H9); the Postel-style rule now points to RFC 9413 for where
  tolerance stops.
- Reader D lists tickets, wiki pages and team chat by kind, not by tool.

### Removed
- Unneeded legacy notes and redundant diff files. History now lives only here.
- Sources that fed no writing move.

## [0.3.0] - 2026-10-22

### Added
- Craft bar moves for business grounding, named UX laws and named concepts; Newman, Reilly, Enberg, CMU Database
  Group and Fowler as sources.

## [0.2.0] - 2026-10-22

### Added
- Craft bar with precision, story, liveliness, design-doc shape and plain language; composition with humanizer
  and caveman.

## [0.1.0] - 2026-10-21

### Added
- First w-thomas skill: readers A–E, sentence subject, bridges, reports, code prose, score script and eval cases.
