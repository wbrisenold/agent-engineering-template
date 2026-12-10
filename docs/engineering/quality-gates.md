# Quality gates

One command: `./bin/tpl check`. It runs, in order, what the project configures
and then the template's own checks.

## Project gates

`TEST_CMD`, `LINT_CMD`, `FORMAT_CMD`, `TYPECHECK_CMD` from `config/project.env`.
A failing command fails the gate; nothing is skipped when a command is set.

## Template gates

`scripts/validate.sh` runs 38 checks. Beyond the original 25 (files, sections,
links, containers, secrets, syntax, skills, workflow, artefacts, Ralph safety,
native smoke build, cleanup, policy, licences and RTK install/hook), C26-C38
check the agent-intelligence upgrade:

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
