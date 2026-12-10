# Glossary

Domain language for this template. Use these words exactly; do not drift to
synonyms. Add terms only when a decision fixes their meaning.

| Term | Meaning |
| --- | --- |
| Canonical checkout | The one local clone of a repository that development uses. |
| Warm build | A build that reuses valid dependencies and caches from earlier builds. |
| Cold build | A build from removed artifacts; slower, used only when a warm build cannot work. |
| Quality gate | The single command that runs every applicable check: `./bin/tpl check`. |
| Tracer bullet | A small end-to-end slice that proves the architecture works. |
| Prototype | Disposable code that answers one question; never merged as production. |
| Home repo | The control repository that holds standards, skills and a registry of projects. |
| Child repository | A project repository with its own history, remote, issues and tests. |
| Skill | A `SKILL.md` folder that tells an agent how to do one kind of work. |
| Agent harness | The program running the model: Claude Code, Codex, Gemini CLI, Cursor, Aider, or another. |
| Definition of done | The verified checklist in `docs/engineering/quality-gates.md`. |
| Audit | The proportionate pre-, continuous and post-execution check of requirements, scope, evidence and risk. |
| Checkpoint | The local `docs/automation/state.md` record of task, git state, validation and next action; ignored by Git. |
| Context budget | The reading and recording limit for a task; it never changes the model's real context window. |
| Capability level | Native, Portable or Minimum: what the harness can do and what the agent may truthfully claim. |
