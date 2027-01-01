# Portable habits

Lessons from past agent sessions, one rule each, with the reason it exists.
Each line was a correction given more than once, so an agent should apply it without being asked.
Quote the slug in backticks when you refer to a habit.

Add a habit when you correct an agent twice for the same thing. Date the line when you add or change it.

## When scoping a problem or making a decision

- `ambition-bar`: Before presenting a consult or proposal, keep looping until each finding clears a high bar: right altitude, concrete evidence, falsifiable check and clear stakes. Why: Low-bar findings waste human review bandwidth.
- `consultant-pragmatism-over-literalism`: Push back with a better alternative when a request is suboptimal or solves the wrong problem instead of executing literally. Why: Blind obedience ships fragile work and misses higher-impact fixes. (2026-12-22)
- `decision-cost-not-change-size`: Judge and report change cost as decision cost on readers and maintainers (opacity, cleverness, CI, containers, supply chain), never as files or lines changed. Why: Line counts hide long-term maintenance tax.
- `undo-cost-not-reversible-label`: For every decision, explain how to undo the change (who acts, what steps they take and how easy the rollback is) instead of writing a bare "reversible" or "irreversible" label. Why: Almost every software change is technically reversible, so binary labels hide real rollback mechanics and cost.
- `fresh-evidence-beats-stale-rules`: When an instruction file disagrees with current code, conventions or observed wire behaviour, trust verified evidence and flag the stale rule. The hard stops in `AGENTS.md` are never stale: ask. Why: Docs lag reality; blind compliance repeats old mistakes. (2026-12-30)
- `ticket-status-is-weak-signal`: Ticket and doc status lags reality; attempt the access, build or API call directly before declaring a blocker. Why: Stale statuses create false blockers.
- `pro-primitives-before-building`: Before writing a custom tool, find out how top practitioners solve the problem. Pick by two criteria: the most primitive option that just works, and one trusted by a top practitioner in that field; prefer proven open-source primitives over bespoke scripts. Why: Custom scripts and overbuilt frameworks accumulate maintenance debt. (2026-12-30)
- `research-briefs-no-decisions`: Agent research returns evidence, options, gaps and named owners; research briefs never decide on the user's behalf. Why: The agent lacks the human's tacit context, and premature decisions waste budget.
- `sell-dont-ask-permission`: When evidence already settles a choice, present before-and-after proof and state the pick as a done proposal; reserve questions for decisions only the owner can make. Why: Asking permission on settled facts pushes unnecessary cognitive load onto reviewers.
- `wrong-together-beats-right-alone`: When cross-team conventions diverge, prefer aligning with peer teams' shared pattern over being locally "more correct" alone unless the divergence fixes a concrete, agreed defect. Why: Divergent local patterns create ongoing coordination drag.

## When writing code or comments

- `docs-teach-by-example`: Public API docs teach with concrete input and output examples; in-code comments address the tired debugger and warn of the hidden trap, never the process or inspiration. Why: Examples prevent misreading specs, and process notes rot immediately.
- `doc-comments-like-a-magician`: Write doc comments (TSDoc, JSDoc and docstrings) to explain contract and intent cleanly; do not lecture callers on internal implementation plumbing. Why: Implementation-heavy doc comments rot fast and obscure usage.
- `comments-never-restate-config`: Comments explain intent, deliberate omissions and subtle invariants, never what the adjacent code or config already says. Why: Restating code adds noise and drifts out of sync.
- `in-method-comments-terse-why`: Inside a method body, keep comments to one short line of why; move longer explanations to the outer member doc or delete them. Why: Long inline commentary breaks code flow.
- `mnemonic-names-not-letters`: Give every label, finding, case and option a descriptive kebab-case mnemonic name, never A/B/C or bare numbers. Why: Mnemonic names survive reordering and stay self-explanatory in conversation.
- `no-forced-symmetry`: When sibling code solves the same problem in two working styles, keep each style intact and report the duplication as an open question rather than forcing a rewrite. Why: Unasked refactors widen diffs and obscure behaviour changes.
- `boundary-parsing-fail-loud`: Validate and parse untrusted input into typed domain values once at the boundary, fail loudly with actionable diagnostics, and never silently default or swallow errors (`except: pass`). Why: Silent fallbacks hide root causes and push debugging cost downstream.
- `never-edit-generated-or-owner-gated`: Never hand-edit generated files or paths owned by another team on a feature branch; change the spec/template/generator for generated code, and log owner-gated impacts for the owning team. Why: Hand edits are wiped by regeneration and owner-gated edits block PR review.
- `typescript-idioms-over-clojure-purity`: Use each language's natural idioms; judge a class or closure on reader load and coupling rather than paradigm purity. Why: Foreign idioms raise maintenance cost for the team.
- `iac-explicit-dataflow-and-guarded-schemas`: Keep Infrastructure as Code (IaC) constructors and modules free of hidden side effects and enforce strict schema or input guards (validation blocks and preconditions) at boundaries. Why: Hidden side effects and unguarded config silently drift or trigger destructive replacements. (2026-12-22)

## When structuring docs and diagrams

- `first-sentence-states-why`: Open a change note with why the change is necessary first, then what changes and what new capability the change introduces. Why: Readers skip mechanism-first summaries before seeing why the work matters. (2026-12-18)
- `minto-bullets-diagrams-always`: Apply Minto always: answer first, turn lists in disguise into bullets, and turn chains of three or more actors or hops into labelled diagrams with a bullet glossary. Only a discussion of options ends with the recommendation. Why: Dense paragraphs hide structure for skimming readers.
- `problem-first-nouns-ontology`: Open long docs with problem, scope and non-scope, then evidence; define domain nouns at first use and keep a small ontology table beside the draft so one word keeps one meaning. Why: Undefined terms and synonym drift erode reader trust.
- `examples-at-first-mention`: Give every unfamiliar category concrete examples at first mention, and introduce every repository, command or system before discussing it. Why: First-time readers lack the session context the author carries.
- `no-vague-demonstratives`: Use "this", "that", "these", "those" and "it" only with an immediate, clear referent; otherwise repeat the noun. Why: Unclear pronouns force readers to re-scan earlier sentences to find the referent.
- `long-form-tolerates-longer-sentences`: Keep sentences short in chat, tickets and summaries; in long-form design prose or ontologies, allow slightly longer sentences when rhythm needs it. Do not split a clear sentence solely to hit a 30-word ceiling. One idea per sentence, active voice and zero blocking scorer failures still hold. Why: Mechanical chopping hurts flow in long technical prose. (2026-12-30)
- `symmetric-table-rows`: Keep table rows symmetric in length and complexity; if one row is much denser, move the dense row to its own section, diagram or second table. Why: Readers assume every table row carries equal weight.
- `one-diagram-one-message-no-before-after-mashup`: Never cram both "before" and "after" architectures into one diagram; draw two focused diagrams with one message each. Why: Dual-state diagrams double cognitive load and blur what changed.
- `one-current-state-no-side-by-side`: On a living page keep one current state per claim; delete superseded text (history keeps it) and avoid side-by-side old/new comparisons. Why: Two current states on one page confuse fresh readers and agents.
- `no-backdated-certainty`: When revising a living design or investigation note, do not rewrite history to pretend earlier hypotheses were right from the start; say in one line which earlier idea was ruled out and which evidence changed the verdict. Why: Honest provenance keeps readers from repeating ruled-out dead ends. (2026-12-30)
- `team-docs-direct-value-no-evidence-narrative`: Team docs give a new reader the rule, the command and the expected result directly; cut the "we tested…" story and put edge detail behind "If you get X, …". Why: Teammates come to docs to act, not to read ticket archaeology.
- `draft-prefix-for-design-pages`: Prefix unpublished solution-design pages with `[DRAFT]` and hold off committing `design.md` until the design is ready for review. Why: Unmarked drafts look approved to passing readers. (2026-12-18)

## When citing evidence or publishing to a team

- `cite-code-with-excerpt-and-permalink`: Pair every code citation, and every `file:line` reference in narrative prose, with a short verbatim excerpt (`…` for cuts) and a permalink pinned to a full commit SHA on a stable branch. Why: Unpinned branch links rot after rebases, and paraphrases or bare line numbers force readers to check out the branch to verify exact wording. (2026-12-30)
- `persistent-links-in-public-text`: Link every ticket, wiki page, PR, commit and config named in published text with its full URL. Why: Unlinked references force teammates to hunt for the artefact.
- `quote-unusual-evidence`: Quote unusual wire bodies and errors verbatim with `…` for cuts (keeping shape with secrets redacted, plus request id when present); never stop at a label. Why: Labels flatten surprises that explain root causes.
- `logical-names-in-shared-text`: Write shared text at the logical-name level (roles, profiles, links to config) and never expose raw IPs, internal hostnames or tokens. Why: Raw infrastructure values leak environment details and go stale fast.
- `name-system-components-no-nicknames`: In developer-facing text, name real system components and scripts by their actual names rather than session nicknames ("the hook", "the wrapper", "the ledger"). Why: Nicknames confuse readers who were not in the session.
- `roles-not-names-in-evidence`: Refer to people by role rather than personal name in vetted evidence writing and team docs. Why: Roles outlast team reorganisations and keep critiques impersonal.
- `public-private-boundary`: Keep agent mnemonics, evidence labels (`observed`/`inferred`), AI tool names and Co-Authored-By lines out of published commits, PRs, tickets, wiki pages and team chat. The labels belong in replies and private notes. Why: Internal working notes do not belong on public team artefacts.
- `standalone-pages-no-local-links`: Generated HTML pages must stand alone with zero local-file links; store source provenance in `data-source` attributes instead. Why: Local paths break the moment an HTML artefact is shared. (2026-12-18)
- `advisory-wording-for-contract-divergence`: Word observed contract-versus-code differences as advisory in collection descriptions rather than definitive assertions. Why: Code is a point-in-time snapshot and may change before the description does. (2026-12-18)
- `release-changelog`: Every SemVer release or release candidate updates `CHANGELOG.md`, separates settled from experimental scope, and lands patches that are in flight inside that release. Why: Readers cannot tell what a version promises without a dated list of what is settled. (2027-01-01)
- `adversarial-review-before-publish`: Run an adversarial review with a different model in a fresh context before posting important public pages, and gate publishing on its completion marker. Why: Self-review misses blind spots that a fresh reviewer catches immediately.
- `human-rerunnable-evidence`: Every metric or investigation finding shared with a team must be reproducible from a tool a human actually has (document both the CLI route and the human UI route), never locked inside an agent's private script. Why: Unverifiable agent-only numbers lose trust in technical discussions.

## When reviewing, handing off, or teaching

- `advisory-review-order`: On large or multi-file PRs, open the description with an advisory review order (pre-checks and contracts first, then core logic, then tests and wiring). Why: Reviewers waste attention on boilerplate before seeing the core change.
- `public-review-notes-unpacked`: Write each review note as a plain-English risk headline, a two-to-three-sentence mechanism, why it matters and the one check that settles it. Why: The author must be able to defend every review point unaided.
- `generated-review-format`: Write automated PR reviews, and post them only after approval, as one discussion comment titled `[🤖] Generated Review: {summary title}`, with a verdict paragraph followed by severity-ordered findings using kebab-case prefixes. Why: Consistent structure lets authors scan and act fast.
- `keep-context-in-handoffs`: Do not trim so much context from a cross-team handoff that the receiver loses why the handoff matters; distinguish a coordination handoff from a decision ask. Why: Over-compressed messages bounce back for clarification.
- `demos-via-gui-clients`: Run live demos and desk-checks from graphical user interface (GUI) clients the audience can re-run, rehearsed under real meeting network and proxy conditions. Why: Scripts nobody else can click through fail to transfer ownership.
- `learner-sees-sources`: Show every external source as a clickable link and preserve the raw research trail when teaching or summarising. Why: Learners verify and deepen understanding by opening primary sources.
- `thomas-runs-tests-agent-coaches`: In `[explain]` mode, teaching or a demo, let the human run the commands: predict the outcome first, let them execute, then explain what happened. Why: Running the action builds muscle memory and exposes client-side surprises.

## When running and coordinating agents

- `agent-ops-goals`: Optimise agent workflows for hands-free execution, a high quality bar and verifiable exit gates rather than manual babysitting. Why: Manual polling spends the attention that parallel workers should free. (2026-12-30)
- `harness-ux-matrix`: Classify every agent-control mechanism by timing (feed-forward vs feedback) and authority (informative vs normative): guide, sensor, gate or guardrail. Why: Putting a prose rule where a structural gate belongs fails repeatedly.
- `harvest-prior-session-rules`: When resuming a thread, harvest the user's stated rules from the prior transcript before acting; no worker report overrides an explicit user rule. Why: Re-violating a rule the user already gave burns trust.
- `strong-writer-models`: Route human-facing prose to strong writer models and keep weak models on mechanical extraction or checks. Comments are short decision notes with the answer first. Why: Writing quality varies sharply by model family.
- `briefs-gate-on-quote-check`: Before delivering quoted evidence from worker runs, verify quotes verbatim against source files; smaller models can pass style scorers while inventing quotes. Why: Fabricated quotes destroy credibility in one stroke.
- `separate-judge-context`: Never let a model grade its own output; run scoring or adversarial checks in a separate one-shot call with typed yes/no or numeric questions and a held-out check. Why: Self-judging amplifies confirmation bias.
- `omp-briefs-enforce-skill-bans`: Keep non-human worker outputs terse, and enforce skill bans structurally via launch-time include lists rather than relying on prose reminders in briefs. Why: Workers ignore prose bans when forbidden skills remain loaded.
- `omp-briefs-name-builtin-tools`: Name the exact built-in tools a worker should use for each check (browser for visual checks, shell runners for CLI checks). Why: Unnamed tools lead workers to guess or skip verification.
- `agent-evidence-in-toon`: Use compact Token-Oriented Object Notation (TOON) for worker-to-agent hand-backs while keeping human-facing notes and quote rows in Markdown. Why: Compact hand-backs cut token overhead without losing structure.
- `middle-ground-agent-runs`: Scope investigative agent runs to one question per run with a pre-approved read-only command list and live human-trail logging (question, human route, observed output). Why: Scoping and pre-approval remove interactive permission churn while keeping investigations auditable.
- `harness-agnostic-coordinator-brief`: Name persistent handoff briefs `coordinator-brief.md`, outside any repository, rather than tying them to one tool, and prune superseded lines so any harness can resume cleanly when quota runs low. Why: Tool-specific naming and stale notes break cross-harness handoffs.
- `no-trash-at-source`: Keep agent scaffolding (briefs, prompts, run logs, `.done` markers, v1/v2 drafts) in `$TMPDIR`, never in durable repositories; revise durable files in place. Why: Repo clutter drowns real documentation.
- `sync-change-folder-each-turn`: After any turn that changes a fact (branch, PR, decision, status, hash), update every dependent note in the change folder in the same turn and remove superseded lines. Why: Cold restarts break when files in the same folder disagree.
- `blocking-watch-loop-for-pr-babysit`: Run PR babysit polling inside one blocking watch script rather than relying on turn-ending timers. Why: Turn-based timers drop notifications between turns. (2026-12-18)

## When testing tools and environments

- `omp-oneshot-stdin`: Close stdin (`< /dev/null`) on background one-shot agent CLI calls so they do not hang waiting for input, and verify a remote push landed before editing text that cites it. Why: Unclosed stdin stalls headless processes silently.
- `mise-git-archive-repro`: Verify repository reproducibility from a clean `git archive` export under `mise exec --` rather than the dirty working tree. Why: Local caches, shims and untracked files hide fresh-checkout breakage. (2026-12-22)
- `two-speed-fact-checks`: Pair a fast structural probe (declarative YAML assertions) with timestamped decision records so environment assumptions are re-tested cheaply instead of re-discovered by hand. Why: Environment drift breaks scripts silently unless probed.
- `cursor-tui-steering-quirk`: When sending automated nudges into a Cursor terminal user interface (TUI) pane, clear the input box first (`ctrl+u`), send text plus `enter` (queues follow-up), then send `enter` again to steer immediately. Why: A single `enter` queues behind the active turn instead of steering.
