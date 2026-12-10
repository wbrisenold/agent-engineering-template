# Engineering workflow

Use the smallest path that fits the risk. A typo fix needs none of this; a new
feature runs the whole loop. Every phase runs under
`docs/engineering/agent-policy.md`: Ponytail shapes the change, Caveman shapes
the report, RTK compacts command output when it is installed.

## Phase 0 — Initialize

`/setup-matt-pocock-skills` once per repository (`scripts/init-repo.sh` does the
GitHub half). `/ask-matt` when unsure which skill applies.

## Phase 1 — Discovery

`/grill-me` or `/grill-with-docs` to expose what is unknown. `/research` for
external facts. `/wayfinder` when the route is unclear. Exit when the problem,
outcome, constraints and open questions are written down.

## Phase 2 — Prototype

`/prototype`: disposable code that answers exactly one question. It lives on a
throwaway branch and is never merged as production.

## Phase 3 — Specification

`/to-spec`: problem, objectives, stories, requirements, constraints, acceptance
criteria, exclusions, risks. Published to the issue tracker.

## Phase 4 — Tickets

`/to-tickets`: vertical slices with acceptance criteria and blocking edges,
published as issues. Each ticket must be independently verifiable.

## Phase 5 — Implementation

`/implement` for one ticket, `/implement-spec` for a coordinated spec,
`/tdd` where tests fit, `/codebase-design` before a structural change. One
slice at a time; land working software.

## Phase 6 — Review

`/code-review` against the ticket and these standards, then `/pr` for a
reviewable pull request with evidence.

## Phase 7 — Retrospective

`/retro`: turn recurring mistakes into checks, docs or tickets.

## Supporting skills

`/diagnosing-bugs` for a failure, `/improve-codebase-architecture` for
structure, `/triage` for incoming issues, `/handoff` between sessions,
`/wizard` for a guided setup, `/writing-for-agents` when editing instructions.

## Exit criteria for any change

- The change matches its ticket or stated request.
- `./bin/tpl check` passes.
- Documentation that the change invalidated is updated.
- `docs/engineering/validation.md` still describes the truth.
