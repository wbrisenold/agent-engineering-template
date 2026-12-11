# ADR-0008: Harness detection and setup

## Status

Accepted. The maintainer answered the Grill questions on 2026-12-11.

## Context

Harness hooks and restarts are manual. The maintainer wants initialization to
identify the running harness and set up the project for it. Freebuff can use a
Claude-compatible hook format where its documentation says so. A bad hook can
block or kill a session.

## Decision

1. Initialization detects Freebuff, Claude Code or Codex. The order is an
   explicit `--harness` flag or `AGENT_HARNESS`, then the harness's documented
   environment markers, then a question. A directory guess alone is not enough.
2. It proposes the matching hooks and project setup. It installs only with
   `--yes`. It prints the exact restart step and never restarts or kills the
   harness itself.
3. Freebuff uses the Claude-compatible hook format only where the Freebuff docs
   support it. The plan says which adapter is used; the report does not call it
   native support.
4. OpenInterpreter is the optional fourth harness from ADR-0004. It reads
   `AGENTS.md` and `.agents/skills`; it is not the hook installer for Freebuff
   or Claude.
5. The other adapters stay best effort.

## Implementation obligations

- Add a harness detection helper and a consent prompt to initialization.
- Add tests for the explicit flag, each documented marker, an ambiguous case
  and a declined install.
- Update `docs/automation/agent-compatibility.md`, `docs/agents/hooks.md`,
  `AGENTS.md` and the gate. Until then this record is a plan, not active
  behavior.

## Consequences

- Setup writes user or project configuration. Consent and a printed restart
  keep a bad hook from killing the session.
- The user may need to restart the harness before a hook or skill is visible.
- OpenInterpreter adds a compatibility row, not a dependency.
- Ambiguous detection asks rather than guessing.
