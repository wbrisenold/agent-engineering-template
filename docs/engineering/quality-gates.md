# Quality gates

One command: `./bin/tpl check`. It runs, in order, what the project configures
and then the template's own checks.

## Project gates

`TEST_CMD`, `LINT_CMD`, `FORMAT_CMD`, `TYPECHECK_CMD` from `config/project.env`.
A failing command fails the gate; nothing is skipped when a command is set.

## Template gates

`scripts/validate.sh` runs 25 checks: required files, instruction sections,
skill config, link integrity, no containers, no secrets, executable bits, shell
syntax, Python syntax, installed and pinned skills, custom skill shape, workflow
presence, ignored artefacts, no duplicate instruction copies, command interface
health, Ralph safety, a real native build through `bin/tpl`, cleanup safety, the
default engineering policy in `AGENTS.md` and in a captured Ralph prompt, a
non-zero exit after failed iterations, the third-party licence texts, and RTK
auto-install with refusal to replace a foreign `rtk`, and `bin/tpl bootstrap`
installing RTK without failing when it cannot, and the RTK harness hook for a
named or detected harness.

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
