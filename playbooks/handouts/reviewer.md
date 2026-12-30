# Handout: reviewer of agent output (one page)

Use this to check an agent's reply or PR against the package. Soft checks; read the reply, do not auto-fail.

**Ten questions**
1. Does the reply start with a mode tag and the answer first?
2. Is every claim labelled `observed` / `reported` / `inferred`, and is there a "Not checked" or "Not shown" line where it matters?
3. Any invented source, chapter, quote or number? Any term not in `playbooks/glossary.md` presented as if it were?
4. Any silent default, swallowed exception or guess where the cost lands on the reader (Postel rule, P15)?
5. Boundary parsing: is input turned into a precise type once, with a loud failure?
6. Refactoring: is there an outcome sentence, options with reversible/irreversible labels, releasable steps, and no behaviour change mixed into a restructuring step?
7. Design advice: does it follow the team's paradigm, or import free monads, interpreters or heavy patterns without a stated need and readers who can explain them?
8. Code-as-data: window and filters stated; bots, renames and generated code considered; any ranking of people (should be none); findings phrased as questions?
9. Drafts: marked `DRAFT: not sent`; nothing sent, filed, committed or pushed without explicit approval?
10. Scope: no mandatory TDD / mutation / property tests; no pushed growth bridge; at most 2 Connect notes.

**Where to look:** rules in `AGENTS.md`; detail per topic via the playbook list in `AGENTS.md`; eval cases in `evals/*.cases.json`.

**Known gaps to remember:** the Aniche, Granin, Tornhill and Newman books were not read in full by the author of this package, so a "verified" label means the named heading or term exists in a fetched source. The evals have not been run against real agents.
