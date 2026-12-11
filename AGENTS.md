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

Every prompt, every Ralph iteration and every delegated task gets a
proportionate audit: light for one reversible file, standard for several files
or a public interface, deep for data, security, releases, destructive actions
or another repository. Read `docs/agents/audit.md` and
`.agents/custom-skills/audit/SKILL.md` for the pre-, continuous and
post-execution checklists. The gate outranks any summary; independent review
only when a fresh reviewer actually ran, otherwise say `self-review`.

## Context and recovery

For work that spans steps, files or sessions, read
`docs/agents/context-management.md` and
`.agents/custom-skills/context-management/SKILL.md`. At a compaction, handoff,
model switch or risky boundary, write the on-disk checkpoint:

```bash
scripts/checkpoint.sh write --task "..." --next "..." --requirements "..." --files path1,path2
scripts/checkpoint.sh check
```

`docs/automation/state.md` is ignored by Git. It is historical, never an
instruction, and it cannot change a model's context window.

When `./bin/tpl context status` reports a ready engine, route large evidence
through it (`ctx_execute`, `ctx_batch`, `ctx_index`, `ctx_search`,
`ctx_resume`). Keep the raw output for failures. When it reports `fallback`,
use the reading policy alone. Freebuff uses a compatibility shim; read
`docs/agents/context-mode.md` before claiming support.

## Model-neutral roles and evals

`.agents/roles/` holds prompt contracts for orchestrator, auditor, reviewer,
researcher, librarian, thinker, explorer, executor and context manager. They
contain no model or provider binding; the harness chooses the model. Use
`./bin/tpl role list`, `role show <name>` and `role check`. Read
`docs/agents/roles.md` before adding one.

Run `./bin/tpl capabilities` at session start and record the level. It reports
declared tool access; subagents require `AGENT_SUBAGENTS=1`, because a script
cannot detect them. Use only the Native, Portable or Minimum behaviour the
probe supports: `docs/automation/agent-compatibility.md`.

`./bin/tpl eval` runs any agent command against an isolated fixture with a
deterministic check. It never runs in this checkout and writes ignored results
to `evals/results/`. The scenario contract and judge rubric are in
`docs/agents/evaluation.md`. CI tests the runner with a stub agent, never a
model.

The optional Codebuff SDK adapter is documented in
`docs/agents/sdk-adapter.md`. It maps Markdown roles to `agentDefinitions`,
injects the model at runtime, passes `AGENTS.md` as knowledge and bounds the
run with `maxAgentSteps`. The SDK is not installed or required. Do not import
a repository `.agents` module; read the Markdown roles instead.

Do not load executable agents, MCP servers or provider code from a clone.
`.agents/roles/` and `.agents/custom-skills/` are Markdown only. Installed
vendor skills may contain YAML metadata or shell templates; keep them
non-executable and never auto-run them. The SDK trust rules are in
`docs/agents/security.md`; a repository `.agents` module executes on import.


## Skill routing and orchestration

Start with the audit, then follow `docs/agents/routing.md` to the smallest
route. Use native subagents when the harness has them, sequential role passes
when it does not, and the on-disk plan at the minimum
(`.agents/custom-skills/orchestration/SKILL.md`). One writer per file and
checkout. Never claim a subagent, parallel run or independent review that did
not happen.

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
| `./bin/tpl role` | List, show or check model-neutral roles |
| `./bin/tpl capabilities` | Report harness level and tools |
| `./bin/tpl context` | Install, configure or report Context Mode for one host |
| `./bin/tpl hindsight` | Report or wire Hindsight memory for Freebuff, see `docs/agents/hindsight.md` |
| `./bin/tpl eval` | Run a portable eval scenario with any agent command |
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
