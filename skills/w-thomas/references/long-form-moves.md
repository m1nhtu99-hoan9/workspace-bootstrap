# Long-form moves: how to hold a reader through a long engineering explanation

Thomas likes engineering creators who can talk about one technical topic for 30 minutes and keep it coherent,
entertaining and personal: Theo Browne, ThePrimeagen, Casey Muratori, Mitchell Hashimoto. What transfers from
them is the **plan** of a piece, not the surface. The surface (slang, caps, "ngl", a hot-take title, a
reaction face) is the cheapest part to copy and the part that carries no information. Copying it without the
plan produces clickbait and ragebait (AS37, AS38).

Their personality is earned by apparatus: a demo, a benchmark, the source document on screen, a steelman of the
other side. Remove the apparatus and the same voice reads as smug. So plan the apparatus first; the voice
follows.

Two books give the same lesson in written form. *Writing for Developers: Blogs That Get Read* (Sarna, Dunlop;
Manning 2025) teaches post patterns, each with a fixed set of slots. *Living Documentation* (Martraire;
Addison-Wesley 2019) teaches what knowledge belongs in a document at all, and for how long it stays true.

Labels as in `sources.md`: **V** verified in the source text, **P** title or heading verified and the move is
a reading of it, **I** inference.

## The planning card (fill it before the first sentence)

Use it for thomas-in-chat or team-reader text longer than one screen: an explainer, a design doc, a consult, a blog-style write-up.

1. **Pattern.** Which shape is this? Pick one from the table in "Post patterns" below. One pattern per piece.
2. **Reader and transfer.** "After this, <reader> can <do or decide what>." If nothing changes for the reader,
   do not write it (L-D1).
3. **Educational core in one sentence.** The one thing the reader learns that they could not get elsewhere. If
   you cannot write it, the topic is not ready (L-W3).
4. **Thesis, scoped to one artefact.** A claim someone could prove wrong, about a named file, run, spec or
   document (L1).
5. **Question list.** Three to five questions the piece answers, in order. They become the headings (L3).
6. **Apparatus per question.** For each question, the evidence you will show: a command and its output, a
   diff, a benchmark, a quote from the source, a trace. A question with no apparatus is an opinion; label it
   (L4, L-W9).
7. **What the reader already knows.** List it, then link it or skip it (L-D2).
8. **Disconfirming evidence.** The number or case that cuts against the thesis. It goes in the body, not in a
   footnote (L6).
9. **Title, last.** Write it after the body. Every word in it must be paid off in the body (L-W11). A hook title
   suits a piece the reader chooses to read; a piece they must act on gets the fact as its title (Step 0, AS37).

For a report to Thomas (thomas-in-chat), Minto still wins: the answer goes first. The arc (question list, dead ends,
payoff) belongs in the body under that answer, not as suspense in front of it.

## Planning moves from the creators (L1–L8)

| ID | Move | Write it as | Seen in | Copycat failure |
|---|---|---|---|---|
| L1 | **Thesis scoped to one artefact** | First paragraph names the thing under review and a claim about it that a reader could test | Muratori, "Clean" Code, Horrible Performance (2023): five named rules, then one question, how does code that follows them perform (V). Theo on a vendor feature: the claim and its scope in the first two sentences (P, third-party transcript) | A hot take about a whole field, with no artefact named |
| L2 | **State the other side before you argue** | List the rules, excuses or claims you will test, in their strongest form, before the first counter-argument | Muratori lists the five clean-code rules, and in "Performance Excuses Debunked" (2023) the five excuses, before refuting any (V); he gives clean code "the benefit of the doubt" on one design choice (V) | Mocking a weak version of the other side |
| L3 | **Declared question list** | Announce the questions; answer one per section, in order; if the order has to change, say so in one line | Theo announces the questions of a video and works them in order, and says when he swaps two sections (P, third-party transcript) | Tangents with no return; the reader cannot tell where they are |
| L4 | **One experiment per step, one metric throughout** | Each section changes one condition and measures the same thing the same way | Muratori re-times one loop per listing (V). Hashimoto, Ghostty Devlog 006 (2024): the devlog declares one metric, IO throughput, and every optimisation reports against it (V) | A new metric per section, so nothing compares |
| L5 | **Naive next to improved, before the numbers** | Show the plain version and the improved version side by side, then measure | Hashimoto shows the byte loop and the SIMD loop before any benchmark (P); Muratori numbers every listing (V) | Numbers with no code, so the reader cannot see the difference |
| L6 | **Report the number that hurts your claim** | Put the disconfirming result next to the headline one, with the reason for the gap | Hashimoto: 7.3x faster in the microbenchmark, about 2x in real wall time, slowed by "other bottlenecks" (V). Theo re-reads a vendor chart at a stricter success threshold and the headline shrinks (P) | Quoting only the best number |
| L7 | **Thesis as a refrain, verdict at the end** | Return to the one-sentence thesis at each section boundary; the last section is a verdict on it | Muratori revisits the five excuses one by one after the evidence (P); Theo closes sections by restating the thesis (P) | A closing summary that repeats the intro (AS2) |
| L8 | **Humour between claims, never inside them** | The claim stands alone as a plain sentence; the joke sits next to it and may sharpen it | All four (I). Prime's riffs end on a real point; Hashimoto's humour is a footnote or a one-word aside (P) | The joke carries the claim, so the claim cannot be checked |

ThePrimeagen adds one more shape, the **read, pause, react loop**: quote a passage of a source, stop, test it
against experience, then move to the next passage. It suits a review of someone else's document, an RFC or a
PR. The quote must be exact and short, and each reaction must add a fact or a test, not a mood (P, podcast
transcripts).

## Post patterns (*Writing for Developers*, Part 3)

The seven chapter titles are verified (V). The book's body was read only for the Bug Hunt excerpt; the other
outlines are readings of chapter headings and introductions (P).

| Pattern (ch.) | Use it when | Slots, in order | Trap |
|---|---|---|---|
| Bug Hunt (8) | explaining an investigation or incident | symptom and why it matters, hypotheses in order, dead ends with why each looked likely, breakthrough, fix, why the fix works, wider lesson | hiding the dead ends; a title that over-promises (V, excerpt) |
| Rewrote It in X (9) | a rewrite, migration or tool switch | measurable problem, the choice and its alternatives, surprises found mid-way, cost | evangelism: X is better because X is better |
| How We Built It (10) | a system tour or design journal | goal, constraint, design, what broke, what we would change | flexing without teaching |
| Lessons Learned (11) | a retro or post-mortem in prose | the story first, then each lesson tied to a moment in it | lessons with no story to anchor them |
| Thoughts on Trends (12) | an opinion about where a practice is going | the writer's standing for the opinion, the evidence, the claim, where it stops holding | a take with no earned basis |
| Non-markety Product Perspectives (13) | writing about a tool you build or sell | the technical problem, the mechanism, the product only as the vehicle | the product as the topic |
| Benchmarks and Test Results (14) | any performance or comparison claim | setup, commands, data, result with units, how to rerun, where it stops holding | synthetic numbers presented as real-world proof |

Book moves used in the planning card:
- **L-W3 Educational core before delivery** (ch. 3 headings: topic, educational core, then delivery) (P).
- **L-W9 Earned opinion**: state your standing (what you built or measured) before the take (ch. 12 intro) (P).
- **L-W10 Edit in passes**: structure and facts first, then flow, then clarity, then title, intro and headings
  (ch. 4 and 5 headings) (P).
- **L-W11 Title last, no over-promise** (Bug Hunt excerpt) (V).

## Knowledge moves (*Living Documentation*)

Chapter and section titles are verified from the publisher's contents (V). What each one means here is a
reading of the title (P), so name the move, do not quote the book.

| ID | Move | Write it as | Source section |
|---|---|---|---|
| L-D1 | **Transfer, not coverage** | "Reader X will know or do Y after this"; cut what moves no knowledge | ch. 1, "Documentation Is About Transferring Knowledge" |
| L-D2 | **Tell only what is unknown** | List what the reader knows; link or skip it; spend the words on the surprise | ch. 15, "Tell Only What's Unknown" |
| L-D3 | **Stable apart from volatile** | Goal, constraints and reasons in one block; versions, numbers and file names in another; volatile text links to stable text, not the reverse | ch. 9, "Evergreen Content", "Linked Knowledge" |
| L-D4 | **Record the rationale** | "We chose A over B because C; it costs D; revisit if E." Do not document speculation | ch. 4, "Recording Your Rationale", "Avoid Documenting Speculation" |
| L-D5 | **One diagram, one story** | The title states the message; every line is labelled; a "Not shown:" line | ch. 6, "One Diagram, One Story" |
| L-D6 | **Guided tour** | Choose the five to seven stops worth seeing, order them as a walk, give the reason at each stop | ch. 5, "Guided Tours and Sightseeing Maps" |
| L-D7 | **Known gaps, said out loud** | A short "what I did not check" block in every report | ch. 11, "Shameful Documentation" (reading) |

## Check before you send

- Can you point to the apparatus for every section? If a section has none, it is an opinion: label it, or cut it.
- Is the disconfirming number in the body?
- Does the title promise only what the body pays?
- Remove every informal beat. Does any claim disappear? If yes, the beat was carrying a claim: rewrite the
  claim as a plain sentence and keep the beat beside it (L8).
