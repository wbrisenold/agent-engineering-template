# Skill routing and orchestration

Route a request to the smallest set of capabilities that can finish it. The
tables are examples, not a rigid sequence. `AGENTS.md` and the user request
outrank any route.

## Start with audit

Every request starts with the `audit` skill. Use a light audit for a reversible
single-file change; use the full checklists when the change spans files, public
interfaces, tests, data, security, a release or another repository. Then pick a
route.

## Routes

| Request | First | Then | Done when |
| --- | --- | --- | --- |
| Bug report | audit, `diagnosing-bugs` | `codebase-discovery`, implement, focused regression test, `code-review` | Root cause named; failing test now passes; gate green |
| Feature request | audit, `to-spec` or `grill-me` | `to-tickets`, `implement` one slice, `code-review` | Acceptance criteria demonstrated; docs and gate updated |
| Concern (bug, idea or change) | audit, `./bin/tpl concern` | the printed one flow: Grill With Docs, To Spec, To Tickets, Implement, Retro | The concern is recorded; every step has evidence; gate green |
| Refactor | audit, `codebase-design` or `improve-codebase-architecture` | discovery of callers and tests, incremental edits, regression tests | Behaviour preserved; gate green; no orphan callers |
| Build failure | audit, `diagnosing-bugs` | terminal evidence, root-cause fix, rerun the failed check | Original command passes; failure not hidden by compression |
| Research request | audit, `/research` | primary-source reading, citation, write the finding to a doc | Claims cited; uncertainty stated |
| Open the app | light audit, `launch-latest-app` | `docs/engineering/build-strategy.md`, launch, smoke check | The latest build is running; user verifies behaviour |
| Long autonomous task | audit, `./bin/tpl ralph --all` | checkpoint policy, implementation, review, gate | Each iteration has a commit and evidence; no push |
| Code review | audit, `/code-review` | independent or self-review against the request | Findings have paths, severity and required fixes |
| Cross-repository research | audit, `canonical-checkout`, `/research` | remote-first inspection, licence check | Answer cites sources; no unasked clone or edit |

Small changes need only audit plus the direct edit and gate. Do not invoke a
specification workflow for a typo.

## Orchestration

The `orchestration` skill defines the task graph and the handoff contract.
Three levels are supported:

| Level | Requirement | Conduct | Truthful claim |
| --- | --- | --- | --- |
| Native | Subagents or parallel tool calls | Parallel read-only work; one writer per file; native reviewer | "Independent subagent reviewed" only if it ran |
| Portable | Sequential turns and shell | Roles run as separate passes; no parallel writers | "Self-review" for the same agent |
| Minimum | Only Markdown and one model | Plan, execute and review in order; checkpoint on disk | "Sequential self-review; no tools for X" |

Rules that hold at every level:

- Split only independent work. Read-only discovery can run in parallel; writes
  to one checkout stay serial.
- One owner per file and one integrator per task.
- Give every worker the objective, files it owns, files it must not touch,
  validation and safety rules.
- A worker cannot certify its own work as independent review.
- Retry a failed task at most twice with new evidence, then report the blocker.
- Never claim a subagent, parallel run or context modification that did not
  happen.

## Completion

The route is done when the request is satisfied, the focused check and
`./bin/tpl check` pass, the changed files are in scope, the docs are accurate
and the report separates verified from unverified work. The full quality
contract is `docs/engineering/quality-gates.md`.
