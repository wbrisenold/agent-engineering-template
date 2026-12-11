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
| Public template | A repository others copy to start their own project. It is not a released product and carries no release promise. |
| Full scaffold | The default template shape with every layer present. External agency agents are not copied until the user consents. |
| Pilot | The mode that owns the start and routes a child repository through the seven phases. It is not a second workflow. |
| Role | A model-neutral prompt contract for one kind of agent work. The harness supplies the model. |
| Role selection | The agent's choice of role for a piece of work, with the reason recorded. |
| Research brief | A source-cited summary of the first product statement, used as evidence in Grill. |
| Unblock ticket | A linked work item that removes a technical or research blocker. The parent is ready only after it closes. |
| Blocked | A ticket condition with an open blocker. It is never complete, and Ralph reports it instead of treating the queue as empty. |
| Agency gate | The hard stop at the end of Grill. The Pilot records an agency result before the spec may start. |
