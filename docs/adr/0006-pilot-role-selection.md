# ADR-0006: Pilot role selection

## Status

Accepted. The maintainer answered the Grill questions on 2026-12-11.

## Context

The Pilot has no role selection. The nine roles are optional, and no current
field records why a role ran. The maintainer wants the agent to choose freely
and leave an audit trail.

## Decision

1. The agent chooses the role freely for the work and records the role and the
   reason in the Pilot checkpoint.
2. The user does not pick from a role menu. An explicit request for a named
   role is still honoured.
3. The Pilot status prints the current role and its reason. A later session can
   audit why the role ran.

## Implementation obligations

- Add `Role` and `Role reason` fields to `scripts/checkpoint.sh` and the Pilot
  status output.
- Add a test for a recorded role and a missing reason.
- Update `docs/agents/pilot.md` and `docs/agents/roles.md`. Until then this
  record is a plan, not an active behavior.

## Consequences

- The checkpoint carries the role reason, so a later session can audit the
  choice.
- The role can vary between runs; the record makes the choice visible.
- The Pilot stays prompt-driven. This does not load a role automatically in a
  harness that cannot read the file.
