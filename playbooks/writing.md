# Writer reference

**Load when:** drafting or revising any human-facing artefact, or reporting to Thomas. **Status:** in use.

Read for any human-facing drafting or revision: documents, reviews, comments, proposals, explanations and updates, internal or public. The canonical principles are in [workspace instructions, “Writing for other readers”](../AGENTS.md#3-feedforward-by-activity). Apply those instructions; this reference adapts them to the surface rather than defining another policy.

**Reports to Thomas** and **public-facing artefacts** have extra rules below. He had to repeat them. Missing them is a failed handoff, not a style preference.

## Reports to Thomas (Minto layers)

Load `w-thomas` (reader `thomas-in-chat`, §3) and write to its Minto layers: governing thought first, grouped reasons, details with names defined at first use. Quick mode still uses layer 1. Do not open with mechanism, session nicknames, or "as we discussed".

Status updates in the route table below follow this same stack.

## Public-facing artefacts

If a human will read the text outside this chat, it is not done until:

- an exhaustive proofread of the posted form, and
- an anti-slop + ASD-STE100 edit ([`playbooks/public-writing-ste.md`](public-writing-ste.md)).

Anti-slop is `w-thomas` §7, then pstack `unslop` as a second check. Score the draft with `w-thomas-score --reader <reader-name> <file>`. Never claim either ran if you did not run it.

## Choose the reader's route

Before drafting, identify the reader, what they need to understand or do, and the context they may lack. Usually keep this preparation implicit. Choose the smallest form that supports the task:

| Surface | Useful entry and route |
|---|---|
| Code review or GitHub/PR comment | Finding or question → exact symbol/location → consumer-visible consequence → evidence or reproducer → actionable correction. Distinguish a blocking defect from a suggestion. |
| Proposal or decision document | Recommendation → named present struggle → mechanism and alternatives → proof, trade-off and stop condition. Make ownership and unknowns visible without allowing them to displace the call. |
| Explanation or how-to | Direct answer → minimal context → concrete mechanism/example → usable next step. Introduce unfamiliar identifiers where the reader first needs them. |
| Status update | Minto: governing thought I can use after a context switch → grouped reasons → details with names defined. Distinguish completed, tested and running. No internal lingo in layer 1. |
| Public proposal, Confluence, Jira, PR, README, slides | Same route as the matching row, then STE + anti-slop + full proofread before you call it done. |

These are routes, not mandatory headings or sentence templates. In exploratory discussion, use the workspace's options-and-recommendation convention; when delivering the resulting artefact, make its answer or purpose easy to find.

## Apply technical precision, then check the draft

Name the real actor or component and say the consequence (`w-thomas` §1 and §6.4 own the rules). Before you call it done, read the draft once from the seat of the reader (`w-thomas` Done check) and score it with `w-thomas-score --reader <reader-name> <file>`.

Drafting authorisation is not publication authorisation. Keep evidence, privacy and external-action restrictions in force.
