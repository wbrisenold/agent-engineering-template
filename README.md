# Agent Engineering Template

A reusable, local-first template for building software with AI coding agents.
It gives every new project the same agent instructions, engineering skills,
build commands, quality gate, issue workflow and maintenance scripts. It is
model-independent: any harness that can read Markdown can use it.

- **Repository:** <https://github.com/wbrisenold/agent-engineering-template>
- **Licence:** MIT
- **Skills:** 28 installed, pinned in `skills-lock.json` (`mattpocock/skills`, Ponytail, Caveman), plus 9 repository-specific skills in `.agents/custom-skills/`

## New to agentic coding?

Start with [docs/beginner-guide.md](docs/beginner-guide.md). It goes from an
empty machine to a first working project, one step at a time, in plain words.

The guide suggests [Freebuff](https://freebuff.com/?ref=ref-a8c01bfe-073b-4ff0-85cd-0fa1f6cb240c&via=rewards_link)
as the free agent. That is a referral link and it supports this template;
Freebuff stays free for you. Any agent that can read Markdown also works.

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
- Every prompt gets a proportionate audit; long work checkpoints context; task
  routing picks the smallest skill set. Context management is the fourth
  efficiency layer after RTK (tool output), Caveman (replies) and Ponytail
  (code): it reduces input, never the work. All of it works with or without
  native subagents. See **Agent intelligence** below.

## Agent intelligence

- **Audit**: `docs/agents/audit.md` and `.agents/custom-skills/audit/` define a
  light, standard or deep pre-, continuous and post-execution audit. Missing
  requirements, scope drift and hidden failures are checked before "done".
- **Context**: `docs/agents/context-management.md` and
  `.agents/custom-skills/context-management/` keep the request, unresolved
  work, errors and next action under a budget. `scripts/checkpoint.sh` writes
  `docs/automation/state.md` at handoff and compaction boundaries.
- **Context Mode**: optional local engine for large tool output. One command,
  `./bin/tpl context status`, reports the install, the MCP entry, the hooks and
  the readiness label. Freebuff has no native adapter and uses the Codex server
  adapter as a compatibility shim. Nothing is vendored. See
  `docs/agents/context-mode.md`.
- **Hindsight**: optional memory service that keeps facts across sessions.
  `./bin/tpl hindsight status` reports the server and the MCP entry; `setup` is
  a dry run until you pass `--apply`. Freebuff Desktop loads stdio servers only,
  so the entry serves the CLI and SDK today. See `docs/agents/hindsight.md`.
- **Routing**: `docs/agents/routing.md` maps bug, feature, refactor, build
  failure, research, launch, autonomous and review work to existing skills.
- **Discovery and orchestration**: search first, read narrowly; native
  subagents when present, sequential passes when not. One writer per file.
- **Compatibility**: `docs/automation/agent-compatibility.md` defines Native,
  Portable and Minimum levels and forbids claiming a capability that did not
  run.
- **Roles**: `.agents/roles/` holds nine model-neutral prompt contracts for
  orchestrator, auditor, reviewer, researcher, librarian, thinker, explorer,
  executor and context manager. No role names a model or provider.
  `./bin/tpl role show reviewer` prints one; `docs/agents/roles.md` explains the
  contract.
- **Capabilities**: `./bin/tpl capabilities` reports Native, Portable or
  Minimum, declared tools and the context budget. Subagents are declared with
  `AGENT_SUBAGENTS=1`, never guessed.
- **Evals**: `./bin/tpl eval` runs any harness command against an isolated
  fixture. `evals/scenarios/bug-fix` has a real failing test; results are
  ignored; CI tests the runner with a stub. See `docs/agents/evaluation.md`.
- **SDK adapter**: `docs/agents/sdk-adapter.md` maps the optional Codebuff SDK
  to the roles, skills, checkpoint, eval trace and trust rules. The SDK is not
  a dependency; the model is injected by the harness at runtime.
- **Security**: `docs/agents/security.md` covers the Markdown-only trust
  boundary, executable agents, MCP, secrets and eval isolation.
- **TUI sessions**: `scripts/tmux-agent.sh` is an optional tmux helper with
  bracketed paste and capture logs. tmux is not required.
- **Upstream**: `docs/agents/upstream-capabilities.md` records the Freebuff
  and Codebuff SDK investigation, commit, licence and what was adopted,
  consolidated, deferred or excluded.

## Credits and support

This template adapts engineering ideas from
[Freebuff](https://github.com/CodebuffAI/freebuff), including its agents,
docs, evals, runtime and tmux helpers. The Codebuff SDK informed the optional
adapter contract. Freebuff and the SDK are Apache-2.0, Copyright CodebuffAI.
The 26 Matt Pocock skills are MIT, Ponytail is MIT and Caveman is Apache-2.0.
No upstream Freebuff files are vendored; the tmux helper adapts the
bracketed-paste sequence. Context Mode is Elastic-2.0 and is installed by the
user, never vendored. The full credit and licence
record is in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

Freebuff is free and ad-funded. On 2026-12-10 it had no official donation page.
Official support paths are the [optional paid plans](https://freebuff.com/plans),
[advertising that funds free access](https://freebuff.com/advertisers), and
the [Discord community](https://discord.gg/yXG3w7wxfs). Do not use an
unofficial donation link.

## What is inside

```
AGENTS.md              canonical agent instructions
GLOSSARY.md            domain language
docs/agents/           issue tracker, audit, context, roles, evals, security, SDK adapter
docs/engineering/      workflow, standards, build, gates, cleanup, validation
docs/automation/       Ralph loop, agent compatibility, progress, local state
docs/adr/              architecture decisions
scripts/               validate, init, skills, cleanup, ralph, checkpoint, roles, evals
evals/                 isolated agent eval scenarios
bin/tpl                the command interface
config/                project toolchain configuration
.agents/skills/        installed engineering skills
.agents/custom-skills/ repository-specific agent skills
.agents/roles/         model-neutral role prompts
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
fresh context, proportionate audit, checks, one commit. It refuses to push or
merge. See `docs/automation/ralph.md`.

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
