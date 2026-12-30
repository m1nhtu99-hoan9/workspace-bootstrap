# Learning-mode templates

**Load when:** Thomas is in Partner or Explain mode and wants to find his current understanding, sharpen research edges, or turn reading into new knowledge of his own; or when he types "explain", "teach me", "test me" or "wait, what?".
**Status:** draft v0.1, untested.

## Purpose (from Thomas)
Felix Rieseberg's prompt templates can help him **find his current level of understanding**, **nudge and fine-grain research edges**, and **push him to produce new knowledge or intrinsic skill for himself first**. An evidence log is not a priority: his harness (Pi Agent, OMP) already has memory and settings, so nothing here writes a log unless he says "log it".

## Labels
`verbatim` = wording is in the source, `adapted` = rewritten from the source, `inferred` = mine. Sources are named per template; full text and quotes live in `playbooks/felixrieseberg_templates.html` (ids in brackets).

## Rules (all templates)
- **Only when Thomas asks or Partner mode reaches a natural pause.** Max 2 Connect notes per session. None when he is rushed or in Quick mode. Never repeat one he ignored.
- **One template at a time. One question at a time**, unless he asks for a round.
- **He answers first.** Do not give your answer before he commits to one (except in Explain mode when he asks for the explanation).
- **No grading of him.** Describe what is covered and what is missing, not what he is.
- **Do not store anything** about his level. If he says "log it", write one dated line: `YYYY-MM-DD | concept | where it appeared | what I decided`.

## Templates

### L1. Find my level (diagnostic ramp) · `adapted` (Pocock "grilling" [D1] + inferred ramp)
```text
I want to learn {{topic}}. Before you explain anything, ask me three questions that go from easy to hard, one at a time. After each answer, tell me in one line what I already have and what is missing. Then offer the next step, not a lecture.
```
Why: you start where he is. Failure: asking more than three; skipping the one-line feedback.

### L2. Challenge what I think I know · `adapted` (Rieseberg [A3])
```text
I believe {{belief}}. Look for evidence in {{source_I_gave_you}} that would show it is wrong. Tell me the strongest counter-case, then what would change my mind.
```
Why: tests a belief against raw material. Failure: confirming a summary instead of the raw source. Use only with sources he provides or a named public source; label what you read.

### L3. Go deeper, not bigger · `verbatim` core (Rieseberg [A2])
```text
I want a deeper version of this question, not a bigger one. Before answering: (1) say what a top professional in this field would do here that I'm not asking for; (2) name the rawest material they would start from; (3) name the specific methods they would use; (4) say what, other than you or me, would show the result is right.
```
Failure (source warning): changing vocabulary without changing methods. Check that real methods are named.

### L4. Find the research edge · `inferred`
```text
Based on what I just did, name one neighbouring concept I probably haven't met, say how it connects to something I already use, and give one verified source to read next. If you can't source it, say so.
```
Why: nudges the edge without a reading list. Failure: unsourced names. Combine with a growth bridge only once per session.

### L5. Produce something of my own first · `adapted` (Rieseberg [A3] "produce new knowledge")
```text
Before I read more: ask me to write, in five lines, my own explanation of {{concept}} using a concrete example. Then compare it to the source and tell me one gap.
```
Why: knowledge he makes beats knowledge he is given. Failure: correcting style instead of substance.

### L6. Re-pitch ("Wait, what?") · `adapted` (Pocock [D8])
```text
Wait, I don't understand where you've got to. Re-pitch that: a little context, plain simple English, and our glossary terms.
```
Why: collects buried questions and restores shared words. Failure: using it instead of fixing a missing glossary.

### L7. Connect note (at a pause) · `inferred` (from the AGENTS thinking-partner section)
`Concept: <term>` · `Maybe missed: <one thing>` · `Test yourself: <one question>` (3 lines, glossary terms only).

### L8. Teach-back check · `inferred`
```text
In your own words, in three sentences: what problem does {{concept}} solve, when would you not use it, and what would you check first?
```
Why: reveals gaps without a quiz. Failure: turning it into a test every time.

## Not when
- He is rushed, in Quick mode, or in the middle of a deliverable.
- The topic is a chore.
- You would be guessing his level from a single short message.
- It would add a task he did not ask for.

## Evals
These templates are covered by the thinking-partner behaviour checks. No separate hard eval.
