# Anti-slop rule set

w-thomas detects these tells, then rewrites the passage in Thomas's voice (SKILL.md §7). Each rule gives what to
watch for, the fix, when his voice wins, and how `evals/score.py` checks it. **FAIL** rules act on one sighting.
**WARN** rules are weak alone: act when other tells keep them company. **Read** rules have no regex; judge them by
reading, and `evals/cases.jsonl` holds an instruction case for each.

Source keys point to the public lists under Sources: **W** a Wikipedia "Signs of AI writing" section, **Hz** and
**Us** sections or rules of two public anti-slop agent skills. The fixes are written for the w-thomas human readers.

Never act on a watched phrase inside a quotation, a title, a proper name, inline code, or a passage that discusses
the phrase. Several tells together are the safeguard; one tell proves nothing about who wrote the text.

## A. Staging instead of stating

### AS1 Not X but Y
- **Watch:** not X but Y; not just, not only, not merely X, but Y; it's not X, it's Y; the split form "This does
  not mean X. It means Y."; a clipped negative tail (", no guessing.").
- **Fix:** state the point directly.
- **Voice wins:** one contrast that corrects a belief the reader actually holds ("a deeper version of this task,
  not a bigger one").
- **Check:** FAIL on more than one classic contrast; FAIL on any split form or clipped tail. Sources: W Negative
  parallelisms; Hz §1; Us 9.

### AS2 One-line closers and dramatic fragments
- **Watch:** "That is the real win.", "That distinction matters.", "Let that sink in.", "Read that again.", "The
  message was clear:", a closer repeated after each section, periods between words ("every. single. day."), a row
  of verbless fragments.
- **Fix:** cut a closer that repeats; keep a short line only when it adds a fact or consequence.
- **Voice wins:** a short line after a dense one is Thomas's pacing (§3) when it carries something new.
- **Check:** FAIL on stock closers and dotted emphasis. Sources: Hz §2; Us 25.

### AS3 Sayings that sound deep
- **Watch:** the real question is, at its core, what really matters, the heart of the matter, the deeper issue,
  fundamentally, in reality, X is the language (or currency) of Y.
- **Fix:** replace the saying with the specific claim.
- **Check:** FAIL. Source: Hz §3.

### AS4 Staged run-ups
- **Watch:** let's dive in, let's explore, let's break this down, here's what you need to know, without further ado,
  here's the thing, the thing is, let's be honest, real talk, now let's look at; "Honestly?" or "Look," standing
  alone before a routine claim.
- **Fix:** remove the run-up, not only its tone. Start with the point.
- **Voice wins:** "Honestly," "So," "I mean," "That said" carrying a stance inside the sentence are Thomas's bridges
  (§2). A "Hot take:" label is not a bridge: state the take as an owned stance next to its evidence (AS38).
- **Check:** FAIL. Source: Hz §4.

### AS5 Arguing with no one
- **Watch:** I'm not saying, to be clear, don't get me wrong, this is not to say, some might say, a tempting approach
  would be, one might be tempted to, you might think, it would be easy to just.
- **Fix:** remove the defence; if it holds a real claim, state the claim. Keep an option a reader would weigh.
- **Check:** FAIL. Source: Hz §5.

## B. Rhythm by rule

### AS6 Forced triads
- **Watch:** ideas in threes to sound complete ("speed, stability, and scale"), three parallel examples, three
  facts and a lesson.
- **Fix:** use the natural number; develop the strongest item.
- **Voice wins:** three real items; a named concept with three parts (Hohpe's "three legs").
- **Check:** WARN when a text has two or more triads. Sources: W Rule of three; Hz §6; Us 10.

### AS7 Repeated sentence openings
- **Watch:** three sentences in a row with the same first word.
- **Fix:** merge, change the subject, or lead with the action. Deliberate repetition for rhythm is fine.
- **Check:** WARN. Source: Hz §7.

### AS8 Dashes as connectors
- **Watch:** em dashes, spaced en dashes, double hyphens used as dashes.
- **Fix:** a period, a comma, a colon or parentheses, or a rewrite.
- **Voice wins:** an en dash inside a number range (3–5); a colon before an example or an explanation.
- **Check:** FAIL. Sources: Hz §8; Us 13.

### AS9 Stacked qualifiers
- **Watch:** could potentially, might arguably, it's also possible, in some cases it may.
- **Fix:** one qualifier when the doubt is real; otherwise assert the status or drop it (§6.4).
- **Check:** FAIL on two or more hedges in one sentence. Sources: Hz §9; Us 24.

### AS10 Hyphenated pairs after the noun
- **Watch:** "is high-quality", "is well-documented", "is long-term".
- **Fix:** hyphen before the noun, none after it.
- **Check:** WARN. Source: Hz §10.

### AS11 Passive voice hides the actor
- **Watch:** "is parsed by", "are validated by", or a missing subject ("No configuration needed.").
- **Fix:** name the actor (§1). Passive is fine when the actor is unknown or does not matter.
- **Check:** WARN on two or more "is done by" phrases. Sources: Hz §11; Us 29.

### AS12 Adverb props
- **Watch:** significantly, dramatically, greatly, incredibly, extremely, truly, highly, seamlessly.
- **Fix:** the measured delta or a stronger verb.
- **Check:** WARN on two or more. Source: Us 30.

### AS13 Dense sentences
- **Watch:** a sentence the reader must parse twice.
- **Fix:** split it into a short sequence with an actor and an order (§1).
- **Check:** WARN when more than 10% of sentences exceed 30 words (advisory checkpoint); FAIL on any clause-dense sentence (>30 words and >=3 clause joiners). Source: Us 28.

### AS14 Over-compression
- **Watch:** dropped articles, verbless fragments, arrows and symbol-speak ("rejects bad date → exit 2").
- **Fix:** whole sentences with articles and verbs; spell out arrows.
- **Voice wins:** caveman register for agent-brief and thomas-journal only.
- **Check:** FAIL on arrows in prose and on an article rate below 2.5%. Source: Us 33.

## C. Inflation and borrowed authority

### AS15 Stock AI words
- **Watch (fail on sight):** delve, tapestry, testament, showcase, underscore, pivotal, vibrant, garner, bolster,
  meticulous, intricate, interplay, enduring, deep dive.
- **Watch (fail when two appear):** additionally, crucial, enhance, landscape, highlight, valuable, quietly.
- **Fix:** the plain word, or the fact the word was standing in for.
- **Voice wins:** a term of art defined at first use ("robustness principle"; "key" in "idempotency key").
- **Check:** FAIL, WARN for a single soft word. Sources: W High density of "AI vocabulary" words; Hz §12; Us 7.

### AS16 Inflated significance and send-offs
- **Watch:** stands as a testament, a pivotal moment, plays a key role, marking a pivotal, reflects a broader,
  lasting legacy, setting the stage for, evolving landscape, the future looks bright, exciting times ahead, a step
  in the right direction, continues to thrive, in today's fast-paced; stock "challenges and outlook" sections.
- **Fix:** keep the fact, drop the significance. End on the last concrete fact or the real plan.
- **Check:** FAIL. Sources: W Undue emphasis on significance; W Outline-like conclusions; Hz §13; Us 25.

### AS17 Vague association
- **Watch:** associated with, in connection with, linked to, tied to.
- **Fix:** name the relationship the source gives; if it does not say, keep the vague wording rather than invent.
- **Check:** WARN (technical uses exist). Sources: W Vague expression of connection; Hz §14.

### AS18 Shallow -ing riders
- **Watch:** ", highlighting", ", ensuring", ", reflecting", ", showcasing", ", fostering", ", contributing to".
- **Fix:** keep the fact; keep the rider only when the source supports it.
- **Check:** FAIL. Sources: W Superficial analyses; Hz §15; Us 3.

### AS19 Sales language
- **Watch:** nestled, in the heart of, breathtaking, renowned, groundbreaking, world-class, state-of-the-art, rich
  heritage, commitment to, diverse array.
- **Fix:** say what the thing is and does.
- **Check:** FAIL. Sources: W Promotional and advertisement-like language; Hz §16.

### AS20 Borrowed authority
- **Watch:** experts believe, industry reports, observers have, some critics, studies show, research suggests.
- **Fix:** name the source and what it said, or cut the claim.
- **Voice wins:** a named author, law or move that explains the choice (§6). That is a citation, not name-dropping.
- **Check:** FAIL unless the sentence carries a source mark. Sources: W Vague attributions; Hz §17; Us 5.

### AS21 Avoiding is and has
- **Watch:** serves as, stands as, functions as, boasts.
- **Fix:** is, are, has.
- **Check:** FAIL. Sources: W Avoidance of basic copulatives; Hz §18; Us 8.

### AS22 Filler phrases and fancy words
- **Watch:** in order to, due to the fact that, it is important to note, it's worth noting, needless to say, at the
  end of the day, numerous, in the event that; utilize, leverage, facilitate, robust, seamless.
- **Fix:** to, because, many, if, use, help; or delete the throat-clearing.
- **Check:** FAIL. Sources: Us 23; Us 31.

### AS23 Abstract metaphor nouns and mannered prose
- **Watch:** substrate, bedrock, north star, flywheel, nexus, locus, paradigm, modality, endgame, linchpin,
  cornerstone; aphorisms, personified code, figurative verbs where a literal phrase exists.
- **Fix:** the concrete word or the mechanism.
- **Voice wins:** a cited named concept or Hohpe metaphor that maps the mechanism (zombies, pirate ship, Strangler
  Fig, the elevator). The test is whether the metaphor names a mechanism the reader can check.
- **Check:** FAIL on two metaphor nouns, WARN on one. Sources: Us 26; Us 32.

### AS24 Feeling instead of mechanism
- **Watch:** "SQL you can read", "types that follow your schema"; a sentence that could sit as it is in another
  project's docs.
- **Fix:** the mechanism or a number ("a column rename fails the build").
- **Check:** Read. Source: Us 27.

### AS25 Synonym cycling
- **Watch:** the importer, the ingestion job, the loader and the pipeline in one paragraph, all meaning one thing.
- **Fix:** one concept, one name, defined once and repeated. This is Hohpe's "First, Create a Language" (H6).
- **Check:** Read. Source: Us 11.

### AS26 False ranges
- **Watch:** "ranging from startups to banks", "everything in between" where the ends are on no real scale.
- **Fix:** list the items or give the real distribution.
- **Check:** WARN. Source: Us 12.

## D. Formatting by rule

### AS27 Bold as decoration and bold-label lists
- **Watch:** bold on every proper noun; list items with a bold label and a colon that restates the line
  ("**Performance:** Performance improved").
- **Fix:** remove the bold; turn the labelled list into prose.
- **Voice wins:** a bold lead-in that names the item and adds new detail (Fowler-style "When to use it:" entries,
  the bold rules in SKILL.md §4).
- **Check:** FAIL on two restating labels or three labelled bullets. Sources: W Overuse of boldface; W Inline-header
  vertical lists; Hz §19; Us 15, 16.

### AS28 Decorative headings
- **Watch:** Title Case Headings, emoji or arrows as decoration, slogan headings, a horizontal rule between every
  section.
- **Fix:** sentence case; headings say what the section contains (§6.8, H16).
- **Voice wins:** a quoted book or chapter title keeps its case ("Show the Kids the Pirate Ship!").
- **Check:** FAIL on title case, emoji as formatting and slogan headings. Sources: W Title case; W Emoji as
  formatting; Hz §20; Us 17, 18.

### AS29 Curly quotes
- **Watch:** curly double quotes where the format uses straight ones.
- **Check:** WARN (editors auto-curl). Sources: W Curly quotation marks; Hz §21; Us 19.

### AS30 Heading structure
- **Watch:** skipped heading levels (h1 then h3), headings that hold only other headings, several top-level titles.
- **Fix:** one title, levels in order, content under every heading.
- **Check:** WARN on skipped levels. Source: W Heading errors.

## E. Leftovers from the chat and the draft

### AS31 Chatbot residue and flattery
- **Watch:** I hope this helps, Of course!, Certainly!, Great question!, You're absolutely right, Would you like me
  to, Should I continue?, Let me know if you have, I'd be happy to, Here is an overview.
- **Fix:** remove the wrapper, keep the content. When corrected, apply the correction without praising it.
- **Voice wins:** warmth that reports a real reaction ("thanks for the push", "good thing we kept it") and an offer
  of one concrete next step ("I can draft the ticket today").
- **Check:** FAIL. Sources: W Collaborative communication; Hz §22; Us 20, 22.

### AS32 Knowledge-limit disclaimers and guesses
- **Watch:** as of my last update, while specific details are limited, based on available information, not widely
  documented, it is believed that, likely grew up.
- **Fix:** state what the source does not show, or cut the sentence. Never fill the gap with a guess.
- **Check:** FAIL. Sources: W Hedging disclaimers about source availability; Hz §23.

### AS33 Heading echoed by a one-line opener
- **Watch:** "## Performance" followed by "Speed matters." before the real content.
- **Fix:** cut the echo.
- **Check:** FAIL. Source: Hz §24.

### AS34 Writing about the document
- **Watch:** "was added to replace the previous approach", "the table below compares", "this section covers", "in
  this document we will", narration of how the text was sourced.
- **Fix:** write about the subject. History lives in a changelog only.
- **Voice wins:** a source credit the reader can follow; a caveat that changes what the reader should do.
- **Check:** FAIL. Source: Hz §25.

### AS35 Model markup leftovers and placeholders
- **Watch:** `contentReference[oaicite:N]`, `oai_citation`, `turn0search0`, `[cite: 1]`, `[span_1]`, `grok_card`,
  `attributableIndex`; template placeholders such as `[Your Name]` or `[Insert date]`.
- **Fix:** delete the markup; replace each placeholder with the real value or ask for it.
- **Check:** FAIL for every reader, including thomas-journal. Sources: W Phrasal templates and placeholder text; W formatting and
  reference markup bugs.

## F. Writing for the wrong reader

### AS36 Re-explaining what the reader knows
- **Watch:** a reply that restates the problem, the diagnosis and the evidence before it reaches the decision; the
  answer in the last line.
- **Fix:** decision first (Minto, H5), then only the one fact the reader lacks and the link they need to act.
- **Check:** Read. Source: Hz §26.

### AS41 Raw identifiers where a logical name serves
- **Watch:** an IP address, a CIDR range, an IPv6 or MAC address in a README, PR, ticket, design doc or code
  comment: "the host resolved to `203.0.113.18`", "`curl --interface 192.0.2.25`", "the range `198.51.100.64/28`".
- **Fix:** write the logical name the reader can reason with: the VPN profile, the host name, "the tunnel address",
  "a shared edge address". Link the config that holds the value. A name stays true when the address under it
  changes; the raw value distracts, goes stale, and can leak (CI data scanners flag it).
- **Where it stops:** thomas-in-chat, hands-on in chat, and thomas-journal's own notes keep concrete values; they teach. Version
  numbers and clock times are not addresses.
- **Check:** FAIL for engineer-in-code and team readers on an IPv4, CIDR, IPv6 or MAC literal anywhere in the text, code blocks
  included. Source: cases ab1 to ab5.

### AS42 A pointer word where the name belongs
- **Watch:** a sentence that opens with "This", "That", "These", "Those", "It" or "They" and points back at a noun:
  "Setup steps live in the `createOrder` folder Docs. This section names the credentials behind them."
- **Fix:** repeat the exact name: "Each setup step in the `createOrder` folder Docs needs the order service
  credentials." The reader never scrolls back to resolve a pointer, and a quoted sentence keeps its meaning.
- **Where it stops:** pointer words inside a sentence are not checked; the writer still repeats the name there.
- **Check:** WARN at a sentence start, for every human reader. Source: case pw1.

### AS43 Letter labels where a name serves
- **Watch:** "Option B keeps the throw", "Part D", "Finding A". A letter means nothing once its list is out of view,
  and it breaks when the list is reordered.
- **Fix:** a short kebab-case name that says what the item is: `keep-throw`, `either-result`, `cache-key-drift`.
- **Where it stops:** real names that carry a letter or a number (a pipeline step such as 3b, a product question
  such as Q4) stay.
- **Check:** FAIL on Option, Part, Finding, Case, Variant, Plan, Track or Choice followed by a single capital letter.
  Source: case ml1.

### AS44 A nickname for a system component
- **Watch:** "the ledger", "the host", "the backend", "upstream" as the subject in text a developer reads.
- **Fix:** the component's real name: the billing service, the gateway, Kestrel, the worker pod. Domain
  terms from the spec (order, line item) are not nicknames.
- **Check:** WARN for engineer-in-code and team readers. Source: case nn1.

### AS45 Private writing-framework mnemonics in team text
- **Watch:** "elevator floor", "Architect Elevator", "Hohpe's elevator", or diagram legend labels such as
  "floor: one author's change" in team text or diagram legends.
- **Fix:** state the plain scope and abstraction level ("Scope: one author's change; level: process"). Keep
  personal writing mnemonics in `thomas-in-chat` and `thomas-journal`.
- **Check:** FAIL for team readers (team-in-public and team-by-choice) on raw text, diagram legends and Mermaid
  blocks included. Source: case ef1.

## G. Borrowed surface and overreach

The surface of an engineering creator (a teaser title, slang, contempt, a confident status) is the cheapest part
to copy and the part that carries no information. These rules come from real agent output; each case in
`evals/cases.jsonl` with id `m…` quotes the reply it was mined from. The plan that earns the creators' voice is in
`long-form-moves.md`.

### AS37 Teaser headings and openers
- **Watch:** a title or first line that points at a fact and withholds it: "The numbers that worried you were my
  sensor's fault", "Here's why", "The one thing", "X is dead", "This changes everything". A curiosity gap with no
  number in the line.
- **Depends on how the piece is consumed (Step 0).** In chat, a status, a long debugging session or code prose,
  the reader must act now: put the fact in the title. In a retrospective, design doc, post or slide deck the
  reader chose to read, an intriguing title is allowed when the first screen pays it off (H5, H7) and it
  promises only what the body delivers (long-form move L-W11).
- **Fix:** state the fact; or, for a chosen read, keep the hook and put the answer in the first screen. A joke may
  sit next to the claim, never in place of it (L8).
- **Check:** FAIL for thomas-in-chat and engineer-in-code; WARN for the team readers, where you decide by the piece's intent. Source: *Writing for
  Developers*, ch. 3 "Captivating readers" and the Bug Hunt excerpt (title must not over-promise); mined case m6.

### AS38 Streamer slang and contempt
- **Watch:** "ngl", "lol", "tbh", "hot take", "skill issue", "cursed" in code prose or team text; "garbage",
  "dumpster fire", "clowns" about any system or team, in any register.
- **Fix:** for code prose and team text, say the stance plainly. For contempt, name the force that produced the
  system (H3): "It was built for one tenant; we now have forty." Thomas-in-chat may keep one earned beat (§5), never contempt.
- **Check:** slang FAILs for engineer-in-code and team readers; contempt FAILs for every reader who shares the text (not thomas-journal). Source: §5 register table.

### AS39 Status without evidence
- **Watch:** "verified", "proven", "confirmed", "root cause", "works now", "is fixed", "the work is finished" in a
  sentence that names no run, output, count or log. A promise of what a running agent "will" do before anyone
  checked its premise.
- **Fix:** put the evidence in the same sentence (the command, the count, where the output is), or label the
  claim `not run` or `inferred`. Report what is unfinished in the same line as what is finished.
- **Check:** FAIL when the sentence carries a status word and no evidence marker; the promise form is Read.
  Source: mined cases m1, m2, m3, m8.

### AS40 Pointers and waits the reader cannot follow
- **Watch:** "covered in Q4 of the answer" with no path; "waiting for the verdict" with no signal for when it
  ends, so the reader has to ask again; a session nickname for a file, a round or a step.
- **Fix:** give the path or link at the point of reference; say how and when the wait ends, and that you will
  report without being asked.
- **Check:** Read. Source: mined cases m4, m5.

## Sources

- Wikipedia, "Wikipedia:Signs of AI writing", WikiProject AI Cleanup,
  https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing (section headings as cited above).
- blader/humanizer, `SKILL.md` version 3.1.0 (MIT), https://github.com/blader/humanizer , sections §1–§26 and "When
  not to act". It is itself based on the Wikipedia page.
- cursor/plugins, `pstack/skills/unslop/SKILL.md`, https://github.com/cursor/plugins/blob/main/pstack/skills/unslop/SKILL.md ,
  rules 3, 5, 7–20, 22–33.
- Piotr Sarna and Cynthia Dunlop, *Writing for Developers: Blogs That Get Read* (Manning 2025), ch. 8 "The Bug Hunt
  pattern", public excerpt (title must not over-promise).
