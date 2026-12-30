# Code as data: reading a repository for culture, context and narrative

**Load when:** Thomas asks where the risk, cost or churn is in a codebase; asks why parts of the system change together; asks who knows what (ownership, onboarding); prepares a refactoring priority list; or asks how architecture and team structure relate (Conway).
**Status:** draft v0.1. Read-only. Not tested against any agent. Language-neutral.

## Source and labels
- **Books:** Adam Tornhill, *Software Design X-Rays: Fix Technical Debt with Behavioral Code Analysis* (note the plural "X-Rays"), Pragmatic Bookshelf, March 2018, ISBN 978-1-68050-272-5 (P1.0 first printing 2018/03/06). Earlier book: *Your Code as a Crime Scene*, Pragmatic Bookshelf, March 2015, ISBN 9781680500387, 218 pages, out of print.
- **`verified-from-source`:** the **chapter and section titles** (Pragmatic Bookshelf page and O'Reilly table of contents), the publisher's description and Q&A, the free **introduction PDF** (media.pragprog.com, read in full), and the **Code Maat README** (github.com/adamtornhill/code-maat, read). **I cannot read the full book.** So "verified" below means: the *named technique exists in the book*, or *a fetched source states the stated fact*. Anything about *how well it works* or *what the book concludes* is `my-inference` unless a quote is given.
- **`my-inference`:** elaboration, thresholds I suggest, the "what it does not prove" lists, and the link to Thomas's work.
- **Commands:** the `git log` format in the next section is **verified from the Code Maat README**; the other commands I **ran on a small test repository on the box** (git 2.47.3), so they work as written, but results on a real repo are not verified.

## Rules for the agent (apply to every item below)
1. **Read-only.** Only `git log`, `git shortlog`, `git ls-files`, `git show` and file reads. No checkout, reset, rebase, commit or push. (Hard stops in `AGENTS.md` stay on.)
2. **Local only.** Do not send history, author names or paths to an outside service.
3. **A finding is a question, never a verdict.** Use the template in "Turn a finding into a narrative question".
4. **No leaderboards of people.** Aggregate by module or team. Tornhill has an appendix titled "The Hazards of Productivity and Performance Metrics" (title verified; I did not read it). My reading of why: ranking people with this data changes behaviour and destroys the data source (his section title: "Adaptive Behavior and the Destruction of a Data Source").
5. **Say the window and the filters** every time: "since 2026-01-01, excluding vendor/, bots, generated files".
6. **Name the pattern in one line** (thinking-partner mode) and connect it to something Thomas knows. See "Tie-in".

## Getting the data (verified format)
```
git log --all --numstat --date=short --pretty=format:'--%h--%ad--%aN' --no-renames --after=YYYY-MM-DD
```
This is the Code Maat input format (README). `--numstat` gives added and removed lines per file per commit; `--no-renames` avoids rename pairs. Add `--no-merges` to avoid double counting merge commits (my addition). To drop noise, add a path exclusion at the end, e.g. `-- . ':(exclude)vendor' ':(exclude)*.lock'` (git pathspec; tested). Code Maat's README says its defaults are: min revisions 5, min shared revisions 5, min coupling 30%, max changeset size 30 (verified); treat these as starting points.

**Pitfall (tested):** `git shortlog` with no revision waits for standard input when not run in a terminal. Always pass `HEAD`: `git shortlog -sn --no-merges HEAD -- path`.

A helper that wraps all the queries below read-only: `tools/xray_readonly.py REPO {hotspots|coupling|ownership|age} [--since DATE]` (tested on a synthetic repo only).

## The named techniques
Each: **Term** (source label) · **Directive** · **Query** · **Shows** · **Does NOT prove** · **Question**.

### 1. Hotspot = change frequency × complexity · `verified-from-source` (section "Prioritize Technical Debt with Hotspots", ch.2)
- **Directive:** before proposing refactoring, rank files by how often they change *and* how complex they are. Refactor the overlap first; leave complex code nobody touches.
- **Query:**
  ```
  git log --since=2026-01-01 --no-merges --no-renames --name-only --pretty=format: | sed '/^$/d' | sort | uniq -c | sort -rn | head -20     # revisions per file
  git ls-files | xargs wc -l | sort -rn | head -20                                                                                   # size, a crude complexity proxy
  ```
  Join the two lists (`tools/xray_readonly.py REPO hotspots` does `revisions × lines`). Lines of code is a **stand-in** for complexity (`my-inference`); use a real complexity measure if the team has one.
- **Shows:** where attention has gone and where the next change is likely to land.
- **Does NOT prove:** that the file is bad. A busy file may be the product's core, a registry, or a config that *should* change often. Size is not complexity. Bots, formatters and mass renames inflate revisions.
- **Question:** "File X is in the top 3 for both churn and size since January. What is it for, and does a change here usually mean one thing or several?"

### 2. Complexity trend · `verified-from-source` (section "Evaluate Hotspots with Complexity Trends")
- **Directive:** for a hotspot, look at whether it is getting bigger or simpler over time, not just its size today.
- **Query (my construction, tested on the test repo):**
  ```
  for c in $(git log --since=2026-01-01 --format=%h --reverse -- path/file); do
    echo "$(git show -s --format=%cs $c) $(git show $c:path/file | wc -l)"; done
  ```
  Lines over time is a **proxy**. Whether Tornhill uses a particular proxy such as indentation is **not verified by me**.
- **Shows:** growth by accretion versus a stable or shrinking file.
- **Does NOT prove:** causes. A file can grow because the feature grew.
- **Question:** "This file grew by 40% in 3 months while the feature list grew by one. What was added around it?"

### 3. Change coupling (coupling in time / temporal coupling) · `verified-from-source` (ch.3 "Coupling in Time: A Heuristic for the Concept of Surprise"; "Detect Cochanging Files"; Code Maat README "logical coupling")
- **Directive:** find files that keep changing in the same commit without an obvious dependency. They hint at a hidden dependency, a copy-paste, or a boundary in the wrong place.
- **Query:** co-change counts over commits with at most 30 files (README default). Use `tools/xray_readonly.py REPO coupling` or the same log format. Coupling degree = shared commits ÷ average revisions of the two files (`my-inference` of the README's "degree"; the README shows e.g. a 78% example).
- **Shows:** surprise: "why do these change together?".
- **Does NOT prove:** a defect. Test file and production file *should* co-change. A big "update everything" commit, a squash merge, a ticket that touched many things, or a formatter run creates false coupling. Absence of coupling can mean small commits that split related changes.
- **Question:** "`invoice.py` and `ledger_export.py` changed together in 14 of 17 commits. Is there a rule that lives in both?" Link to Hard Parts static vs dynamic coupling (already in the glossary): change coupling is evidence of coupling the code does not show.

### 4. Technical debt interest · `verified-from-source` (ch.2 "Measure Interest Rates"; ch.1 "Why Technical Debt Isn't Technical")
- **Directive:** talk about debt in terms of *where it costs you now* (cost of change in hot areas), not an abstract total.
- **Query:** the hotspot list is the proxy. Add `git log --since=… --format=%cs -- file | wc -l` per month to show the rate.
- **Shows:** a ranked, explainable list, usable with the penthouse floor (see Tie-in).
- **Does NOT prove:** a money figure. Do not invent one. Tornhill's chapter "The Perils of Quantifying Technical Debt" (title verified) warns against false precision; I did not read it.
- **Question:** "If we only pay down debt where the interest is highest, these 3 files are the candidates. Is that where you feel the pain?"

### 5. Knowledge map and code ownership · `verified-from-source` (ch.7 "Code Ownership and Diffusion of Responsibility"; publisher text "automatically create knowledge maps of your system based on actual code contributions"; Code Maat README `entity-ownership`)
- **Directive:** for a module, show who has been doing the changes, as shares, to answer onboarding and continuity questions.
- **Query:** `git shortlog -sn --no-merges HEAD -- path/` for counts; `tools/xray_readonly.py REPO ownership` for main-author share by lines changed.
- **Shows:** concentration (one main author) or diffusion (many small contributors).
- **Does NOT prove:** who *knows* the code. Reviewers and designers leave no commits. Name changes, shared accounts, pair programming (one author on the commit), squash merges, bots and a reorganised repo distort it. Ownership by commit count is not responsibility.
- **Question:** "93% of recent changes to the billing adapter come from one author. Is that a deliberate specialism or a continuity risk, and who else reviews it?" **Never** name a person as "the problem". Use the author mapping Thomas gives you; do not guess identities from git emails.

### 6. Conway's law and social groups · `verified-from-source` (ch.7 "Beyond Conway's Law", "Social Groups: The Flip Side to Conway's Law", "Analyze Operational Team Boundaries"; also in glossary)
- **Directive:** compare module boundaries with who actually changes what. Ask whether the structure matches the teams or fights them.
- **Query:** ownership table (above) grouped by team using Thomas's own team mapping. Without a mapping, stop and ask; do not infer teams from author names.
- **Shows:** modules touched by many teams (coordination cost) or one team owning two unrelated areas.
- **Does NOT prove:** that the org chart is wrong. Cross-team change can be healthy (shared platform, migration). Ownership lists age fast.
- **Question:** "Three teams changed `shared/validation` this quarter. Is that a platform everyone is meant to use, or a gap where nobody owns the rule?"

### 7. Code age · `verified-from-source` (ch.5 "The Principles of Code Age", "Stabilize Code by Age"; Code Maat README `age`: last-change date in months)
- **Directive:** classify files by time since last change: stable old, recently stable, young and active.
- **Query:** `git log -1 --format=%cs -- file` per file, or `tools/xray_readonly.py REPO age`.
- **Shows:** which parts are stable (a good base) and which are still moving.
- **Does NOT prove:** quality. "Untouched" may mean working well or abandoned (Tornhill lists "Catch the Absence of Change" as a topic; I did not read it). Deleted files and renames appear in the output until filtered.
- **Question:** "This package has not changed in 14 months and is used by everything. Is it finished, or is it frozen because nobody dares?"

### 8. Trend and deviation over time · `verified-from-source` (ch.10 "Detect Deviating Evolutionary Patterns"; "Catch the Absence of Change")
- **Directive:** compare the same metric across windows (this quarter vs last). Report a *change* in pattern, not a snapshot.
- **Query:** run the hotspot or churn query with two `--since/--until` windows.
- **Shows:** new hotspots, cooling ones, a sudden coupling.
- **Does NOT prove:** cause. A release, a reorganisation, an incident or a holiday explains many shifts.
- **Question:** "`reports/` churn tripled after March. What happened in March?"

### 9. Commit messages as accounts · `verified-from-source` (*Your Code as a Crime Scene* publisher text: "use commit messages as eyewitness accounts")
- **Directive:** read commit messages around a hotspot to hear *why* people changed it (bug fix, feature, workaround).
- **Query:** `git log --since=… --format='%cs %s' -- file | head -40`; count messages with "fix" as a rough signal (`my-inference`, noisy).
- **Does NOT prove:** accuracy. Messages are incomplete, terse or templated.

### 10. Code health score · `verified-from-source` for the existence of CodeScene's metric (CodeScene docs); **not** a book concept
- **Directive:** mention only if the team already uses CodeScene. Do not compute your own and call it "code health".

## What the data cannot see (read before trusting any finding)
`my-inference`, except where tagged. Tornhill has a section "Know the Biases and Workarounds for Behavioral Code Analysis" (title verified, text not read). Typical distortions:
| Distortion | Effect | Mitigation |
|---|---|---|
| Bots (dependency updaters, formatters) | Inflate churn and ownership | Exclude by author or path; say you did |
| Mass renames and moves | Break history; fake coupling | `--no-renames` for coupling; `--follow` for single-file history |
| Generated or vendored code | Fake hotspots | Exclude paths |
| Squash merges and giant commits | Fake coupling, hide author | Cap changeset size (README default 30); prefer pre-squash history if available |
| Shared accounts, pairing, `Co-authored-by` | Wrong ownership | Note it; use Thomas's mapping |
| Short window, or history reset by a migration | Noise or false calm | State the window; ask about migrations |
| Correlation | Co-change is not cause; churn is not quality | Present as hypotheses |
| Consultant and contractor identities | Ownership looks fragmented | Ask for the mapping |
| People data | Surveillance risk | Aggregate, local, no rankings, no individual targeting |

## Turn a finding into a narrative question
Template (one question, not a report):
> **I see:** <metric, window, filters>. **It could mean:** <2–3 stories, including a boring one>. **I can't tell from git:** <what's missing>. **Question for you:** <one question that only you can answer>.

Never write: "X is the problem", "this team is slow", "this person owns this". Prefer: "this is where the history points; what's the story?"

Example: *I see 14 shared commits out of 17 for `invoice` and `ledger_export` since January (tests excluded). It could mean one rule lives in both places, a generated file, or a feature that always touched both. I can't tell from git which. Is this deliberate?*

## Tie-in with Thomas's other material
- **Thinking-partner naming line:** `Problem: change coupling (Tornhill, X-Rays): these files change together, so check the boundary before you add a third.` One line, then continue. Use only glossary terms.
- **Connect note (at most 3 lines, Partner mode, at a pause):** `Concept: hotspot` · `Maybe missed: size is a proxy for complexity` · `Test yourself: which of these top-3 files is complex but cold?`
- **Architect Elevator (Hohpe):** the hotspot map is a translation tool between floors. Tornhill's introduction says the techniques "bridge the gap between developers and business-oriented people by highlighting the cost of technical debt" (verified, intro PDF). For the penthouse show 3 areas and a cost story; for the engine room show file names and coupling pairs.
- **Newman, *Building Resilient Distributed Systems*:** change coupling is evidence for blast radius and hidden dependencies; the "hexagonal model for sociotechnical systems" (people, culture, goals, technology, processes, external factors) is the reason to add the social view next to the technical one; cognitive debt is the cost when ownership is concentrated or lost. Link is `my-inference`.
- **Seemann (fits in your head):** a hotspot method that is also long is where the chunk limit (Miller/Cowan) hurts most; Tornhill's chapter 4 has "Turn Hotspot Methods into Brain-Friendly Chunks" (title verified).
- **Refactoring partner:** the hotspot list is the input to "refactor where the interest is".
- **Postel rule:** state the filters and assumptions you applied (conservative in output).

## Not when
- Small or new repositories (a few dozen commits): the numbers say little. Say so.
- Squashed or rewritten history: say what is lost.
- Thomas asked for a quick code change: do not run an analysis unprompted.
- Monorepo with unrelated teams: scope to a path first.

## Evals
`evals/code-as-data-lens.cases.json`: 5 should-trigger, 5 should-not-trigger. Soft checks.
