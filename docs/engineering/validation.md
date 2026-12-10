# Validation

Status of every template requirement, with the check that proves it. Checks are
numbered in `scripts/validate.sh`; `./bin/tpl check` runs them all. A row is
**Verified** only when its check ran and passed on the current commit.

Last full run: 2026-12-10 on Linux (Omarchy, x86_64). `./bin/tpl check` passed
16 of 16. The same script passed in GitHub Actions run
<https://github.com/wbrisenold/agent-engineering-template/actions/runs/48613750093>.

## Requirement status

| Requirement | Status | Evidence |
| --- | --- | --- |
| Canonical checkout, no duplicates | Verified | `docs/engineering/repositories.md`; one checkout on disk |
| Canonical `AGENTS.md`, harness pointers | Verified | C02, C14 |
| Repository-specific skill config | Verified | C03 (`docs/agents/`) |
| Official Matt Pocock skills installed | Verified | C10; 26 skills at `mattpocock/skills@de544d8d` in `skills-lock.json` |
| Custom skills, no duplicates of official | Verified | C11 |
| GitHub Issues and triage labels | Verified | `scripts/init-repo.sh` ran twice; labels listed by `gh label list` |
| Workflow documented | Verified | `docs/engineering/workflow.md` |
| Home repo registry | Verified | `docs/engineering/repositories.md`, ADR-0002 |
| Environment audit | Verified | `scripts/doctor.sh`, `docs/engineering/environment-audit.md` |
| Warm build commands | Verified | C07, C15, `docs/engineering/build-strategy.md` |
| Language tool selection | Verified | `config/project.env.example`, `docs/engineering/build-strategy.md` |
| Ralph loop, no containers | Verified | C16, `docs/automation/ralph.md` |
| Cleanup, warm caches protected | Verified | `docs/engineering/cleanup.md`, `scripts/cleanup.sh` |
| Launch latest build | Verified | C07, `docs/engineering/build-strategy.md` §Launch |
| Idempotent new-project init | Verified | `scripts/init-repo.sh` |
| GitHub Actions valid | Verified | C12; validate run 48613750093 success |
| No container workflow | Verified | C05 |
| No secrets in tree | Verified | C06 |
| No actionable warnings | Verified | `./bin/tpl check` output |
| Template flag enabled | Verified | `gh repo view --json isTemplate` returns true |
| Public repository | Verified | `gh repo view --json visibility` |

## Known limitations

- Skills are installed with the official installer through `bun x` because
  this machine has no `npm`/`npx`. The command is recorded in
  `scripts/skills.sh`; on machines with `npx` the same package runs unchanged.
- Fourteen upstream skills unrelated to software engineering (course authoring,
  TypeScript-specific setup, writing drafts, misc) were not installed. The lock
  records exactly what is installed; `scripts/skills.sh install` restores it.
- The template has no language toolchain of its own. `build`, `test`, `lint`,
  `format` and `typecheck` delegate to `config/project.env`; until a project
  fills it they report "not configured" and the gate still passes.
- CI proves the template's own checks on Linux. It does not prove a future
  project's application builds.

## Run log

| Date | Where | Result |
| --- | --- | --- |
| 2026-12-10 | local, Linux x86_64 | 16 passed, 0 failed |
| 2026-12-10 | GitHub Actions 48613750093 | success |

`./bin/tpl check` prints `N checks passed, 0 failed` and exits non-zero on any
failure. The GitHub workflow runs the same script on every push and pull
request.
