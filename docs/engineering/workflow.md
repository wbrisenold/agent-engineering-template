# Engineering workflow

Use the smallest path that fits the risk. A typo fix needs none of this; a new
feature runs the whole loop. Every phase runs under
`docs/engineering/agent-policy.md` and the proportionate audit in
`docs/agents/audit.md`. The route table is `docs/agents/routing.md`.

## Phase 0 — Initialize

Initialization runs the `setup-matt-pocock-skills` skill once per repository.
`scripts/init-repo.sh` does the GitHub half: it creates the five triage labels
and enables issues. The skill then completes the tracker, the label vocabulary
and the domain docs. `/ask-matt` when unsure which skill applies.

## Phase 0.5 — Audit

Classify the request (light, standard or deep). List the objective, explicit
and implicit requirements, the skills that apply, reusable code and the
validation. Do not start a full scan for a small change. Record the tier in the
task or checkpoint.

## Phase 1 — Discovery

`/grill-me` or `/grill-with-docs` to expose what is unknown. For a Pilot in
grill, the first round asks what kind of project this is and what the user
wants to make. Keep the template choice and setup out of the questions; the
Pilot already reports them as done. End Grill with
`./scripts/pilot.sh grill-done --text '<summary>'`. It runs the finder and
records the result; review the matches, then rerun with `--yes` or `--skip`.
`phase spec` refuses without that record. `/research` for external facts.
`/wayfinder` when the route is unclear. Exit when the problem, outcome,
constraints and open questions are written down.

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

`/code-review` against the ticket and these standards. Use an independent
reviewer when the harness supports one; otherwise run a separate read-only pass
and label it `self-review`. Then `/pr` for a reviewable pull request with
evidence. The post-execution audit checks that every requirement is covered.

## Phase 7 — Retrospective

`/retro`: turn recurring mistakes into checks, docs or tickets.

## Supporting skills

`/diagnosing-bugs` for a failure, `/improve-codebase-architecture` for
structure, `/triage` for incoming issues, `/handoff` between sessions,
`/wizard` for a guided setup, `/writing-for-agents` when editing instructions.

## Exit criteria for any change

- The change matches its ticket or stated request, checked against the audit
  requirements.
- `./bin/tpl check` passes on the final tree.
- Documentation that the change invalidated is updated.
- `docs/engineering/validation.md` still describes the truth.
