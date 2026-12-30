# Public-facing writing: anti-slop + ASD-STE100

**Load when:** the artifact will be read by someone outside this chat (proposal, Confluence, Jira, PR text, README, slides, email, team docs). Not for private notes you keep.
**Status:** workspace rule 2026-10-18. STE wording is a working subset [G]; it is not the licensed ASD-STE100 dictionary. Do not invent STE rule numbers. Do not claim an anti-slop skill ran unless you loaded it this session.

Thomas had to repeat this. Treat an unproofread public draft as incomplete.

## Two passes, in this order

1. **STE pass (clarity and control).** Short sentences. One idea per sentence. Same term for the same thing. Active voice. Define a name at first use. No silent synonyms, no filler, no stacked noun strings.
2. **Anti-slop pass (voice).** Apply `w-thomas` §7 (its `references/anti-slop.md` holds the full rule set), then pstack `unslop` as a second check. Do not invent a skill. Do not claim a check ran when it did not.
3. **Proofread.** Read the whole artifact as posted. Fix spelling, broken names, leftover jargon, machine cadence, and any sentence that still needs the investigation thread to make sense.

STE wins when an anti-slop rewrite would reintroduce synonyms, hedges, or long sentences. Anti-slop wins when STE-correct text still sounds like a model. Score the result with `w-thomas-score --reader <reader-name> <file>`.

## STE working subset (public knowledge of the standard, not the spec)

ASD-STE100 is Simplified Technical English for technical documentation (ASD). Use these constraints on public text [G]:

- Prefer one word for one meaning. Do not switch labels mid-document.
- Keep sentences short. Split a sentence that carries two actions or two conditions.
- Use active voice and a clear subject.
- Write procedures as commands to the reader when the reader must act.
- Do not omit articles ("the", "a") if the result is ambiguous.
- Expand an acronym at first use: `ADR (Architecture Decision Record)`, then the short form.
- Do not rely on session nicknames, file-stem slang, or "as above" that points into chat.

If a term is a product or API name, keep the exact name and explain its role once.

## Done test

A reader who did not see the chat can: find the point, do the next step or know who must, and tell fact from proposal. If they cannot, the public draft is not done.
