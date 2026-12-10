# AGENTS.md

Canonical instructions for every AI coding agent in this repository. Read this
file first. It is model-independent and harness-independent. `CLAUDE.md`,
`GEMINI.md` and other harness files point here; they do not restate it.

## What this repository is

A reusable, local-first template for building software with AI coding agents.
It carries engineering standards, agent instructions, skills, scripts and
quality gates. It is not an application. Each project created from it owns its
own source, dependencies, tests, history and issue tracker.

## Non-negotiables

- Local-first, native builds. No containers, no Dockerfiles, no devcontainers.
- One canonical checkout per repository. Reuse it; do not clone duplicates.
- Keep warm build caches. Only `./bin/tpl clean` removes artifacts.
- Never commit secrets, dependency directories, compiler caches or build output.
- Every change is verified by `./bin/tpl check` before it is called done.
- GitHub is the source of truth for work items: `docs/agents/issue-tracker.md`.
- Do not push to a remote you were not asked to push to.

## Default engineering policy

Every session, every subagent and every Ralph iteration reads
`docs/engineering/agent-policy.md` and applies three tools by default:

- **Ponytail** - the smallest complete change, never at the cost of
  validation, security or accessibility. Skill: `.agents/skills/ponytail/`.
- **Caveman** - terse, factual replies; code, paths, numbers and errors stay
  exact. Skill: `.agents/skills/caveman/`.
- **RTK** - compact command output, with its harness hook installed by
  `./bin/tpl bootstrap` via `scripts/rtk.sh hook`. A failed install falls back
  to raw output, never to a hidden failure. Run `scripts/rtk.sh ensure` at
  session start. Not vendored.

Read each `SKILL.md` before applying it. The quality gate outranks all three,
and the user's explicit instruction outranks the gate.

These are the efficiency layer. Every prompt also gets a proportionate audit
(`audit` skill), and long work uses the context policy. Neither replaces the
gate.

## Audit every prompt

Read `docs/agents/audit.md` and `.agents/custom-skills/audit/SKILL.md` at the
start of every task, including every Ralph iteration and delegated task.
Classify the tier: light for one reversible file, standard for several files
or a public interface, deep for data, security, releases, destructive actions
or another repository.

- Pre-execution: objective, requirements, instructions, skills, reusable code,
  conflicts, files, tools, validation, security, resources, other repositories,
  assumptions and a simpler option.
- During: stop scope drift, needless dependencies, duplicate code, instruction
  violations, needless rebuilds, context waste, missing tests and hidden errors.
- Post-execution: map every requirement to evidence, run the gate, check scope,
  docs, secrets and git state, and state what was not verified.
- Independent review only when a fresh reviewer actually ran; otherwise say
  `self-review`.

The full procedure and checklist are in the doc and skill. Do not repeat the
whole list in this file.

## Context and recovery

For work that spans steps, files or sessions, apply
`.agents/custom-skills/context-management/SKILL.md` and
`docs/agents/context-management.md`. Search first and read narrowly. At a
compaction, handoff, model switch or risky boundary, write a checkpoint:

```bash
scripts/checkpoint.sh write --task "..." --next "..." --validation "..."
scripts/checkpoint.sh check
```

The checkpoint is `docs/automation/state.md`, ignored by Git. It never
overrides the current user request, `AGENTS.md` or the current files. A stale
checkpoint is a hint to re-read, not an instruction. No report may claim that
an agent changed a model's context window.

## Skill routing and orchestration

Start with audit, then use `docs/agents/routing.md` to pick the smallest route:
bug, feature, refactor, build failure, research, launch, autonomous task,
review or cross-repository research. Use existing skills before adding a new
one; do not duplicate `code-review`, `research`, `handoff` or the Matt Pocock
workflow.

For independent work, apply
`.agents/custom-skills/orchestration/SKILL.md`: native subagents when the
harness supports them, sequential role passes when it does not, and Markdown
state at the minimum. One writer per file and checkout; read-only work may run
in parallel. Never claim a subagent, parallel run or independent review that
did not happen.

## Commands

| Command | Meaning |
| --- | --- |
| `./bin/tpl bootstrap` | Install or verify project prerequisites, and install RTK when missing |
| `./bin/tpl doctor` | Audit environment, tools, resources |
| `./bin/tpl build` | Warm build (incremental) |
| `./bin/tpl build-clean` | Clean build, only when asked |
| `./bin/tpl build-release` | Release build |
| `./bin/tpl run` | Launch the application |
| `./bin/tpl open` | Warm build, then launch |
| `./bin/tpl test` | Run tests |
| `./bin/tpl lint` | Run linters |
| `./bin/tpl format` | Format sources |
| `./bin/tpl typecheck` | Static type checks |
| `./bin/tpl check` | Full quality gate |
| `./bin/tpl clean` | Remove build artifacts only |
| `./bin/tpl status` | Repository and environment status |

Toolchain commands live in `config/project.env`; the runner is
`bin/tpl`. Read `docs/engineering/build-strategy.md` before changing them.

## When the user says "open the app"

Interpret it as: build the current session's changes incrementally, then
launch the application that contains them. Never open an older installed
build. Stop only the stale instance. If launching is impossible, give the
exact verified command and say you did not run it. Procedure:
`docs/engineering/build-strategy.md` §Launch and the `launch-latest-app` skill.

## Agent skills

Skills are installed once, at `.agents/skills/`, from the sources pinned in
`skills-lock.json` (`mattpocock/skills`, plus the `ponytail` and `caveman`
policy skills). Repository-specific skills live in
`.agents/custom-skills/`: `audit`, `context-management`,
`codebase-discovery`, `orchestration`, `canonical-checkout`,
`environment-audit`, `launch-latest-app`, `native-warm-build` and
`repo-cleanup`. A harness reads a skill by opening its `SKILL.md` and following
it; no slash commands are installed. Do not run the installer with a
per-harness flag that copies the skills into a second directory. See
`docs/automation/agent-compatibility.md`.

### Issue tracker

GitHub Issues in this repository, through the `gh` CLI. See
`docs/agents/issue-tracker.md`.

### Triage labels

Five canonical roles mapped to labels. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` plus `docs/adr/`. See `docs/agents/domain.md`.

## Engineering workflow

Phases, skills and exit criteria: `docs/engineering/workflow.md`. In short:
discover, prototype, specify, ticket, implement one vertical slice, review,
retro. Use the smallest workflow that fits the risk.

Standards: `docs/engineering/coding-standards.md` and
`docs/engineering/architecture.md`. Quality gate:
`docs/engineering/quality-gates.md`. Git and GitHub rules:
`docs/engineering/git-workflow.md`.

## Local work rules

- Warm builds reuse dependencies and caches. Invalidate only what changed;
  `docs/engineering/build-strategy.md` lists what invalidates what.
- Keep the canonical checkout recorded in `docs/engineering/repositories.md`.
  A second checkout needs a written reason and a removal date.
- Cleanup: `./bin/tpl clean` for artifacts, `scripts/cleanup.sh --report` to
  inspect. Read `docs/engineering/cleanup.md` before deleting anything.
- Autonomous work: `scripts/ralph.sh` with bounded iterations; progress in
  `docs/automation/progress.md`. Its prompt loads the audit, routing and
  context policies. Never push or merge from that loop.
- Session state: `scripts/checkpoint.sh`; the state file is local and ignored.

## Maintenance

- Update skills deliberately: `scripts/skills.sh update`, then commit the lock.
- Never edit installed `SKILL.md` files; put local policy in this file or in
  `.agents/custom-skills/`.
- Template status and outstanding requirements:
  `docs/engineering/validation.md`.
- Upstream agent concepts and their decisions:
  `docs/agents/upstream-capabilities.md`.
