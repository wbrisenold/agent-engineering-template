# Agent Engineering Template

A reusable, local-first template for building software with AI coding agents.
It gives every new project the same agent instructions, engineering skills,
build commands, quality gate, issue workflow and maintenance scripts. It is
model-independent: any harness that can read Markdown can use it.

- **Repository:** <https://github.com/wbrisenold/agent-engineering-template>
- **Licence:** MIT
- **Skills:** 28, pinned in `skills-lock.json` and installed at `.agents/skills/`: `mattpocock/skills`, plus Ponytail and Caveman

## Why

Agents repeat the same setup work in every repository, and each repository
drifts. This template makes the setup explicit, versioned and verifiable:
one instruction file, one command interface, one quality gate, one issue
workflow.

## Create a project from it

1. GitHub → **Use this template** → **Create a new repository**.
2. Clone the new repository into its canonical path.
3. Start an agent and say: **initialize this repository**.
4. The agent runs `scripts/init-repo.sh`, sets the project identity, issue
   labels and CI, then runs `./bin/tpl check`.

Initialization is idempotent; running it twice changes nothing that exists.

## Operate it

```bash
./bin/tpl bootstrap # prerequisites, and RTK when missing
./bin/tpl doctor    # environment and resources
./bin/tpl check     # the quality gate
./bin/tpl help      # every command, one line each
```

On a fresh repository no toolchain is configured yet: `build` says so and the
gate passes. Choose a language in `config/project.env` (see
`config/project.env.example`) and the same commands drive it.

## How agents use it

- `AGENTS.md` is canonical. `CLAUDE.md` and `GEMINI.md` point at it.
- Skills are Markdown at `.agents/skills/<name>/SKILL.md`, installed once.
  An agent reads the file and follows it. No slash commands are installed,
  and no per-harness copies exist to drift.
- The workflow is documented phase by phase in
  `docs/engineering/workflow.md`; use only what the risk of the change needs.
- Every session applies the default engineering policy in
  `docs/engineering/agent-policy.md`: [Ponytail](https://github.com/DietrichGebert/ponytail)
  for the smallest complete change, [Caveman](https://github.com/JuliusBrussee/caveman)
  for terse exact reports, and [RTK](https://github.com/rtk-ai/rtk) for compact
  command output; `scripts/rtk.sh ensure` installs RTK, `scripts/rtk.sh hook`
  adds its harness hook, and Ralph iterations load the same policy and run the
  same check.

## What is inside

```
AGENTS.md              canonical agent instructions
GLOSSARY.md            domain language
docs/agents/           issue tracker, triage labels, domain docs
docs/engineering/      workflow, standards, build, gates, cleanup, validation
docs/automation/       Ralph loop and agent compatibility
docs/adr/              architecture decisions
scripts/               audit, validate, init, skills, cleanup, ralph, launch
bin/tpl                the command interface
config/                project toolchain configuration
.agents/skills/        installed engineering skills
.github/               CI, issue templates, Dependabot
```

## Engineering workflow

Discovery → prototype → specification → tickets → implementation → review →
retrospective. Each phase names the skill that does it and the artefact it
leaves behind. Small changes skip phases; the workflow says which.

## Local warm builds

Builds are native and incremental. Dependencies and compiler caches persist.
`docs/engineering/build-strategy.md` lists what invalidates each cache and
when a clean build is genuinely required. Containers are not used.

## Home repo and child repositories

The template can be the control repository for several projects: it records
each repository's purpose, remote and canonical path in
`docs/engineering/repositories.md`. Projects stay independent repositories;
nothing becomes one large monorepo. See ADR-0002.

## Ralph

`scripts/ralph.sh` runs a bounded autonomous loop: one ticket per iteration,
fresh context, checks, one commit. It refuses to push or merge. See
`docs/automation/ralph.md`.

## Issues and CI

Issues are GitHub Issues with five triage labels. `.github/workflows/validate.yml`
runs the same checks as `./bin/tpl check` on every push and pull request, on
native GitHub runners, without containers.

## Cleanup

`./bin/tpl clean` removes build output only. `scripts/cleanup.sh --report`
shows what else is reclaimable; deletion needs `--apply` and a named target.
Warm caches are protected by default. See `docs/engineering/cleanup.md`.

## Update the template and skills

- Skills: `scripts/skills.sh update`, review the lock diff, commit.
- Template docs and scripts: change them here, run `./bin/tpl check`, update
  `docs/engineering/validation.md`, push.
- Projects update by merging `main` from this template or re-running the
  documented steps in `docs/getting-started.md`.
