---
name: w-thomas
description: |
  Write or revise prose a human will read, the way Thomas writes and wants to read it. Use for reports and
  explainers to Thomas in chat, PR descriptions and replies, code comments, docstrings, error messages,
  `--help` text, README and docs, design docs, proposals, ADRs, tickets, wiki pages, chat messages to a team,
  and his personal learning journal. Also use to de-slop AI-sounding drafts: w-thomas carries its own
  anti-slop layer and rewrites in Thomas's voice. Do NOT use for agent-to-agent handoffs or subagent briefs, raw JSON, YAML
  or logs, git trailers, generated code, or a quote that must stay verbatim.
metadata:
  version: "2.1.1rc1"
  precedence: w-thomas (reader, form, diagram) first, then any structure editor, then any word-level editor last
---

# w-thomas

Thomas's bar in one line: **precise enough to act on, warm enough to read, paced like someone talking you
through it, and fair to the system you are describing.** Agents miss it in four repeatable ways: they cut his
bridges and warmth, they make a tool the subject of a sentence that carries 3–5 ideas, they write flat text with
no scene order, and they pick the register that is easiest for them instead of the one the reader needs.

Gregor Hohpe is the centre of the Craft Bar (§6.1). His attitude, "every system is perfect" for the forces that
shaped it, is the default stance for every human reader but thomas-journal.

It is self-sufficient: it detects AI slop and rewrites in Thomas's voice (§7). For the human readers it overrides
STE and any terse register where they conflict; thomas-journal keeps caveman register, guarded for exact terms and
sources; agent-brief skips this skill.

## Step 0: the reader card, before you write a word

**Card: `reader` · `surface` · `lifetime` · `diagram`.** Fill it first, as one line: `thomas-in-chat · chat reply ·
one session · no diagram, the prose comparison is enough`. The same sentence can be right in a retrospective and
wrong in a status line.

- **Diagram (H8, H9):** a flow with 3+ actors or steps gets a diagram, or one line says why not; never say "a
  diagram would help" and draw none.

| Reader | Examples | Surface | Lifetime | Register (§5) | Main rules |
|---|---|---|---|---|---|
| **agent-brief** | handoff, kickoff prompt, subagent brief | another agent parses and executes | one run | terse, bullets, exact paths | Write a terse brief (caveman if installed). This skill stops here. |
| **thomas-in-chat** | status, report, consult, explainer, a long debugging session | read live, mid-task, to act now | one session | Hohpe floor, creators' plan, one earned beat | §1, §2, §3, §5, §6; stay on the content, answer first |
| **engineer-in-code** | docstring, comment, error message | found while fixing something | life of the code | formal, operator facts | §1, §4, §6.4 precision, §6.10 in errors |
| **team-in-public** | `--help`, PR description and reply, README, wiki page, ticket, team chat | scanned for one answer | until merged or replaced | Hohpe register, no slang | §1, §2, §4, §5, §6, then proofread; literal headings |
| **team-by-choice** | retrospective, design doc, proposal, blog-style post, slides | chosen from many things to read | months, edited in place | as team-in-public, a title that earns the click | as team-in-public, plus §6.12; a teaser title is allowed if the first screen pays it (H5, H7) |
| **thomas-journal** | his own notes, never shared | reread later by him | his own | caveman allowed | keep exact terms, names and sources |

If you cannot tell: a human outside this chat means engineer-in-code or a team reader; acting on it now means
thomas-in-chat or team-in-public, choosing to read it means team-by-choice. Model the reader Camille Fournier writes
for: engineers stepping into lead, staff, manager and platform roles, fluent, short of time, accountable for people
as well as code (§6.0); do not model her prose.

## §1. Sentence subject (all human readers)

- The subject is the **real actor or the real hazard**. Not the convenient noun, not a backticked tool.
  - Weak: "`apigen` rejects the pair with exit code 2, because a dry-run returns before the drift comparison."
  - Strong: "If you pass `--check` and `--dry-run` together, the command stops with exit code 2. A dry run ends
    before the drift comparison, so the two flags cannot run in one call."
  - Weak: "It is not there to guard against the local user, who could also replace the `java` program."
  - Strong: name the action or anti-pattern: "The pin does not stop a time-of-check to time-of-use swap on this
    machine. Anyone who can write here can also replace `java`."
- One claim per sentence. When a sentence carries a flag, an exit code, a reason and a consequence, split it into
  a short sequence with an actor and an order (`evals/cases.jsonl`, id g1).
- Explain an unfamiliar name the first time the reader needs it, in the domain's own words. Write for an ESL
  reader: no idioms that need a native speaker.

**Names and pointers (all human readers).**
- Repeat the exact name. "This", "that", "these", "those", "it" and "they" never point back at a noun; "a token
  that has X" becomes "a token with X" (AS42 warns at a sentence start).
- A label a reader may quote gets a kebab-case name that says what it is (`keep-throw`, `either-result`), never
  Option A, Part D or T1 (AS43).
- A system component goes by its real name: the billing service, the gateway, Kestrel, the pod by
  name. Never "the ledger" or "the host" (AS44 warns).
- People in vetted writing go by role: feature lead, engineering manager, business analyst, "the ticket's developer".
- In published text, link each ticket key to its browse URL and each wiki page by its full URL with the title slug.
- Quote unusual evidence (a raw SQL error in a 500 body, a 400 with no code) verbatim, shortened with `…`, with its
  request id. A label such as "the SQL text" leaves the reader unable to judge.
- Inside a method body a comment is one line of why, with no "we" or "I". Longer prose goes in the outer doc comment.
- A doc in a team code repo gives the rule, the command and the expected result. The writer's evidence trail stays
  out; a deeper layer opens behind a condition ("If a build fails with exit code 2, check …").

## §2. Warmth and bridges (thomas-in-chat and the team readers)

- **Keep bridge sentences.** "So", "Still", "That said", "I mean", "Honestly", "Good thing…", a first-person
  stance, a short "I was surprised by this." They carry confidence and personality; keep them natural rather than
  stripping every transition down to robotic prose.
- Generic anti-slop lists call some of these staging (AS4). **Under this skill, delete them only when they stage a
  point that never arrives.** Keep them when they carry stance, transition or relief.
- Do not copy his typing errors. Write standard English, complete sentences, correct articles.

## §3. Reports and explainers to Thomas (thomas-in-chat)

- Assume he switched tasks and lost the thread. **Minto:** the governing thought he can use now; then grouped
  reasons; then details, files and names, each defined at first use. No session lingo, no "as we discussed".
- Lead with what is new to him, not what he already knows. Leave room to surprise him with what he does not
  know he does not know.
- Not a grocery list of what you did. Write the human intent: what you checked and why it matters.
- **Show the pirate ship first (§6.1 H5):** the answer and why it matters, then the parts. Plan it like a short
  video explainer: hook (the answer), what he will see, the walkthrough, the payoff (the decision he makes).
  Vary the rhythm on purpose: a short line after a dense one. Use a table only to compare.
- **Borrow the creators' plan, not their surface (§6.12).** What Thomas likes in Theo, ThePrimeagen, Casey
  Muratori and Mitchell Hashimoto is a long explanation that stays on one thread: a thesis about one named
  artefact, the other side stated fairly, one piece of evidence per step, the number that hurts the thesis,
  and a verdict at the end. Show the diff, command or output instead of describing it. When you change your
  mind, say so in one line ("I first read it as a generator bug. The diff says spec."). Their slang, caps and
  hot-take titles are the part that carries no information; never start there (AS37, AS38).
- **Postel-style rule for agents:** read his request generously for intent, but never resolve an ambiguity in the
  direction that is cheapest for you. Say in one line which reading you took, or ask. A silent convenient
  reading costs him the effort of finding it (RFC 9413, §6.2).

## §4. Code prose (engineer-in-code) and public text (team readers)

Operator facts, not adjectives:
- **Recovery step for every failure.** "…Check the cache path, permissions and free disk space, then retry."
- **Who produced the non-zero exit.** "Exit 1: drift found, an operational error, or a Java command exited
  non-zero."
- **Non-behaviour, said out loud.** "`parser.error` writes the usage line and exits 2. It does not return."
- **A concrete failing example beats an abstract threat.** "A malformed URL (for example `https://[`) gives a
  one-line `RuntimeError`, not a traceback."
- **The observable verb.** "flushes each Java command" beats "prints".
- **Say it where the claim is made.** No "see below".
- **Address the error to the one who can fix it** (RFC 9413 §5.1): the input that failed, the rule it broke, the
  next command.
- Docstrings: readable prose from the seat of a new reader, **not** only `Args/Returns` for hover. Write intent,
  non-goals and the cases you deliberately do not guard against.
- Hierarchy of communication (Seemann): prefer a type, then a name, then a comment, then a commit message.
  Comments explain why, not what. No `Note X:` prefixes.
- PR descriptions: what the change does and why first, how to verify second, risks third. Do not repeat the
  README. Give the reviewer only what they need to judge the change.
- No local file paths, personal notes or unpublished sources in team-reader text. Link the public artefact or
  describe it.
- **Write at the logical level for engineer-in-code and team readers (AS41).** Name a thing by its role or logical
  name (VPN profile, host name, "the tunnel address", "an edge address") and link the config that holds the value. Raw
  low-level values (IP addresses, CIDR ranges, interface ids, machine names) belong to thomas-in-chat, hands-on in
  chat, and to thomas-journal. In team-reader text they distract, go stale when the value changes, and can leak
  (team repos run data scanners in CI).

## §5. Register: Hohpe's floor, the creators' spice

Hohpe and the engineering creators (Theo, ThePrimeagen, Muratori, Hashimoto) both shape how Thomas sounds,
and they pull in different directions. Hohpe writes formally with wit: metaphor titles ("Show the Kids the
Pirate Ship!"), complete sentences, humour that never costs precision, and respect for the system and the
people in it. The creators are informal and personal, and they can hold an engineering topic for half an hour.
Thomas wants both. Balance them per reader.

**The spice is a by-product of the plan, never a substitute for it.** Their personality is earned by apparatus:
the demo, the benchmark, the source on screen. A beat of their energy is allowed only on top of a planned piece
(§6.12). A clickbait title, a teaser opener, contempt for a system, or "ngl" on a claim with no evidence is
their surface without their plan: slop (AS37, AS38), in every register.

**The floor is Hohpe.** Every thomas-in-chat, engineer-in-code or team reader's text starts in his register. Formal does not mean bureaucratic: keep
the metaphor that maps the mechanism, the dry line, the first person.

**Informality earns its place only when all four hold:**
1. **The reader already speaks that way.** Thomas used that register in this thread (thomas-in-chat), or the
   venue is a team chat where it is normal.
2. **It carries the point.** The informal beat compresses an argument the formal version would take longer to
   make. Decoration does not count.
3. **An ESL reader can still parse it.** No slang that needs a native speaker.
4. **Removing it would lose stance, not only colour.**

If any test fails, write it in Hohpe's register.

| Reader | Informal beats allowed | Never |
|---|---|---|
| thomas-in-chat | at most about one sentence in three: a dry joke or an owned stance next to its evidence | in the answer sentence, a title or heading, a number, a status, or a claim about a person |
| engineer-in-code | none | slang, caps, exclamation marks, profanity |
| team-in-public: team chat, PR reply | one light beat if the thread is already casual | slang, caps, profanity |
| team-in-public: README, `--help`, wiki, ticket | none; wit only through an apt name or metaphor | slang, caps, profanity, rants |
| team-by-choice: design doc, proposal | one owned stance in the decision; a metaphor title if it maps | slang, rants |
| thomas-journal | any | — |

**Attitude beats register.** "Every system is perfect…" (§6.1 H3) means a system is the logical result of the
forces and use cases that shaped it. A rant that calls a system "garbage" breaks that attitude in any register.
Name the force that made it so instead: "It was built for one tenant; we now have forty."

## §6. Craft Bar

Describe the moves. Never imitate an author's voice or reuse their sentences. Every source and its verification
label is in `references/sources.md`; every Hohpe move with examples is in `references/hohpe-moves.md`.
Scenarios, commands and numbers in the examples are illustrative, not operational instructions or benchmark results.

### §6.0 Who shapes what

| Source | Shapes | Does not shape |
|---|---|---|
| **Gregor Hohpe** (writing idol) | style, attitude and audience: metaphor titles, story first, options and decisions, diagrams with meaning | — |
| Michael Lopp (Rands in Repose) | **style**: stories carry the point; memorable names for human patterns | audience: he writes for managers of engineers |
| Camille Fournier | **audience**: engineers growing into lead, staff, manager and platform roles | style: do not write like her |
| Tanya Reilly | audience and business context; composite stories labelled as composite | — |
| Sam Newman | business grounding with personality | — |
| Adam Tornhill | worldview: code as data about culture, context and narrative | — |
| RFC 9413 | wording: robustness, tolerance, intolerance, decay, maintenance | — |
| Chip Huyen, Pekka Enberg, CMU Database Group | precision and density | — |
| Charity Majors | liveliness: owned stance, story as evidence | — |
| Theo Browne, ThePrimeagen, Casey Muratori, Mitchell Hashimoto | **plan** of a long explanation (§6.12): thesis, question list, evidence per step, refrain, verdict | voice, slang, titles; their tone only as thomas-in-chat spice (§5) |
| Sarna and Dunlop, *Writing for Developers*; Martraire, *Living Documentation* | post patterns with fixed slots; what knowledge a document should hold (§6.12) | — |
| Rudolf Winestock, Eric Normand | one thesis explained socially; the calm teaching frame | — |
| Fowler and Thoughtworks authors (Newman, Morris, Ford, Parsons) | named concepts | — |
| Jon Yablonski, *Laws of UX* | named laws on every reader-facing surface | — |

### §6.1 Hohpe moves (the centre)

Use the move when its trigger appears; name it in one clause only when naming helps the reader, otherwise just apply
it. Sources are chapters
of *The Software Architect Elevator* (O'Reilly 2020) and matching items of *37 Things One Architect Knows*, verified
against the publisher's contents and the author's page.

| ID | Move | Write it as | Use it when | Misuse |
|---|---|---|---|---|
| H1 | **Architecture is selling options** (ch. 9) | name the decision an abstraction, flag or seam lets you defer, and what the option costs | justifying flexibility in a design doc or PR | buying every option (see H2) |
| H2 | **Gregor's law** (architectelevator.com) | complexity is the price of not deciding; name the decision you are making now | pushing back on "make it configurable" | refusing flexibility you need |
| H3 | **Every system is perfect…** (ch. 10) | describe the forces and feedback loops that produce today's result before proposing a fix; change the structure, not the people | diagnosing a recurring problem; any critique of an existing system | excusing a broken system as "perfect" |
| H4 | **If you never kill anything, you will live among zombies** (ch. 12) | every proposal for something new says what it retires, and when | proposals, roadmaps, migration plans | retiring without a migration path |
| H5 | **Show the kids the pirate ship** (ch. 19) | the assembled purpose first, then the parts | opening a design doc, demo, review or report | all ship, no bricks: no detail at all |
| H6 | **Build a ramp, not a cliff** (ch. 18) | small steps from what the reader knows; create the vocabulary first; keep one level of detail | explaining a technical topic upward or to a newcomer | flattening the ramp until the point is gone |
| H7 | **Emphasis over completeness / five-second test** (ch. 21) | the main point lands in five seconds; cut what does not serve it | every diagram, summary and opening line | leaving out what the reader needs to decide |
| H8 | **Diagram-driven design** (ch. 22) | if the design is hard to draw, fix the design, not the drawing; show uncertainty | a design feels muddy | polishing the picture instead of the design |
| H9 | **Drawing the line** (ch. 23) | every line says what it means (calls, publishes, owns, reads); no boxes-only pictures; let arrows point the way data or control flows; label in place instead of leaning on a legend (ch. 21 sections "Let Arrows Point", "Legends Are Crutches") | any architecture diagram | adding lines with no stated meaning |
| H10 | **Never send a human to do a machine's job** (ch. 13) | a repeated manual step in a doc becomes a script or a self-service, or the doc says why not | runbooks, onboarding docs, release steps | automating a process nobody understands |
| H11 | **Your coffee shop doesn't use two-phase commit** (ch. 17) | explain consistency with the real-world mechanism: correlation, retry, write-off, compensating action | explaining eventual consistency to non-engineers | waving away real consistency needs such as a ledger |
| H12 | **Black markets are not efficient** (ch. 29) | when work moves only through "knowing the right person", name the broken official path and the fix | org and process writing | treating all informal help as bad |
| H13 | **Who likes standing in line?** (ch. 39) | look between the activities: name the queue, the wait and the utilisation that causes it | throughput, capacity and lead-time writing | arguing for idle teams |
| H14 | **Economies of speed** (ch. 35) | argue with the cost of delay, not only the cost of scale | proposals for smaller batches or faster feedback | ignoring real scale effects |
| H15 | **Folding a complex space into one dimension** (blog section title, "The Architect's Path (Part 1)") | order a many-sided topic along one axis (for example scope) and say what the fold hides | learning paths, roadmaps, reading orders | quoting it as a rule; it is a section title, and "architects fold space" is not his wording |
| H16 | **Writing for busy people** (ch. 20) | make the document navigable so a reader gets value without reading all of it | any document longer than one screen | a navigable shell with no content |
| H17 | **Architects live in the first derivative** (ch. 3) | describe how the design behaves when things change: what is cheap to change, what is expensive, how fast each part moves | design docs, ADRs, reviews | treating it as "move fast" |
| H18 | **Sketching bank robbers** (ch. 24) | knowing a system and articulating it are two skills; draft the picture with the people who know, show it, and redraw when they say "that's wrong" | documenting a system someone else built; onboarding writing | presenting the first sketch as the truth |
| H19 | **Dissecting IT slogans** (ch. 26, "Reverse-Engineering Organizations") | when a slogan appears ("quality can be added later"), write out the belief behind it and the condition under which it stops being true | org writing, proposals that meet resistance | mocking the slogan instead of the belief |

H3, H18 and H19 pair with Tornhill (§6.3): all three read artefacts as evidence of how people work. The register these moves sit in is §5. The examples are in `references/hohpe-moves.md`.

### §6.2 RFC 9413 anchor: robustness wording

*RFC 9413, Maintaining Robust Protocols* (Thomson, Schinazi, IAB, 2023) gives Thomas his words for tolerance and
strictness. Use them as terms of art:
- **Robustness principle** ("be conservative in what you send, and liberal in what you accept"): read rough input
  generously, answer with one exact value.
- **Virtuous intolerance:** fail loudly on input the contract calls faulty, with a message to the sender who can fix
  it. "Tolerating unexpected input instead conceals problems" (RFC 9413 §4.2).
- **Protocol decay** and **bug-for-bug compatible:** a tolerated quirk spreads until everyone must copy it. Use these
  words when a "temporary" workaround in an adapter or a doc starts to set the standard.
- **Active maintenance:** fix the spec or the doc rather than add another workaround paragraph. A workaround that
  must stay names its owner, the desired end state and its removal plan.
- **Applicability:** say where the advice stops, as the RFC does for systems that cannot be updated.
- **Honest consensus:** say how much agreement a recommendation has; the RFC records "broad but not unanimous"
  approval.

### §6.3 Tornhill: code as data about culture, context and narrative

*Software Design X-Rays* (Pragmatic 2018) is Thomas's lens for any writing about a codebase or a team.
- Treat version-control history as evidence about people and story: **hotspot** (complex and edited often),
  **change coupling** (files that change together), **knowledge map**, **code age**, **diffusion of
  responsibility**. Name the analysis, the time window and the files.
- Read **commit messages as eyewitness accounts** of why code moved.
- Prioritise by **technical debt interest**, not a total: debt costs most where code changes often.
- Say what the evidence does not prove. Never rank people with it.
- When the design fights the org chart, name **Conway's law** and the communication path that explains it.
- Weak: "The merge script has high churn."
- Strong: "Four teams edited the merge script in the last month, and none of them owns it. So a spec bug waits for
  whoever notices first, and consumers test against a stale SDK. That does not make it bad code. Nobody is on the
  hook." (`evals/cases.jsonl` cb9.)

### §6.4 Precision and density (Huyen, Enberg, CMU Database Group, Hickey)

Use an advanced word only when it is the term of art, and define it at first use. Name the exact guarantee, not
its family ("durable after fsync", "snapshot isolation", not "safe", "consistent"). Give numbers with a unit, a
percentile, the workload and where they came from, and say where the result stops holding. Dense is fine when
every sentence carries a fact. Replace adjectives with a mechanism. Separate near-synonyms precisely (simple vs
easy). Assert a status or drop it; never hedge it.
- Weak: "We leverage a robust caching layer to deliver seamless SDK generation at scale."
- Strong: "The generator caches the merged OpenAPI spec for 12 hours. A second run within that window skips the
  25-second download."

### §6.5 Story first (Hohpe, Lopp, Majors, Reilly, Winestock)

Open a hard idea with one short, concrete case, then name the rule. Label a hypothetical or a composite story as
such (Reilly). From Lopp take the style: a story carries each point, and a recurring human pattern gets a short,
memorable name ("Stables and Volatiles"). Do not borrow his audience; Thomas's reader is the one in Step 0.
- Weak: "Contract drift is a common risk in multi-team API programmes."
- Strong: "Last week the spec merge dropped one `required` list. Every build stayed green, and `amount` became
  optional in all three SDKs. That is contract drift: the contract moved and no build noticed."

### §6.6 Business grounding (Newman first; Reilly, Hohpe's floors)

Tie each technical gem to the outcome it serves: who waits, what it costs, which promise it protects, who
decides. In a design doc it opens the doc. Name teams and tools after the outcome, not the technology. Ride
Hohpe's elevator: check that the message fits the floor you are talking to. Grounding is the floor; Thomas's
stance and wit stay on top. Reilly's reminders hold: there is a business, a user and a team.

### §6.7 Liveliness (Majors; Normand for explainers; Theo and Prime for thomas-in-chat)

Own your stance in the first person, name what you disagree with, map every analogy to the real mechanism, and
let humour carry the argument. Explainers: define the term, then sort the code into actions, calculations and
data (Normand). Register limits are in §5.
- Weak: "It might be worth considering whether the retry logic could perhaps be revisited."
- Strong: "I'll own this one: our retry loop is wrong. It retries a POST with no idempotency key, so one timeout
  can create two orders."

### §6.8 Design-doc shape (Stripe, Netflix, PlanetScale, Builders' Library, Hard Parts, Winestock)

Order the doc as purpose and business stake, constraint, options, decision, numbers, trade-off, what it retires
(H4), and what we would do differently. One provocative thesis, stated early in one sentence (Winestock), and a
social explanation when the cause is social. Prefer the bottom line over overwhelming evidence (*Software
Architecture: The Hard Parts*, ch. 15). When you break a common rule on purpose, say which rule and why. Headings
say what the section contains.
- Weak: "## Background" then three paragraphs of history.
- Strong: "## Purpose: partners get a fresh SDK before lunch", then "## Problem: the nightly build spends 16 of 22
  minutes downloading one JAR", then "## Decision: cache the JAR by digest".

### §6.9 Plain language and chunking (GOV.UK, STE, Minto, Miller)

Write for a busy ESL reader on a small screen: the answer first, common words, one claim per sentence. Keep a
list, a menu of options or a diagram within **Miller's 7±2** items; for a choice the reader makes in the moment,
aim for three or four (Cowan). Group anything longer into named chunks. Seven is a symbol of the limit, not an
exact law (Seemann).

### §6.10 Named UX laws (Yablonski, *Laws of UX*)

Apply them to every reader-facing surface: chat replies, `--help`, error messages, API and config design. Name the
law in one clause when it explains a choice, never as decoration. The core set: **Postel** (read rough input
generously, return one exact value; see §6.2 for where tolerance stops), **Jakob** (behave like the tools users
know), **Hick** and **Choice Overload** (fewer options per decision), **Miller** and **Chunking**, **Tesler**
(someone owns the irreducible complexity; make it the tool, not the user), **Doherty** (feedback within 400 ms, so
print progress for slow steps).
- Weak: "Error: Invalid region!!!"
- Strong: "error: unknown region "eu west 1". Did you mean `eu-west-1`? Run `apigen regions` to list the 12
  supported regions, then retry." (Jakob: the "did you mean" users know from git.)

### §6.11 Named concepts (Fowler's bliki, Thoughtworks authors)

When an idea recurs, give it a short name and a one-paragraph entry: the name as the heading, a one-sentence
definition, who named it, then "when to use" and "when not". Prefer a "sensible default" over a "best practice",
and say the dose at which it turns harmful (Paracelsus Maxim). Reuse an existing name before you coin one: Strangler
Fig, Branch by Abstraction (Fowler); expand and contract, configuration drift, snowflake systems (Morris,
*Infrastructure as Code*); idempotency key, retry storm, fail open and fail closed (Newman); fitness function
(Ford, Parsons).

### §6.12 Long-form planning (Theo, Prime, Muratori, Hashimoto; Sarna and Dunlop; Martraire)

For thomas-in-chat or team-reader text longer than one screen, fill the planning card in `references/long-form-moves.md`
before the first sentence: pattern, reader and transfer, educational core, a thesis about one named artefact, a
question list, the evidence for each question, what the reader already knows, the number that cuts against
the thesis, and the title last. The moves L1–L8 and the post patterns (Bug Hunt, Rewrote It in X, How We Built
It, Lessons Learned, Thoughts on Trends, Non-markety Product Perspectives, Benchmarks and Test Results) are in
that file.
- Weak: "## This changes everything about our SDK builds" then three paragraphs of adjectives.
- Strong: "## Cache the generator JAR by digest: 16 of 22 minutes go to one download". Then the naive build
  and the cached build side by side, one timing per step, and the run where the cache did not help.

## §7. Anti-slop layer: detect, then rewrite in his voice

w-thomas carries its own anti-slop layer. The full rule set, AS1–AS36 with watch lists and before/after pairs, is
in `references/anti-slop.md`, and `evals/score.py` checks every rule it can detect. Slop is the default choice a
model makes for no reader in particular; the layer removes only that, never what his voice put there on purpose.

Order of operations:
1. **Pick the reader** (Step 0). agent-brief: terse brief and stop; thomas-journal: caveman register allowed,
   check only exact terms, sources and model markup (AS35).
2. **Detect.** Read the whole draft once and mark every tell, strongest first: staging (AS1–AS5), leftovers from
   the chat (AS31–AS35), inflation (AS15–AS23), formatting by rule (AS27–AS30), rhythm by rule (AS6–AS14), wrong
   reader (AS36). Look at paragraph shape, not only sentences; several weak tells together count, one weak tell
   alone does not.
3. **Rewrite in his voice.** Do not patch phrases one at a time. Restate each point for the reader: Hohpe register
   (§5), sentence subject (§1), bridges (§2), Craft Bar moves (§6). Keep every supported claim. Add no fact, name,
   number, date, quote or citation that is not in the source; ask for the detail instead. Stance is voice and may be
   added; a factual claim may not.
4. **Check.** Run `w-thomas-score --reader <reader-name> <file>` (or `python3 -I evals/score.py --reader <reader-name> <file>`, which delegates to `w-thomas-score`; see `README.md` for fresh-machine setup and `--check-docs`). Re-search the tells that survive rewrites:
   contrasts (AS1), closers (AS2), triads (AS6), dashes (AS8), bold labels (AS27). Proofread every team-reader text.
   Never claim a check ran unless it ran.
5. **Judge the meaning rules on demand, once per draft before publishing, never inside the writing loop.** The
   form rules above are computable; two are not: a closer that only restates what the paragraph already showed
   (Grice's Quantity), and a first-person action attributed to the wrong person (Grice's Quality). Ask the judge
   model with
   the small driver, on the finished draft:

   ```
   <pilot-agent> -p --no-session --model <judge-model> "jevify. For each paragraph in @<file>, ask the judge as bool: (a) is the last sentence entailed by the
   sentences before it, adding no new fact or consequence? (b) is every first-person action attributed to the
   person who did it, given these facts: <facts>? Report items with p(yes) >= 0.5 as WARN with the sentence."
   ```

   Until the judge is calibrated against hand labels (target 0.8 agreement on 20+ items), treat every item as a WARN with the sentence and probability, never a
   FAIL; the human reading decides.

   **Rewrite in his voice.** Add stance only when it is true. Never add a marker to pass a check; a low warmth
   count is a reason to reread, not a sentence to invent.

**caveman** is an optional companion for terse text: agent-brief briefs and thomas-journal notes only, if installed.

### Where his voice wins

| Slop rule | Under w-thomas |
|---|---|
| Staged openers: "Honestly", "So", "I mean" (AS4) | a bridge that carries stance in the same sentence stays (§2); "Honestly?" alone as a run-up goes |
| Not X but Y (AS1) | one contrast that corrects a belief the reader holds stays ("a deeper version, not a bigger one") |
| Abstract metaphors and aphorisms (AS23, mannered prose) | a cited named concept or Hohpe metaphor that maps the mechanism stays (zombies, pirate ship, Strangler Fig); decoration goes |
| No name-dropping, borrowed authority (AS20) | a named law, move or author stays when it explains the choice and the reader can follow it; "experts believe" goes |
| Informal register | an earned thomas-in-chat beat (§5) is voice, not slop |
| Flattery and chatbot residue (AS31) | warmth that reports a real reaction stays ("thanks for the push", "good thing we kept it"); praise of the reader goes |
| Remove first-person opinions | an owned stance stays in thomas-in-chat and in a design doc's decision (§6.7) |
| Dashes and colons (AS8) | no em dashes and no dashes as connectors; an en dash in a number range (3–5) and a colon before an example or explanation are his punctuation |
| One-line closers and fragments (AS2) | a short line that adds a fact is pacing (§3); a line that repeats the point goes |
| Rule of three (AS6) | three real items stay; Hohpe's "three legs" is a named concept |
| Bold labels (AS27) | a bold lead-in that names the item and adds new detail stays (§4 uses them); a label that restates its line goes |
| Title case (AS28) | a quoted book or chapter title keeps its own case |
| AI vocabulary (AS15) | a term of art stays when defined at first use: "robustness principle", "key" in "idempotency key" |
| Over-compression (AS14) | dropped articles and arrows only for agent-brief and thomas-journal |
| STE "one idea per sentence" (AS13) | yes, but keep pacing: vary length on purpose (§3) |
| "Cut what could appear in another project's docs" (AS24) | concrete, specific examples stay (§4) |
| Writing about the document (AS34) | history lives in a changelog only; a source credit the reader can follow stays |

## Tone calibration (illustrative examples)

- Direct scope preference: "I want a deeper version of this task, not a bigger one."
- Natural relief/bridge: "Good thing I stopped early before over-engineering it."

## Done check

1. Reader card filled (reader, surface, lifetime, diagram) and register checked against §5.
2. The pirate ship is first (H5), and the five-second test passes (H7).
3. No slop left (§7): run `w-thomas-score --reader <reader-name> <file>` (or `python3 -I evals/score.py --reader <reader-name> <file>`). Fix any `FAIL`; read each `WARN`.
4. Read it once from the seat of the reader: would they know what to do next, and would the builders feel described fairly (H3)?
