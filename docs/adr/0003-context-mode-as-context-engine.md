# ADR-0003: Context Mode as the preferred context engine

## Status

Accepted. Freebuff parts are configured but not verified on this machine.

## Context

Large command output, build logs and long files fill an agent's context. The
template already had a reading policy (`docs/agents/context-management.md`), a
checkpoint script and RTK compression. None of them stores the full output and
gives back a pointer to it.

Context Mode does that. It runs a local MCP server, executes code and shell
commands in a sandbox, indexes the output in a local SQLite database and
returns only a bounded view plus a retrieval reference. The parts that matter:

- Release `2.2.12`, tarball `context-mode.tar.gz`,
  sha256 `7f3bf7064f717333ebda319ed21c43dd92afdd4dd76a1777594f76858d6e84d4`.
- Licence Elastic-2.0. This repository is MIT. It stays a separately installed
  dependency; no upstream code is vendored.
- Node `>=24.15.0`, `node:sqlite` required.
- Eleven native hosts. **Freebuff is not one of them.**

## Decision

1. Context Mode is the preferred engine for large tool evidence. The template
   never requires it. Without it, the existing policy, checkpoint and raw
   output still work.
2. One entry point, `scripts/context-mode.sh`, reached through
   `./bin/tpl context`. It is not a second CLI: it is a subcommand of the
   existing router.
3. For Freebuff, write the two entries that ran on 2026-12-11. Hooks use
   `context-mode hook --agent claude-code`, the message format Freebuff sends.
   The MCP server runs as `sh -c 'cd <repo> && exec <launcher> server --agent
   codex'`, because the server needs the project directory. Record
   `harness=freebuff`, `hook_adapter=claude-code` and `server_adapter=codex` as
   separate facts. Never call this native support.
4. Native hosts (Claude Code, Codex, Gemini, Qwen, Copilot CLI, VS Code, Kiro,
   ZCode, Pi, OpenCode, OMP) use the upstream installer. The script prints the
   exact command and changes nothing.
5. Hooks and MCP entries are merged, never overwritten. Only entries this
   script wrote are removed again, and only through its own manifest.
6. RTK stays, but it is the secondary filter. Where Context Mode intercepts
   the same command, RTK must not run a second lossy pass over the same output.

## Consequences

- Saving space is measurable only where Context Mode runs. Reports must say
  `fallback` when it does not.
- `status` reports each layer separately: installed, MCP, hooks, approval,
  readiness. `configured` is not `verified`.
- The hook matcher is the one Freebuff needs, not the upstream Codex matcher
  (`^(Bash|apply_patch|...)$`). The report must not copy the upstream claim.
- Hook approval and encrypted credential storage are user actions inside the
  host. The script never grants approval and never rewrites a launcher to make
  a check pass.
- Licence and provenance are recorded in `THIRD_PARTY_NOTICES.md`.
- A Context Mode upgrade is a deliberate step, not an automatic one.
