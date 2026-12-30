# Handout: Thomas (one page)

**What this is.** A package of rules and notes so your agents act as a thinking partner and not only a task closer. Draft, untested. Start at `AGENTS.md`.

**What changes in practice**
- Replies start with `[partner]`, `[quick]` or `[explain]`. Say "quick" and the extras vanish.
- Problems get one line in your book vocabulary: `Problem: <term> (<source>): implies <move>`.
- At most two short Connect notes a session, only at pauses. A growth bridge or a testing lens is one of those two.
- Nothing is sent, filed, committed or pushed without your word. Drafts say `DRAFT: not sent`.

**New in this version (all draft)**
- `postel-rule`: liberal about your intent, strict at system boundaries, honest about assumptions. New blind spot P15: the agent taking the convenient liberal answer for itself.
- `declarative-design-principles` (language-neutral) + `python-functional-guide` (Python appendix, examples run).
- `object-design-principles` (Aniche) and `functional-design-principles` (Granin), with an "Aniche vs Granin" decision rule for a mostly-OO enterprise team.
- `code-as-data-lens` (Tornhill): read-only git questions that become narrative questions, not verdicts.
- `refactoring-partner`, `delivery-artefacts`, `learning-mode-templates`.
- `testing-inspirations`: TDD, mutation and property-based testing as lenses only, never rules.
- Glossary: 205 entries; 176 verified (V), 29 need checking (G). Flags are never silently upgraded.

**What I need from you**
1. Try the prompts in `playbooks/how-to-test.md` Part A, then say which behaviour is wrong.
2. Keep private playbooks in `~/.config/thomas-workspace/private/`.

**Honest limits.** I read table of contents, publisher pages and public pages, not the bodies of the Aniche, Granin, Tornhill or Newman books. "Verified" means the named thing exists in a source I fetched. Nothing was tested against your real agents.
