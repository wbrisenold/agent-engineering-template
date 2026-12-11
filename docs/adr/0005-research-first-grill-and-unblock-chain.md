# ADR-0005: Research-first Grill and an unblock chain

## Status

Accepted. The maintainer answered the Grill questions on 2026-12-11.

## Context

The agent guesses when it lacks a fact, and a ticket can stop on a blocker.
The maintainer wants the first product statement researched, every spec section
covered before the spec is written, and every technical or research blocker
turned into a ticket and drained. The last30days skill is MIT, supports many
harnesses and needs Python 3.12+, Node, network access and optional API keys.
The repository's trust rule keeps executable code out of `.agents`.

## Decision

1. The first product statement triggers a research brief. The Pilot uses a
   pinned copy of `last30days` under `tools/`, not `.agents`. It runs after the
   first statement and before the deep Grill. The brief cites its sources.
   Official documentation answers technical facts; last30days answers product
   and market questions. If the tool cannot run, the Pilot creates a research
   unblock ticket or asks the user; it does not continue to the spec on a guess.
2. The Pilot never fills an unknown fact with a guess or skips it. If a ticket
   needs an unknown technical or research fact, the Pilot creates one linked
   unblock ticket. It drains that ticket first. The parent becomes ready when
   the unblock ticket closes. The chain continues until no technical or
   research blocker remains.
3. Human-only blockers stop the chain. A password, payment, legal answer or
   product choice is reported to the user; the Pilot does not invent it. A
   cycle breaker and the existing time budget stop a chain that cannot finish.
   A stop is reported as `blocked`, never as complete.
4. `blocked` is a ticket condition and a Ralph result, not an eighth Pilot
   phase. Ralph must separate an empty ready queue from a queue whose remaining
   tickets are all blocked, print the blocked tickets and exit non-zero. The
   Pilot keeps its phase and shows the blocked reason.
5. Grill exits only when every spec section is covered: problem, objectives,
   stories, requirements, constraints, acceptance criteria, exclusions and
   risks. The spec is written from those answers, not before them.

## Implementation obligations

- Change `AGENTS.md`, `docs/agents/pilot.md`, `docs/engineering/workflow.md`,
  `scripts/pilot.sh grill-done` and the audit/gate together. Until then this
  record is a plan, not an active behavior.
- Make `grill-done` refuse until the eight spec sections and the research brief
  are recorded. Add the no-guess rule to the audit checklist.
- Add tests for a missing section, a missing research brief, an unknown fact
  that creates an unblock ticket, an all-blocked queue and a cycle.
- Add a pinned `tools/last30days` copy with its licence notice, wrapper and
  prerequisites. It must not be loaded as a `.agents` skill.

## Consequences

- The first Grill is slower and needs network access. A failed research run is
  visible and does not become a silent guess.
- The vendored tool adds size, Python and Node dependencies, a licence notice
  and an update path. It stays outside the Markdown-only `.agents` trust
  boundary.
- The unblock chain can create many tickets. The cycle breaker and time budget
  bound it; a human blocker still stops it.
- The spec is more complete before tickets are written, but the interview is
  longer.
