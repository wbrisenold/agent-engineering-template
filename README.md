# Agent Engineering Template

A reusable, local-first template for building software with AI coding agents.
It gives every new project the same agent instructions, engineering skills,
build commands, quality gate, issue workflow and maintenance scripts. It is
model-independent: `AGENTS.md` is canonical and short adapters point to it for
the supported harnesses.

- **Repository:** <https://github.com/wbrisenold/agent-engineering-template>
- **Licence:** MIT
- **Status:** public template. The full scaffold is the default; the core
  profile is an explicit trim. Community support runs through GitHub
  Discussions and Issues, with no response promise. The internal scoreboard is
  in [docs/engineering/readiness.md](docs/engineering/readiness.md).
- **Security:** [SECURITY.md](SECURITY.md); new projects install the push guard
  in init/bootstrap, and existing checkouts run `./bin/tpl hooks`.
- **Skills:** 28 installed, pinned in `skills-lock.json` (`mattpocock/skills`, Ponytail, Caveman), plus 6 repository-specific skills in `.agents/custom-skills/`

## New to agentic coding?

Start with [docs/beginner-guide.md](docs/beginner-guide.md). It goes from an
empty machine to a first working project, one step at a time, in plain words.

The guide and the demo use [Freebuff](https://freebuff.com/) as the default
path. Freebuff stays free; there is no referral parameter. Claude Code and
Codex are first-class harnesses: `AGENTS.md` is canonical, `CLAUDE.md` points
to it, and `.codex/` carries the hook adapter. [OpenInterpreter](https://github.com/OpenInterpreter/open-interpreter)
is an optional fourth harness; it runs `scripts/session-start.sh` manually and
does not use the hook installer. Other adapters stay best effort.

There is one path, not a fast route: setup, grill, spec, tickets, implement,
review and retro. An experienced user can skip the beginner explanation. The
same intensive Grill still applies.

## Why

Agents repeat the same setup work in every repository, and each repository
drifts. This template makes the setup explicit, versioned and verifiable:
one instruction file, one command interface, one quality gate, one issue
workflow.

## Who it is for

Use it when you start repositories often and want the same tested
instructions, gate, issue workflow and security boundary in each one. Use it
when you want a model-neutral start that does not depend on one agent vendor.

Do not use it when one short `AGENTS.md` is enough. This is a full scaffold:
dozens of documents, a large gate and extra layers for autonomy, context and
evaluation. That size is the cost of the consistency. If you do not need the
consistency, the cost is not worth it. This is not a general-purpose product
with a support promise.

The candid assessment, including what should be cut next, is in
[readiness](docs/engineering/readiness.md#does-it-deserve-to-exist).

## What it costs

The core is the instruction file, the command interface, the gate,
initialization, the issue workflow and the push guard. The rest is default-on:
the Pilot, Ralph, the nine roles, the eval suite, the output policy, the
context engine, the tmux helper and the SDK adapter note.

They are part of the scaffold, not a menu. The full scaffold is the default. A
derived project can trim it explicitly with `./bin/tpl core --yes`. That deletes the files and their references, and
the gate skips a layer when its files are absent. The template checkout refuses
the command unless you pass `--force`.

## Core profile

A derived project can drop the roles, evals, Freebuff inventory, SDK note,
tmux helper and Context Mode engine. Run:

```bash
./bin/tpl core --yes
./bin/tpl check
```

The command deletes those files and the links and sections that point to them.
The gate then skips those layers. The core keeps the instructions, the gate,
init, the issue workflow, the Pilot, Ralph, audit, context checkpoint, the
security guard and the skills. The template checkout refuses the command
unless you pass `--force`.

## Blank template

For a project with no template credits and an empty README, run the first
init with the blank profile:

```bash
./scripts/init-repo.sh --blank
```

It runs the core profile, removes the template guides, the competitor and
reference pages, the environment audit and the template ADRs, empties
`README.md` and `docs/README.md`, and removes the author's prose. It gives
`LICENSE` a new copyright holder (the local Git user, or the repository owner
when that name is unset) and keeps the template MIT, Freebuff Apache and skill
licence notices, because those licences require them. To apply the blank
profile after init, run `./bin/tpl blank --yes`. The template checkout refuses
`./bin/tpl blank` unless you pass `--force`; run the init command in a derived
project.

## The one path

A new project runs all seven phases in order:

```bash
./scripts/pilot.sh start                 # 1. setup
./scripts/pilot.sh phase grill           # 2. grill
./scripts/pilot.sh research --query "<the product question>"
./scripts/pilot.sh grill-done --text "$(cat docs/automation/grill-summary.md)" --skip
./scripts/pilot.sh phase spec            # 3. spec; write the spec first
./scripts/pilot.sh spec --text "$(cat docs/automation/spec.md)"
./scripts/pilot.sh spec --approve
./scripts/pilot.sh tickets --text "$(cat /tmp/tickets.md)"  # 4. tickets
./scripts/pilot.sh tickets --approve
./scripts/pilot.sh implement             # 5. implement; finish with implement --done
./scripts/pilot.sh review --text "<findings>" --approve    # 6. review
./scripts/pilot.sh retro --text "<retro>" --done           # 7. retro
```

The commands are explained in [docs/agents/pilot.md](docs/agents/pilot.md).
There is no second fast route; the work and the gate are the same for a
beginner and an experienced user.

## Create a project from it

1. GitHub → **Use this template** → **Create a new repository**.
2. Clone the new repository into its canonical path.
3. Start an agent and say: **initialize this repository**.
4. The agent runs `scripts/init-repo.sh`, then follows the
   `setup-matt-pocock-skills` skill once to complete the tracker, the five
   triage labels and the domain docs. It runs `./bin/tpl check` last.

Initialization is idempotent; running it twice changes nothing that exists.
The first milestone is a clean Pilot start and Grill. Adoption proof is one
checked change in an outside user's repository, not a star count or a release.

## Community support

Use [GitHub Discussions](https://github.com/wbrisenold/agent-engineering-template/discussions)
for questions, ideas and show-and-tell. Use
[GitHub Issues](https://github.com/wbrisenold/agent-engineering-template/issues)
for a bug or a concrete request. This is community support with no response
promise. Report a security problem through [SECURITY.md](SECURITY.md), not a
public issue. There is no release tag and no 1.0 claim; the GitHub template is
the distribution.

## Try it locally

Run `./scripts/demo.sh`. It copies the template to a temp folder, starts the
Pilot with a placeholder origin, and runs the child gate (template-only checks
skip). It does not create a GitHub repository and does not push.

## Operate it

```bash
./bin/tpl bootstrap # prerequisites, and RTK when missing
./bin/tpl doctor    # environment and resources
./bin/tpl check     # the quality gate
./bin/tpl core      # remove the extra layers from a derived project
./bin/tpl blank     # remove template credits and empty the README
./bin/tpl agency    # find or install agency-agents as Freebuff skills
./bin/tpl skill-hooks # merge the optional skill activation hooks
./bin/tpl hooks     # install the local pre-push guard
./bin/tpl help      # every command, one line each
```

On a fresh repository no toolchain is configured yet: `build` says so and the
gate passes. Choose a language in `config/project.env` (see
`config/project.env.example`) and the same commands drive it.

## How agents use it

- `AGENTS.md` is canonical. These short adapters point at it:
  `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`,
  `.cursor/rules/000-project.mdc`, `.windsurf/rules/000-project.md`,
  `.clinerules/000-project.md` and `CONVENTIONS.md` (Aider:
  `aider --read CONVENTIONS.md`). C50 keeps them short pointers.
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

## Optional: agency agents

Freebuff reads project skills; its docs do not list Claude Code subagent files.
To use the
[agency-agents](https://github.com/msitarzewski/agency-agents) roster, install
selected agents as skills:

```bash
./bin/tpl agency --division engineering --yes
```

With no local checkout, the finder fetches the roster at the pinned commit and
verifies its MIT licence first. A moved or unverified source fails closed, and
the source installer never runs. For an offline checkout, pass
`--source /path/to/agency-agents`.

Before the summary, the Pilot records the product research:

```bash
./scripts/pilot.sh research --query "what people want in shift scheduling"
```

The pinned tool is under `tools/last30days/`, with its MIT licence. At the end
of Grill, the Pilot runs:

```bash
./scripts/pilot.sh grill-done --text "$(cat docs/automation/grill-summary.md)"
```

The summary needs the eight spec sections and a Research brief with a source
URL. `grill-done` refuses without the recorded research brief. It runs the finder, records the result, and advances to spec only after
you rerun with `--yes` to install the matches or `--skip` to choose no agents.
The finder alone is read-only:

```bash
./bin/tpl agency find --text "a web app for shift workers" --limit 5
```

It ranks the roster and prints the install command without consent pre-filled.
It uses `/tmp/agency-agents` or `AGENCY_AGENTS_SOURCE` when `--source` is
absent. An empty or product-only summary gets a small generic starter set;
review it before you install.

The roster is opt-in; no agency agent is copied by default. The adapter reads
the agent Markdown and writes `SKILL.md` directly into `.agents/skills`; it does
not run the checkout's installer. It does not create
`.claude/agents`; Freebuff's docs list project skills, not subagents. Use
`--agent` for one agent, `--all` for the full roster, `--dry-run` first, and
`--force` to replace an existing skill. It records the source commit in
`.agents/skills/agency-agents.lock`. The agency-agents licence is MIT; see
`THIRD_PARTY_NOTICES.md`.

## Agent intelligence

- **Audit**: `docs/agents/audit.md` and `.agents/custom-skills/audit/` define a
  light, standard or deep pre-, continuous and post-execution audit. Missing
  requirements, scope drift and hidden failures are checked before "done".
- **Context**: `docs/agents/context-management.md` and
  `.agents/custom-skills/context-management/` keep the request, unresolved
  work, errors and next action under a budget. `scripts/checkpoint.sh` writes
  `docs/automation/state.md` at handoff and compaction boundaries.
- **Context Mode**: extra local engine for large tool output. One command,
  `./bin/tpl context status`, reports the install, the MCP entry, the hooks and
  the readiness label. Freebuff is not a native host: the template writes the
  two entries that work, hooks through the `claude-code` adapter and an MCP
  server wrapped to `cd` into the repo. That route ran on 2026-12-11: MCP
  tools, hooks and database. Nothing is vendored. See
  `docs/agents/context-mode.md`.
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
  fixture. The five scenarios are real failing tasks; results are ignored; CI
  tests the runner with a stub. The Freebuff baseline is in
  `docs/engineering/readiness.md` and records five runs. See
  `docs/agents/evaluation.md`.
- **SDK adapter**: `docs/agents/sdk-adapter.md` maps the extra Codebuff SDK
  to the roles, skills, checkpoint, eval trace and trust rules. The SDK is not
  a dependency; the model is injected by the harness at runtime.
- **Security**: `docs/agents/security.md` covers the Markdown-only trust
  boundary, executable agents, MCP, secrets and eval isolation.
- **Skill hooks**: the four essential hooks from
  [claude-code-infrastructure-showcase](https://github.com/diet103/claude-code-infrastructure-showcase)
  are in `.claude/hooks/`. They suggest skills from the prompt, track edits and
  guard optional `block` rules. Install the runtime with
  `npm install --prefix .claude/hooks` (or `(cd .claude/hooks && bun install)`),
  then run `./bin/tpl skill-hooks setup --harness claude --apply` (or `codex`
  or `freebuff`). `setup` merges into the harness and keeps Context Mode hooks.
  The optional Stop hooks are not enabled; they need project-specific checks.
  See `docs/agents/hooks.md`.
- **TUI sessions**: `scripts/tmux-agent.sh` is an extra tmux helper with
  bracketed paste and capture logs. tmux is not required.
- **Upstream**: `docs/agents/upstream-capabilities.md` records the Freebuff
  and Codebuff SDK investigation, commit, licence and what was adopted,
  consolidated, deferred or excluded.

## Credits and support

This template adapts engineering ideas from
[Freebuff](https://github.com/CodebuffAI/freebuff), including its agents,
docs, evals, runtime and tmux helpers. The Codebuff SDK informed the extra
adapter contract. Freebuff and the SDK are Apache-2.0, Copyright CodebuffAI.
The 26 Matt Pocock skills are MIT, Ponytail is MIT and Caveman is Apache-2.0.
The four essential skill hooks adapt the MIT
[claude-code-infrastructure-showcase](https://github.com/diet103/claude-code-infrastructure-showcase).
The optional agency-agents adapter is MIT, Copyright (c) 2025 AgentLand
Contributors.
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
.claude/               skill hooks, rule config and harness hook settings
.codex/                Codex hook adapter and registration
.github/               CI, issue templates, Dependabot
```

## Engineering workflow

Discovery → prototype → specification → tickets → implementation → review →
retrospective. Each phase names the skill that does it and the artefact it
leaves behind. Start with the [Pilot](docs/agents/pilot.md), which owns the
seven-phase route and its record. Small changes skip phases; the workflow says
which.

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
fresh context, proportionate audit, checks, one commit. `./bin/tpl ralph --all`
drains every startable `ready-for-agent` ticket; every run uses a `ralph/<stamp>`
review branch. It skips `Spec:` umbrellas, honors blocking edges and excludes
`--exclude` tickets. Token cost is the harness's budget. It refuses to push or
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
