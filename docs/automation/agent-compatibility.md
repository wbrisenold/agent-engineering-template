# Agent compatibility

The template depends on Markdown, a shell and Git. It does not depend on a
model provider, a runtime, Bun, TypeScript, Docker or one harness. A harness
supplies tools and context management; the model supplies reasoning.

## Capability levels

| Level | What the harness has | How the work runs | What the agent may claim |
| --- | --- | --- | --- |
| **Native** | Subagents, parallel tool calls, hooks, compaction | Parallel read-only work; one writer; native reviewer | Independent subagent review, parallel run, hook installed |
| **Portable** | One agent, sequential turns, shell | Roles run as separate passes; checkpoint on disk | Self-review; sequential checks |
| **Minimum** | Markdown and limited tools | One agent follows the plan in order; handoff written to disk | Only the steps that actually ran |

Never claim a subagent, parallel run, hook or context change that did not
happen. Say which level ran in the final report.

## Capability probe

At session start, discover; do not assume:

- Can the harness read `AGENTS.md` and `SKILL.md` files?
- Does it have shell, Git and network access?
- Can it spawn subagents or parallel read-only tools?
- Can it install a hook, and does it need a restart?
- Does it compact context, and can it write a checkpoint first?

Record missing capabilities as limits. A harness without subagents still does
the whole task; it loses independence, not completeness.

## Harness matrix

| Harness | Instructions | Skills | Shell | Subagents |
| --- | --- | --- | --- | --- |
| Claude Code | `CLAUDE.md` → `AGENTS.md` | read `SKILL.md` | yes | yes |
| Codex | `AGENTS.md`, `.agents/skills` | read `SKILL.md` | yes | limited |
| Gemini CLI | `GEMINI.md` → `AGENTS.md` | read `SKILL.md` | yes | limited |
| Cursor | `AGENTS.md` | pasted or read | yes | no |
| Copilot | `AGENTS.md` | read `SKILL.md` | in codespaces | no |
| Aider | `AGENTS.md` via `--read` | read `SKILL.md` | yes | no |
| OpenCode | `AGENTS.md` | read `SKILL.md` | yes | yes |
| Freebuff | `AGENTS.md` | read `SKILL.md` | yes | yes |
| DeepSeek, Grok or local models | through a harness | read `SKILL.md` | harness-dependent | harness-dependent |

A model is not a harness. A strong model in a harness without tools cannot run
the gate; a weaker model in a full harness can. Judge the pair.

## Roles and capability probe

`.agents/roles/` holds the prompt contract for each role. A harness with a
system-prompt option loads the file; one without can paste or read it. The text
has no model ID, so the same role works with any model.

`./bin/tpl capabilities` reports the level, declared tools and context budget.
It cannot detect subagents, so set `AGENT_SUBAGENTS=1` only when the harness
really has them, or set `AGENT_CAPABILITY_LEVEL` to the level you verified.
Wrong declarations produce false review claims; see `docs/agents/roles.md`.

## Optional TUI sessions

`scripts/tmux-agent.sh` starts a namespaced detached session, sends text with
bracketed paste (TUI apps drop rapid keystrokes without it), captures the pane
and can save an ignored log. It needs `tmux` and is never part of the gate's
required toolchain. Use the harness's own background process support first.

## Skills and commands

No skill depends on a slash command. Each `SKILL.md` is a procedure a harness
can follow when it reads the file. Skills install once, in `.agents/skills/`;
custom skills live in `.agents/custom-skills/`. If you want a harness-native
`/skill` command, symlink that directory into the harness's own skill path; do
not copy it, because two copies drift. The official installer's per-harness
flags make copies.

## Freebuff and Claude Code files

Freebuff reads the root `AGENTS.md`; if it is empty, it reads `CLAUDE.md`. The
Claude-style harness also reads `.claude/CLAUDE.md`. It loads project skills
from `.claude/skills` and `.agents/skills`; `.agents/skills` wins on a name
collision. It does **not** document loading Claude Code subagents from
`.claude/agents`.

Agency-agents is a Claude Code subagent roster. To use it with Freebuff,
install selected agents as skills; the roster is opt-in and no agent is copied
default. The adapter reads the agent Markdown and
writes `SKILL.md` files directly to `.agents/skills`; it does not run the
checkout's installer:

```bash
git clone https://github.com/msitarzewski/agency-agents /tmp/agency-agents
git -C /tmp/agency-agents checkout <pinned-commit>
./bin/tpl agency --source /tmp/agency-agents --division engineering --yes
```

At the end of Grill, the Pilot runs:

```bash
./scripts/pilot.sh grill-done --text "$(cat docs/automation/grill-summary.md)"
```

It runs the finder, records the result, and advances to spec only after you
rerun with `--yes` to install the matches or `--skip` to choose no agents.
The finder alone is read-only:

```bash
./bin/tpl agency find --text "a web app for shift workers" --limit 5
```

It ranks the roster, prints the matches and the install command without
consent pre-filled, and writes nothing. It uses `/tmp/agency-agents` or
`AGENCY_AGENTS_SOURCE` when `--source` is absent. An empty or product-only
summary gets a small generic starter set; review it before installation.

Use `--agent` for one agent, `--all` for the whole roster, `--dry-run` first,
and `--force` to replace an existing skill. The adapter makes no network calls,
does not execute the checkout, and does not create `.claude/agents`. It writes
`.agents/skills/agency-agents.lock` with the source commit and installed
skills. The agency-agents licence is MIT; see `THIRD_PARTY_NOTICES.md`.
Freebuff reads the new skills at the next chat if the current session already
loaded them.

In Freebuff Desktop, enable **Project instructions** before relying on
`AGENTS.md`; the official docs say it is off by default.

## Skill activation hooks

The optional skill hooks are copied from the MIT
[claude-code-infrastructure-showcase](https://github.com/diet103/claude-code-infrastructure-showcase).
They use the same events in Claude Code and Codex:

| Event | Hook |
| --- | --- |
| `UserPromptSubmit` | `skill-activation-prompt.sh` |
| `PreToolUse` | `skill-verification-guard.sh` |
| `PostToolUse` | `post-tool-use-tracker.sh` |
| `PostToolUse` on `Skill` | `skill-activation-tracker.sh` |

Claude Code reads `.claude/settings.json`. Codex reads `.codex/hooks.json`
through `_codex-adapter.sh`, which sets `CLAUDE_PROJECT_DIR` and translates
`apply_patch` events. Freebuff reads the user-level `~/.agents/hooks.json`; the
installer writes that file and keeps the Context Mode entries.

Run `npm install --prefix .claude/hooks` (or
`(cd .claude/hooks && bun install)`) once, then
`./bin/tpl skill-hooks setup --harness claude|codex|freebuff --apply`. The
hook runtime needs Node 18 or later and `jq`. A missing dependency fails open.
The rules are advisory (`suggest`), not blocking. Optional Stop hooks are not
enabled because they need project-specific build checks. See
`docs/agents/hooks.md`.

## Default policy across harnesses

Ponytail and Caveman are Markdown skills. RTK is the only tool that depends on
the harness. `scripts/rtk.sh hook` installs it for the detected harness, or
name one: `claude`, `codex`, `gemini`, `copilot`, `opencode`, `cursor`. The
harness restarts before the hook runs; Codex asks you to trust it in `/hooks`.
Until then, prefix the noisy command yourself. When RTK is missing, run
`scripts/rtk.sh ensure` first; if that fails, run the raw command and say so
once.

## Context and recovery

When the harness supports compaction, write a checkpoint with
`scripts/checkpoint.sh` before it runs. When it does not, the same checkpoint
plus `docs/automation/progress.md` is the handoff. The checkpoint cannot change
the model's window; it preserves the facts that must survive a new context.

## Optional browser work

Browser automation is useful for web projects and is never required here. If a
harness has a browser tool, use it for web verification and say which tool ran.
A non-web project does not install a browser, Chrome DevTools MCP or a network
service to satisfy this template.
