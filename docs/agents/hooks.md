# Hooks

The template has two optional hook families: the session-start reminder and
the skill-activation hooks. They are separate. A harness can use one, both or
neither.

## Session start

`scripts/session-start.sh` shows the active Pilot record, checks a normal
checkpoint, or says there is no checkpoint. It writes nothing.

For Claude Code, add this to `.claude/settings.json` if you use it:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          { "type": "command", "command": "./scripts/session-start.sh" }
        ]
      }
    ]
  }
}
```

The template does not merge this session-start entry automatically. Hook
formats differ, and a bad hook can block a session.

For other harnesses, run `scripts/session-start.sh` at the start of the session,
or read `docs/automation/state.md` and `AGENTS.md` first.

## Skill activation

The four essential hooks come from
[claude-code-infrastructure-showcase](https://github.com/diet103/claude-code-infrastructure-showcase)
(MIT), vendored at commit `07f75ce3c301259e857343596e7883b8ce5a9f50`. They are
copied under `.claude/hooks/`; the source is not downloaded at run time.

| Hook | Event | Purpose |
| --- | --- | --- |
| `skill-activation-prompt` | UserPromptSubmit | Read the prompt and suggest a skill from `.claude/skills/skill-rules.json`. |
| `skill-verification-guard` | PreToolUse on edits | Enforce a `block` rule. All template rules are `suggest`, so this does not block an edit. |
| `post-tool-use-tracker` | PostToolUse on edits | Record edited files for later checks. |
| `skill-activation-tracker` | PostToolUse on the Skill tool | Clear a pending skill after it is activated. |

The rules are in `.claude/skills/skill-rules.json`. They name skills in
`.agents/skills/` and `.agents/custom-skills/`. Every template rule uses
`suggest`; the guard is present but dormant for a project that chooses a `block`
rule. Change one rule to `block` only after its check is reliable.

### Requirements

- Node.js 18 or later.
- `jq` for the edit tracker and the Codex adapter.
- `npm install --prefix .claude/hooks`, or
  `(cd .claude/hooks && bun install)`, for the hook runtime.

The hooks fail open. If Node, `jq` or the runtime is missing, the hook prints a
short message and exits 0. It must not stop a session. The wrapper checks for
`node` itself before it invokes the `tsx` shim, so a shim without Node cannot
produce exit 127. C59 tests that path.

### Install

```bash
npm install --prefix .claude/hooks
# or: (cd .claude/hooks && bun install)
./bin/tpl skill-hooks status
./bin/tpl skill-hooks setup --harness claude --apply
./bin/tpl skill-hooks setup --harness codex --apply
./bin/tpl skill-hooks setup --harness freebuff --apply
```

`setup` merges. It keeps every unrelated hook, including the Context Mode
`PreToolUse` and `PostToolUse` entries. It is idempotent. Without `--apply` it
prints the plan and writes nothing. `remove --apply` removes only the four
skill hooks and keeps everything else.

The target files are:

| Harness | File |
| --- | --- |
| Claude Code | `.claude/settings.json` |
| Codex | `.codex/hooks.json` |
| Freebuff | `~/.agents/hooks.json` |

Claude Code and Codex use the committed project config. Freebuff uses the
user-level file, so its installer must run on each machine. The Codex adapter
sets `CLAUDE_PROJECT_DIR` and translates `apply_patch` events.

After setup, restart the harness. Codex asks you to trust the project hooks in
`/hooks`. The hooks run on the next session, not inside the current one.

### Optional Stop hooks

The four active hooks are the intended scope. The showcase also has Stop
samples: TypeScript checks, a build-check loop, an error-handling reminder and
a session-doc indexer. They are not installed here. They need project-specific
build commands, `jq`, a native SQLite dependency or a Gemini key, and the
showcase registers only the session-doc updater. A bad Stop hook can block
every finished turn. Add one only after its check runs cleanly on the project.

## Context Mode

Context Mode writes its own `PreToolUse` and `PostToolUse` entries to
`~/.agents/hooks.json`. The skill-hook installer leaves those entries alone.
When both run, Context Mode handles large tool output; the skill hooks handle
prompt-to-skill suggestions. See `docs/agents/context-mode.md`.
