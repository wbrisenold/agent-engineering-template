# Quality gates

One command: `./bin/tpl check`. It runs, in order, what the project configures
and then the template's own checks.

## Project gates

`TEST_CMD`, `LINT_CMD`, `FORMAT_CMD`, `TYPECHECK_CMD` from `config/project.env`.
A failing command fails the gate; nothing is skipped when a command is set.

## Template gates

`scripts/validate.sh` is the source of truth. It prints the current count; do
not copy that number into docs. Beyond the original checks (files, sections,
links, containers, secrets, syntax, skills, workflow, artefacts, Ralph safety,
native smoke build, cleanup, policy, licences and RTK install/hook), the later
checks cover:

- C26: the four new skills and four docs exist.
- C27: `AGENTS.md` and a captured Ralph prompt load the audit, routing and
  context policies.
- C28: routing covers bug, feature, refactor, build, research, launch,
  autonomous and review work; compatibility names Native, Portable and Minimum.
- C29: the upstream inventory pins the Freebuff commit, licence and source, and
  the notice records the adaptation.
- C30: `tests/checkpoint.sh` proves write, read, stale warning and rejected
  input; the context doc names the fields that must survive.
- C31: README and validation describe the implemented capabilities, not a
  future plan.
- C32: nine model-neutral roles exist and pass `agent-role.sh check`.
- C33: the capability probe emits valid JSON and respects explicit levels.
- C34: `tests/agent-eval.sh` proves the eval runner with a stub agent.
- C35: `.agents/` has no executable agent or MCP payload, and the security
  rules are documented.
- C36: the upstream inventory covers agents, docs, evals, packages and tmux,
  including the 19-file tmux area and viewer, and records the adaptation.
- C37: the optional tmux helper passes its namespacing, bracketed-paste and
  capture contract test; tmux stays out of the required toolchain.
- C38: `scripts/check-sdk-contract.py` checks the SDK adapter's role-to-tool
  map against the actual role pack, rejects write tools for read-only roles,
  and checks the pinned SDK 0.10.7 and upstream support links. The SDK stays
  optional.
- C39-C47 cover the Context Mode route, template identity and the initialize
  flow.
- C48-C52 cover the Pilot, the all-ticket Ralph, harness pointers, doc truth
  and the trust boundary. C48 also proves the Pilot's grill next action asks
  what kind of project this is, what the user wants to make, runs the agency
  finder, refuses `grill → spec` without a recorded result, and installs a
  confirmed match end to end.
- C56 builds a temporary child, runs `./bin/tpl core --yes`, and proves the
  child gate passes after the extra layers are removed.
- C57 builds two temporary children: one runs init with `--blank`, one runs
  init and then `./bin/tpl blank --yes`. It proves the child gate passes with
  empty README files, a new project licence, the template MIT and Freebuff
  Apache notices, the skill notices, and no template author outside them.
- C58 runs the agency-agents adapter against a fixture checkout. It refuses an
  empty selection and a copy without consent, writes a real `SKILL.md` and a
  source lock to a temp skill directory, does not run the checkout's installer,
  and does not create `.claude/agents`. The finder ranks the fixture from a
  Grill summary, filters by division, falls back to starter roles, writes
  nothing, refuses empty text, and prints no consent pre-filled.
- C59 runs `tests/skill-hooks.sh`. It proves the four essential skill hooks
  merge into Claude, Codex and Freebuff configs, keep unrelated and Context
  Mode hooks, are idempotent, remove only their own entries, refuse invalid
  JSON without a write and fail open when Node is missing.
- C60 runs `tests/session-hook.sh`. It proves the opt-in session-start hook
  merges into a harness config, keeps foreign hooks, is idempotent, removes
  only its own entry, and returns control when the status command fails or is
  slow.
- C61 runs `tests/pilot-drift.sh`. It proves the Pilot phase line, the
  canonical start entry point and the README, getting-started and beginner
  links agree; a missing phase, an extra phase, a missing trigger, a missing
  entry point, a missing link and a missing manual path each fail the check.
- C62 runs `tests/research.sh`. It proves the pinned last30days copy, its MIT
  licence, wrapper and prerequisites live under `tools/last30days/`, that the
  pin names the upstream commit, that no `.agents` skill loads it and no
  installer runs, that the offline engine cites sources, and that a missing
  engine fails visibly.
- C63 runs `tests/harness.sh`. It proves the explicit flag and `AGENT_HARNESS`
  win over markers, each documented marker selects its harness, a directory
  guess alone asks and exits 3, a declined setup writes nothing, an accepted
  setup installs only the matching hook and prints the restart step, and the
  detector never restarts or kills a harness.
- C64 checks the public-template positioning: the README says public template
  and not public beta, names GitHub Discussions and Issues with no response
  promise, keeps the full scaffold as the default, lists all seven phases in
  one path with no fast route, and carries no 1.0 release tag. It also
  compares the README command order with the path the test runs.
- C65 runs `tests/path.sh`. It runs the README seven-phase command sequence
  in a fresh child repository, from `start` through `retro`, and fails when a
  phase command, approval or artefact is missing.

## Rules

- Warnings are failures unless a third-party cause is documented.
- No check is removed or weakened to pass.
- A gate that cannot run is reported as not run, never as passed.
- The same script runs in CI, so local and remote agree.

## Definition of done

- Acceptance criteria met and demonstrated.
- Gate passes on the final commit.
- Docs and `docs/engineering/validation.md` updated.
- Commit message says why.
- Remaining risks listed in the pull request.
