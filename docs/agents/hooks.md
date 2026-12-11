# Session-start hooks

`scripts/session-start.sh` shows the active Pilot record, checks a normal
checkpoint, or says there is no checkpoint. It writes nothing.

## Claude Code

Add this to `.claude/settings.json` if you use Claude Code:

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

## Other harnesses

If the harness has a session-start hook, run the same command. If it does not,
run `scripts/session-start.sh` at the start of the session, or read
`docs/automation/state.md` and `AGENTS.md` first. The template does not install
a hook automatically; hook formats differ and a bad hook blocks the session.
