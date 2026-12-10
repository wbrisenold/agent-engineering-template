# Agent compatibility

| Harness | Instructions | Skills | Shell | Subagents |
| --- | --- | --- | --- | --- |
| Claude Code | `CLAUDE.md` → `AGENTS.md` | `.agents/skills` or `/skill` | yes | yes |
| Codex | `AGENTS.md`, `.agents/skills` | read `SKILL.md` | yes | limited |
| Gemini CLI | `GEMINI.md` → `AGENTS.md` | read `SKILL.md` | yes | limited |
| Cursor | `AGENTS.md` | pasted or read | yes | no |
| Copilot | `AGENTS.md` | read `SKILL.md` | in codespaces | no |
| Aider | `AGENTS.md` via `--read` | read `SKILL.md` | yes | no |
| OpenCode | `AGENTS.md` | `.agents/skills` | yes | yes |

No skill depends on a slash command. Each `SKILL.md` is a procedure a harness
can follow when it reads the file; slash commands are a convenience layer.

Discover capabilities; do not assume memory, subagents, shell access or
network. When a harness cannot run a step, say which step and do the rest.
