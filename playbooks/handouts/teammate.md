# Handout: teammate (one page)

**What this is.** A set of working notes one engineer (Thomas) uses so his coding agents think with him and write careful code. You can reuse the technical parts. Nothing here is a team standard unless the team adopts it.

**Useful for you**
- `playbooks/glossary.md`: 190 named terms from books on architecture, resilience, code and design, each flagged V (verified in a source) or G (needs checking).
- `playbooks/declarative-design-principles.md`, `playbooks/object-design-principles.md`, `playbooks/functional-design-principles.md`: short principles with before/after pseudocode, "when not to apply", and a decision rule for a mostly-OO codebase.
- `playbooks/code-as-data-lens.md` and `tools/xray_readonly.py`: read-only git questions (hotspots, change coupling, ownership). They produce questions, never verdicts, and never rank people.
- `playbooks/refactoring-partner.md` and `playbooks/delivery-artefacts.md`: how to plan a change others depend on, and how to write the ticket, PR, spec or message.
- `playbooks/postel-rule.md`: be liberal about intent, strict at the boundary.

**How to try it:** run `python3 tools/validate_package.py` for a self-check. Read `AGENTS.md` for what to load when.

**Please note:** drafts only; no agent here sends, files or commits anything. Testing styles (TDD and others) are inspiration only. The package is a draft, untested against real agents, and some entries are flagged G (needs checking).
