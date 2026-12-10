# Agent compatibility

| Harness | Instructions | Skills | Shell | Subagents |
| --- | --- | --- | --- | --- |
| Claude Code | `CLAUDE.md` → `AGENTS.md` | read `SKILL.md` | yes | yes |
| Codex | `AGENTS.md`, `.agents/skills` | read `SKILL.md` | yes | limited |
| Gemini CLI | `GEMINI.md` → `AGENTS.md` | read `SKILL.md` | yes | limited |
| Cursor | `AGENTS.md` | pasted or read | yes | no |
| Copilot | `AGENTS.md` | read `SKILL.md` | in codespaces | no |
| Aider | `AGENTS.md` via `--read` | read `SKILL.md` | yes | no |
| OpenCode | `AGENTS.md` | read `SKILL.md` | yes | yes |

No skill depends on a slash command. Each `SKILL.md` is a procedure a harness
can follow when it reads the file. This repository installs skills once, in
`.agents/skills/`. If you want a harness-native `/skill` command, symlink that
directory into the harness's own skill path; do not copy it, because two
copies drift. The official installer's per-harness flags make copies.

## Default policy across harnesses

Ponytail and Caveman are Markdown skills: any harness that reads `AGENTS.md`
can follow them, and none needs a plugin. RTK is the only one that depends on
the harness. `scripts/rtk.sh hook` installs it for the detected harness, or
name one: `claude`, `codex`, `gemini`, `copilot`, `opencode`, `cursor`. The
harness restarts before the hook runs; Codex asks you to trust it in `/hooks`.
Until then, prefix the noisy command yourself. When RTK is missing, run
`scripts/rtk.sh ensure` first; if that fails, run the raw command and say so
once.

Discover capabilities; do not assume memory, subagents, shell access or
network. When a harness cannot run a step, say which step and do the rest.
