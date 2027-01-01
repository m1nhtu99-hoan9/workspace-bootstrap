# Workspace Orchestration

These role contracts are installed under `.agents/agents/` as the tool-neutral
source for workspace subagent behaviour. `workspace-harness-init` generates tool-native Cursor profiles under
`.cursor/agents/` and local Copilot profiles under `.github/agents/`.

The parent agent is always the orchestrator. Subagents never create branches,
edit central work records, commit, push, open pull requests, or spawn nested
agents.

Parent and subagents inherit workspace-root `AGENTS.md` thinking-partner
rules, Postel rule, and Hard stops. Default to one worker at a time unless the
work is independent read-only research. Subagents return a short summary and
write full results to files. Use `playbooks/glossary.md` when naming a
problem. Never rank people from repository history.

Default limits:

- maximum parallel subagents: 3;
- maximum subagent depth: 1;
- implementation and evaluation repair rounds: 3;
- review rounds: 3.

Generated tool profiles are managed files. Re-run `workspace-harness-init` to update
them; do not edit generated copies directly.

These portable roles are not generated from, and must not inherit, any
project-specific subagent profiles that may coexist in a local `.cursor/agents/`
directory.

The Cursor evaluator profile is not marked `readonly` because it must execute
validation commands. Its role contract still forbids edits, and the parent must
compare Git state before and after evaluation. Copilot receives the narrower
`read`, `search`, and `execute` tool set directly.