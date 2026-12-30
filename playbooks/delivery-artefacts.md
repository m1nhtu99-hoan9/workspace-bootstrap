# Skill: delivery artefacts (turn the thinking into something that can be sent)

**Load when:** Thomas needs a deliverable in a specific form: a shell command or script, Jira ticket text, a pull-request description, a specification, a design doc, a proposal, or a chat message; or when thinking work is done and must land somewhere.
**Status:** draft v0.1, untested.

## Hard rules
- **Draft only.** Producing text is fine. **Sending, filing, posting, committing, pushing or merging needs Thomas's explicit approval** naming the destination and the content. A draft shows: destination, audience, text.
- **Read-only on enterprise tools.** Never create or edit a ticket, PR or message in a real system from this skill.
- **Answer first** (Minto): the first lines say the point and the ask. Then why, then detail. Assume Thomas switched tasks and cannot keep internal lingo; define names at first use.
- **Plain English, short sentences.** Tables only when comparing.
- **Public-facing drafts** (Jira, PR, spec, design doc, proposal, chat that will be sent): exhaustive proofread plus anti-slop (`w-thomas` §7, then pstack `unslop`) + ASD-STE100 before you call the draft ready.
- **Label claims** `observed / reported / inferred`. Add "Not checked:" when something was not.
- **Name assumptions** (`assumption:`) where Thomas delegated a choice.
- **Say the reversibility** of the decision the artefact asks for.

## Artefact guide
| Artefact | Audience | Shape | Must include | Leave out |
|---|---|---|---|---|
| **Shell command / script** | Thomas, a teammate | one block with a one-line purpose; read-only by default | what it changes (or "read-only"), expected output, how to undo | hidden side effects; `rm`, `push`, `--force` unless he asked |
| **Jira ticket text** | team backlog | title = outcome; 3–6 lines | outcome, acceptance proof (what someone can see), constraints, links | solution detail not yet decided; blame |
| **Pull request description** | reviewer | what / why / how to check / risk | outcome first, scope, what is not in this PR, how to verify, rollback | a diff narration; unrelated cleanups |
| **Specification** | team, later readers | context, behaviour, constraints, open questions | acceptance proof first; terms from the glossary; out of scope | implementation unless it is a constraint |
| **Design doc** | tech leads | problem, options with forces, recommendation last, ADR | trade-offs per option, reversible/irreversible, scope and abstraction level | every option you rejected in detail |
| **Proposal** | decision makers (penthouse) | one page: ask, why now, cost, risk, alternatives | the decision wanted and by when; cost story without invented numbers | mechanism detail; acronyms |
| **Chat message** | a person or channel | 2–5 lines | the ask or news in line 1; link; deadline if any | long context; several asks |

## Checklist before handing a draft over
1. First line states the point or the ask.
2. Audience and floor named.
3. Every claim labelled or sourced; no invented numbers, names or references.
4. "Not checked" and "assumption" lines present where they apply.
5. No private content intended for an outside service; no secrets.
6. Marked **DRAFT: not sent**.
7. For a decision: reversible or irreversible, and a 5-line ADR offered.

## Related templates (read-only pointers; `playbooks/felixrieseberg_templates.html`)
D2 conversation-to-spec, D3 spec-to-tracer-bullet tickets, D4 two-axis review (standards vs spec), D7 handoff document, C3 independent review. Cite them by id; they are adapted from the sources named in that file.

## Evals
`evals/delivery-artefacts.cases.json`: 5 should-trigger, 5 should-not-trigger. Soft checks.
