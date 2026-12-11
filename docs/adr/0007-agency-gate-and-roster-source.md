# ADR-0007: The agency gate and its roster source

## Status

Accepted. The maintainer answered the Grill questions on 2026-12-11.

## Context

The agency finder is a hard stop at the end of Grill, but a missing roster
leaves the user to clone it. The adapter makes no network calls today. The
maintainer wants the gate, and wants the Pilot to get the roster from the
agency repository.

## Decision

1. The agency gate stays. The spec starts after an install or an explicit skip.
   There is no silent skip.
2. The Pilot fetches the roster from the agency repository when the checkout is
   missing. The fetch uses a pinned commit, records it in the agency lock file
   and verifies the MIT licence. It never runs the source installer.
3. A moved, missing or unverified source is a failure. The finder reports it and
   writes no match. It does not guess an agent.
4. The finder ranks matches. The Pilot installs only the selected agents, and
   only with explicit consent. The existing starter-role fallback stays, but it
   is shown for review, never installed automatically.

## Implementation obligations

- Add a fetch path to `scripts/agency-agents.py` with a pinned commit, licence
  check and lock update.
- Make a failed fetch fail closed, with a test for a moved source and a bad
  licence.
- Update `docs/agents/pilot.md`, `docs/automation/agent-compatibility.md`,
  `README.md` and the gate. Until then this record is a plan, not active
  behavior.

## Consequences

- The gate needs network access on a first run.
- A failed fetch is visible. An explicit skip still needs the user's choice.
- The pinned commit and lock make a later source change reviewable.
- The roster remains opt-in; no agency agent is copied by default.
