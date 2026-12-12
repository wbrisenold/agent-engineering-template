# AGENTS.md

Canonical instructions for every AI coding agent in this repository. Read this
file first. It is model-independent and harness-independent. `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`,
`.cursor/rules/`, `.windsurf/rules/`, `.clinerules/` and `CONVENTIONS.md` point
here; they do not restate it. C50 keeps them short pointers.

## What this repository is

A reusable, local-first template for building software with AI coding agents.
It carries engineering standards, agent instructions, skills, scripts and
quality gates. It is not an application. Each project created from it owns its
own source, dependencies, tests, history and issue tracker.

## Initialize a new repository

When the user says to initialize this repository, do these in order:

1. Read `docs/agents/` and `docs/engineering/agent-policy.md`.
2. Write `config/project.env` for the project's toolchain. Keep it out of Git.
3. Run `scripts/init-repo.sh`. It creates the five triage labels and turns on
   issues. For a blank project, run `scripts/init-repo.sh --blank`; it also
   empties the README and removes the template credits.
4. Read `.agents/skills/setup-matt-pocock-skills/SKILL.md` and follow it once.
   It completes the GitHub tracker, the five labels and the domain docs. Keep
   this repo's shape: update the existing `## Agent skills` block in
   `AGENTS.md`, leave `CLAUDE.md` a pointer of 20 lines or fewer, keep the
   existing `docs/agents/*.md` content, and create only the labels that are
   missing.
5. Run `./bin/tpl check`. Commit only when the user asks. A project that
   wants only the core runs `./bin/tpl core --yes` first. A project that wants
   no template credits and an empty README uses `--blank` at step 3, or runs
   `./bin/tpl blank --yes` after init.

## Pilot

The Pilot owns the start. Say "hello" or "start", or run
`scripts/pilot.sh start`. It runs the local setup, writes the phase and next
action to `docs/automation/state.md`, and resumes that record in a later
session. `scripts/pilot.sh status` shows the phase and next action; `resume`
also reports stale files. Read `docs/agents/pilot.md` for the commands.

### Grill

When the Pilot reaches grill, the first round asks about the product, not the
template. Ask:

1. What kind of project is this?
2. What do you want to make?

Then ask for the target user and the first useful outcome. Do not ask whether
to keep using the template, whether setup is enough, or whether to continue
the workflow. The template and setup are already decided. If the user says the
run is setup only, record that and mark the Pilot done; do not ask it as the
opening question.

Before the grill can end, the summary must cover all eight spec sections:
Problem, Objectives, Stories, Requirements, Constraints, Acceptance criteria,
Exclusions and Risks. It must also include a Research brief with at least one
source URL. Do not guess an unknown fact or continue to the spec on a guess.

Before the summary, run `./scripts/pilot.sh research --query "<the product
question>"`. It records a source-cited brief from the pinned tool under
`tools/last30days/`. If it fails, keep the research unblock ticket or ask the
user; do not guess. `grill-done` refuses without the recorded brief.

The summary is recorded in `docs/automation/grill-summary.md` and the Pilot
record. Run:
`./scripts/pilot.sh grill-done --text "$(cat docs/automation/grill-summary.md)"`.
It refuses a missing section or an uncited brief, then runs the read-only
finder. Review the matches, then rerun with `--yes` to install them or `--skip`
to choose no agents. Do not run `phase spec` directly; it refuses until the
finder result is recorded. If no checkout exists, give the documented clone
command; do not invent a match.

## Concerns

When the user raises a concern (a bug, problem, idea or change), run
`./bin/tpl concern "<the concern>"` before planning or coding. It records the
concern and prints one flow: Grill With Docs, To Spec, To Tickets, Implement
one ticket, Retro. Do not skip a step unless the user says so.

## Non-negotiables

- Local-first, native builds. No containers, no Dockerfiles, no devcontainers.
- One canonical checkout per repository. Reuse it; do not clone duplicates.
- Keep warm build caches. Only `./bin/tpl clean` removes artifacts.
- Never commit secrets, dependency directories, compiler caches or build output.
- Every change is verified by `./bin/tpl check` before it is called done.
- GitHub is the source of truth for work items: `docs/agents/issue-tracker.md`.
- Do not push to a remote you were not asked to push to. New projects install
  the local guard in init/bootstrap; existing checkouts run `./bin/tpl hooks`;
  a push needs `TPL_ALLOW_PUSH=1` after review.
- Security policy and private reporting: `SECURITY.md`; trust rules:
  `docs/agents/security.md`.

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
`.agents/custom-skills/context-management/SKILL.md`. At session start run `scripts/session-start.sh` (or the hook in
`docs/agents/hooks.md`). At a compaction, handoff, model switch or risky
boundary, write the on-disk checkpoint:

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

## Agent capabilities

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
| `./bin/tpl context` | Report, configure or remove the Freebuff Context Mode entries |
| `./bin/tpl skill-hooks` | Merge the skill activation hooks into Claude, Codex or Freebuff |
| `./bin/tpl session-hook` | Install or remove the opt-in session-start hook |
| `./bin/tpl hooks` | Install the local pre-push guard |
| `./bin/tpl ralph` | Run the bounded ticket queue; `--all` drains every ready ticket; `--inline` prepares one ticket for the current agent and `--finish` commits it |
| `./bin/tpl eval` | Run a portable eval scenario with any agent command |
| `./bin/tpl core` | Remove the extra layers from a derived project |
| `./bin/tpl blank` | Remove template credits and empty the README |
| `./bin/tpl agency` | Find or install selected agency-agents as Freebuff skills |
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
`codebase-discovery`, `orchestration`, `canonical-checkout` and
`launch-latest-app`. A harness reads a skill by opening its `SKILL.md` and following
it; no slash commands are installed. Do not run the installer with a
per-harness flag that copies the skills into a second directory. See
`docs/automation/agent-compatibility.md`. The optional `./bin/tpl agency`
command finds and installs selected agency-agents as Freebuff skills. The
finder ranks the roster from the Grill summary; install still needs `--yes`.
Freebuff reads `.agents/skills`; its docs list skills, not `.claude/agents`,
and the command does not create that directory. The optional skill hooks are
under `.claude/hooks/`; `./bin/tpl skill-hooks` merges them into Claude Code,
Codex or Freebuff. Context Mode hooks are preserved. Read
`docs/agents/hooks.md` before enabling them.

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
  context policies. `./bin/tpl ralph --all` drains the ready queue; every run uses a review branch.
It skips `Spec:` umbrellas, honors blocking edges and takes `--exclude 2,3`.
Never push or merge from that loop.
- Session state: `scripts/checkpoint.sh`; the state file is local and ignored.

## Maintenance

- Update skills deliberately: `scripts/skills.sh update`, then commit the lock.
- Never edit installed `SKILL.md` files; put local policy in this file or in
  `.agents/custom-skills/`.
- Template status and outstanding requirements:
  `docs/engineering/validation.md`.
- Upstream agent concepts and their decisions:
  `docs/agents/upstream-capabilities.md`.
