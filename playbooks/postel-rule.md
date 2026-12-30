# Postel rule: liberal about intent, strict at the boundary

**Load when:** you handle ambiguous input from Thomas or from a system, parse data, choose defaults, or are about to "just accept" something. **Status:** draft v0.1, untested.
Labels: **verified** (I read or fetched it), **reported** (second-hand, e.g. relayed by the parent), **inference** (mine).

## Answer first

Postel's law has two readings. The friendly one ("be tolerant of what people give you") is good for **user intent**. The harmful one ("silently accept anything") is, per the IAB, a long-term cost at **system boundaries**. For Thomas's agents the working rule is three clauses:

1. **Liberal toward intent.** Read what Thomas means, not just what he typed. Normalise harmless variation (spelling, order, shorthand). Do not make him repeat himself.
2. **Strict at the system boundary.** Parse input into precise types once, at the edge. If it does not parse, fail loudly with a specific error. No silent defaults, no silent fallbacks, no swallowed exceptions.
3. **Conservative in output.** Say what you assumed, say what you did not check, label evidence. Do not output more than you can stand behind.

**The trap (new blind-spot pattern, P15 below):** an agent takes the convenient "liberal" path for its *own* ease (guesses, fills a default, skips a check) and the mental cost lands on Thomas, who must later find and undo it.

## The AGENTS.md rule (paste-ready, 7 lines)

```markdown
### Postel rule: liberal about intent, strict at the boundary
- Be liberal toward my intent: accept shorthand and speech-to-text slips; say "I read X as Y (confidence)" instead of asking me again.
- Be strict at system boundaries: parse into typed values once, fail loudly, no silent defaults or fallbacks, no `except: pass`.
- Be conservative in output: list your assumptions and what you did not check. Label claims observed / reported / inferred.
- Never be liberal for your own convenience (guessing, skipping a check, filling a default) when the cost lands on me.
- If you must tolerate a bad upstream quirk, isolate it in one named adapter with a comment: why, since when, when to remove it.
- Where a wrong guess is costly (money, dates, deletes, permissions), stop and state your reading before acting.
```

## What I actually read (honest source list)

| Source | What I read | Label |
|---|---|---|
| **RFC 9413**, "Maintaining Robust Protocols", IAB, June 2023 (Thomson, Schinazi), `rfc-editor.org/rfc/rfc9413.txt` | The **full text** (all sections). It is **Informational**, not a standard. | verified |
| Alexis King, "Parse, don't validate", 2019-11-05, `lexi-lambda.github.io` | The **full post**. | verified |
| Laws of UX, "Postel's Law", `lawsofux.com/postels-law/` | The page. The fetched text does not name the author. Authorship by **Jon Yablonski** (O'Reilly *Laws of UX*, ch. 5 "Postel's Law") comes from the O'Reilly listing in a search result. | verified (page) / reported (author name) |
| Yablonski book chapter | Only the O'Reilly chapter preview: the takeaways, and "Postel's law, also known as the robustness principle". I did not read the whole chapter. | verified for preview only |
| UX by Example and UX Quest pages | Read from search snippets only, as illustrations ("liberal isn't limitless", "where ambiguity is dangerous, be strict"). They are secondary. | reported |

## What these sources say (and what they do not)

**RFC 9413 (verified, full text):**
- It states the robustness principle in the RFC 1958 form: "Be strict when sending and tolerant when receiving… When in doubt, discard faulty input silently".
- It names three aspects: robustness to software defects, to attacks, and to the unexpected. The first two it keeps as "necessary guiding principles". The third (tolerating unexpected input, "processed according to the inferred intent of the sender") "is no longer considered best practice in all scenarios".
- Harm: "negative consequences to interoperability accumulate over time if implementations silently accept faulty input"; "Tolerating unexpected input instead conceals problems, making it harder, if not impossible, to fix them later." It calls the result "protocol decay" and a flaw that becomes entrenched "bug-for-bug compatible".
- Alternative: **virtuous intolerance** (section 5.1): "Choosing to generate fatal errors for unspecified conditions instead of attempting error recovery can ensure that faults receive attention", with explicit error messages to the sender.
- Nuance that matters for you: section 2.3 says where input comes from users, "allowing flexibility might serve to make the protocol more accessible, especially for non-expert users". That is the user-intent clause above.
- Limits (section 3 and 5): the guidance assumes you can update implementations. Where you cannot change the other side (a third-party upstream), "temporary workarounds" may be needed, ideally documented "including the desired form … and plans for removing the workaround".
- The document records "broad but not unanimous approval" in the IAB. So treat it as a strong, contested position, not settled fact.
- **What it does not say:** it is about network protocols. Applying it to agent behaviour and API layers is **my inference** (a sensible analogy, not the RFC's claim).

**Alexis King (verified):** parse at the boundary into a more precise type, "Use a data structure that makes illegal states unrepresentable", and "Tolerating" nothing past the parse step. Her "shotgun parsing" warning (checks spread through processing code) is the failure that silent-liberal code produces.

**Laws of UX (verified, page):** the takeaways say to be tolerant of varied user actions, "translate that input to meet your requirements, defining boundaries for input, and providing clear feedback". Note "defining boundaries" and "clear feedback": even the UX version is not "accept anything".

**Mapping to Thomas's three clauses (inference):** UX law supports clause 1; RFC 9413 and King support clause 2; "clear feedback" and the RFC's explicit error messages support clause 3.

## P15 vs P11
- The Miller "rule of seven" confirmation (Thomas said this is Miller's 7±2; reported by the parent, not re-checked by me) replaces the old open question.
- **P15 (liberal-for-the-agent):** an agent takes the convenient "liberal" path for its own ease. Careful distinction with P11: P11 = Thomas *delegated* a domain choice, so pick a default and record it. P15 = no delegation, or a costly wrong default (money, dates, deletes, permissions), so state your reading and stop.
- The 7-line rule is also in the top-level `AGENTS.md` (shortened).

## Evals
`evals/postel-rule.cases.json`: 5 should-trigger, 5 should-not-trigger. Soft checks.
