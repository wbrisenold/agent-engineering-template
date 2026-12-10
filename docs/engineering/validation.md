# Validation

Status of every template requirement, with the check that proves it. Checks are
numbered in `scripts/validate.sh`; `./bin/tpl check` runs them all. A row is
**Verified** when its check passed on a commit that contains the code it
describes, or when the command in its evidence returns the stated result.

Last local run: 2026-12-10, Linux (Omarchy, x86_64): `./bin/tpl check` passed
25 of 25. Linters: `shellcheck -S style` 0.10.0 and `actionlint` 1.7.7, no
findings. GitHub Actions runs the same checks plus both linters on every push
and pull request.

## Requirement status

| Requirement | Status | Evidence |
| --- | --- | --- |
| Canonical checkout, no duplicates | Verified | `docs/engineering/repositories.md`; one directory on disk |
| Canonical `AGENTS.md`, harness pointers | Verified | C02, C14 |
| Repository-specific skill config | Verified | C03 (`docs/agents/`) |
| Installed skills, pinned | Verified | C10; 28 skills: 26 from `mattpocock/skills@de544d8d`, `ponytail` from `DietrichGebert/ponytail@2f9ecb8a`, `caveman` from `JuliusBrussee/caveman@c5fea1e0` |
| Custom skills, no duplicates of official | Verified | C11 |
| GitHub Issues and triage labels | Verified | `scripts/init-repo.sh` ran twice, second run exit 0 and no tree change; labels listed by `gh label list` |
| Workflow documented | Verified | `docs/engineering/workflow.md` |
| Home repo registry | Verified | `docs/engineering/repositories.md`, ADR-0002 |
| Environment audit | Verified | `scripts/doctor.sh`, `docs/engineering/environment-audit.md` |
| Warm build command interface | Verified | C17 (`tests/smoke-build.sh`: build, run, test, clean, release on a real C program) |
| Language tool selection | Verified | `config/project.env.example`, `docs/engineering/build-strategy.md` |
| Ralph loop, no containers | Verified | C16; `--iterations 0` exits 0, `--iterations abc` exits 2, ticket selection uses `gh` |
| Cleanup protects warm caches and secrets | Verified | C18 (`.env` refused, ignored `build/` removed) |
| Launch latest build | Verified | C17: `open` builds then runs the just-built binary |
| Idempotent new-project init | Verified | `scripts/init-repo.sh` ran twice on the live repository, no diff |
| GitHub Actions valid | Verified | C12; validate run 48624510720 success |
| No container workflow | Verified | C05 |
| No secrets in tree | Verified | C06 |
| Default policy in every session and Ralph run | Verified | C19: policy doc names the three tools, `AGENTS.md` names it, a sandbox run captures the Ralph prompt with all three, both skills installed and pinned |
| Ralph fails loudly | Verified | C21: three failed iterations exit 1 |
| Bootstrap installs RTK | Verified | C24: fake install through `./bin/tpl bootstrap`, retry after the project step, foreign `rtk` left untouched, project failure still exits non-zero |
| RTK hook installed | Verified | C25: named Codex hook, detection from fake `HOME` (Claude and Codex), and bootstrap installing the Gemini hook |
| RTK installed when missing | Verified | C23: fixture install writes a usable `rtk`, warns when its directory is off PATH, refuses a foreign `rtk`, and a missing install exits non-zero; real v1.3.0 install on Linux with checksum verification |
| Third-party licence texts | Verified | C22: `THIRD_PARTY_NOTICES.md` and both licence files present |
| No actionable lint findings | Verified | `shellcheck -S style -x bin/tpl scripts/*.sh`, `actionlint`; both clean locally and as CI steps |
| Template flag enabled | Verified | `gh repo view --json isTemplate` returns true |
| Public repository | Verified | `gh repo view --json visibility` returns PUBLIC |

## Known limitations

- Skills are installed with the official installer through `bun x` because
  this machine has no `npm`/`npx`. The command is recorded in
  `scripts/skills.sh`; on machines with `npx` the same package runs unchanged.
- Fourteen upstream skills unrelated to software engineering (course authoring,
  TypeScript-specific setup, writing drafts, misc) were not installed. The lock
  records exactly what is installed; `scripts/skills.sh install` restores it.
- Skills live once, in `.agents/skills/`. No harness-native skill directory is
  created, so no `/skill` commands exist out of the box; a harness reads
  `SKILL.md`. `docs/automation/agent-compatibility.md` says how to symlink it.
- The template has no language toolchain of its own. `build`, `test`, `lint`,
  `format` and `typecheck` delegate to `config/project.env`; until a project
  fills it they report "not configured" and the gate still passes. C17 proves
  the interface with a C program, not with every language.
- C17 needs a C compiler; without one it prints `skip` and passes, so a machine
  with no compiler is not evidence of a build.
- CI proves the template's own checks on Linux. It does not prove a future
  project's application builds.
- RTK auto-install is proven with a fixture installer (C23) and was exercised
  for real on the verification host: v1.3.0, checksum verified, `rtk gain` and
  `rtk git status` ran. CI never downloads RTK; the gate stays offline. A
  failed install falls back to raw output, so the policy never blocks work.
- RepoClean reports every file as untracked when a checkout sets
  `extensions.worktreeConfig`; this repository does not.

## Run log

| Date | Where | Result |
| --- | --- | --- |
| 2026-12-10 | local, Linux x86_64 | 25 passed, 0 failed; shellcheck and actionlint clean |
| 2026-12-10 | GitHub Actions 48624510720 | success, with shellcheck and actionlint |

`./bin/tpl check` prints `N checks passed, 0 failed` and exits non-zero on any
failure. The GitHub workflow runs the same script on every push and pull
request, then `shellcheck` and `actionlint`.
