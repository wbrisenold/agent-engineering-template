# Pilot

The Pilot owns the start of a project and the route through the engineering
workflow. It is a mode, not a second workflow.

## Start

Say "hello", "start" or a similar phrase. An agent runs:

```bash
./scripts/pilot.sh start
```

The Pilot runs the existing local setup, writes the phase and next action to
the checkpoint, and shows the first step. It accepts loose language. It refuses
the template repository: create a child repository first.

## Adopt an existing project

An existing repository with commits and no Pilot record can adopt one:

```bash
./scripts/pilot.sh adopt --task "Existing app"
```

The command chooses the current phase from named evidence: retro, review,
spec or ticket artefacts when present, otherwise tracked files at HEAD. It
writes only the checkpoint, names the evidence in `Evidence`, and does not
rewrite source or docs. It works with a dirty tree and without `gh`. `status`
and `resume` work immediately. Use `--phase` only to override the evidence;
the record then says `explicit --phase`.

## Status and resume

```bash
./scripts/pilot.sh status
./scripts/pilot.sh resume
```

`status` shows the task, phase, next action and any stale file. `resume` does
the same and fails when no Pilot record exists. The record is
`docs/automation/state.md`; it is local and ignored by Git.

## Phases

```text
setup → grill → spec → tickets → implement → review → retro → done
```

Move the phase with `./scripts/pilot.sh phase <name>`. Run
`./scripts/pilot.sh check` to prove this phase line, `AGENTS.md` and the three
start docs still agree. The check needs no Pilot record.

## Setup

`start` runs the existing setup command. Without `gh`, it does the local work
and prints the exact command to finish the GitHub steps. The setup skill
guardrails still apply: keep the canonical instructions canonical, keep the
harness pointer short, keep existing domain docs, and create only missing
labels.

## Role

Before the work starts, choose the role that fits it and record the choice:

```bash
./scripts/pilot.sh role --name researcher --reason "The answer needs primary sources."
```

`status` prints the role and the reason. Do not show the user a menu; if the
user names a role, use it. A missing reason is refused, and an old record
without the fields stays valid. The available roles are in
`docs/agents/roles.md`.

## Research

The first product statement needs a source-cited research brief. Official
documentation answers technical facts. The pinned last30days copy answers
product and market questions:

```bash
./scripts/pilot.sh research --query "what people want in shift scheduling"
```

It runs `tools/last30days/last30days.sh`, extracts the source URLs and writes
`docs/automation/research-brief.md`. It records `Research`, `ResearchStatus` and
`ResearchTool` in the checkpoint. `--fixture FILE` is a test-only seam that
needs `LAST30DAYS_ALLOW_FIXTURE=1`, and `--mock` uses the pinned engine
offline. The pin, MIT licence notice, wrapper
and prerequisites live under `tools/last30days/`; the engine is fetched at the
pin on first use into an ignored cache. It is not an `.agents` skill, and
nothing installs software.

A missing or failed tool records `ResearchStatus: blocked`, writes
`docs/automation/research-unblock.md`, opens a research unblock ticket when
`gh` is ready, and otherwise prints the exact command and asks the user. The
phase stays grill. It never skips to the spec and never guesses.

## Grill

When setup is done, the first grill round is about the product. Ask:

- What kind of project is this?
- What do you want to make?

Then ask for the target user and the first useful outcome. Do not ask whether
to keep the template, whether setup is enough, or whether to continue. The
template and setup are already decided. A setup-only run is the user's
decision, not the opening question; if the user says it, record it and run
`./scripts/pilot.sh phase done`.

Run the first round interactively or from a stub conversation:

```bash
./scripts/pilot.sh grill
./scripts/pilot.sh grill --conversation /path/to/answers.txt
```

The script prints one numbered question set at a time. Each question has a
recommended answer. `yes` accepts it. The round is saved in
`docs/automation/grill-round-1.md`, and the checkpoint keeps its frontier.

The grill ends only with a complete summary. Use these exact headings:

```text
## Problem
## Objectives
## Stories
## Requirements
## Constraints
## Acceptance criteria
## Exclusions
## Risks
## Research brief
```

Every section needs content. The Research brief needs at least one source URL.
The grill does not skip an unknown fact or guess it. Write the summary to
`docs/automation/grill-summary.md`, then run:

```bash
./scripts/pilot.sh grill-done --text "$(cat docs/automation/grill-summary.md)"
```

`grill-done` refuses a missing section, an empty section or an uncited brief,
and stays in grill. It also refuses until `research` recorded a source-cited
brief. A complete summary is recorded in that file and the state,
then the read-only finder runs. Review the matches, then rerun with `--yes` to
install them or `--skip` to choose no agents. It advances to spec only after one
of those flags; `phase spec` refuses while no finder result is recorded. Use
Use `--source` when the checkout is not at `/tmp/agency-agents` or
`AGENCY_AGENTS_SOURCE`. If no checkout exists, the finder fetches the roster
from the agency repository at the pinned commit, verifies the MIT licence and
writes `agency-fetch.lock` beside it. A moved, missing or unverified source
fails closed and writes no match. The source installer never runs. The finder
ranks the matches and copies nothing; the Pilot installs only selected agents
after explicit consent. The starter-role fallback is shown for review and is
never installed automatically.

Add settled terms under `## Domain terms` as `- **Term**: definition`. Add a
hard-to-reverse choice under `## Decisions` with `### Decision: Title`, followed
by Context, Decision and Consequences text. `grill-done` appends new glossary rows and
creates the next ADR number. Existing entries and ADRs stay unchanged. Put a
question needing runnable evidence under `## Prototype detour`; the Pilot
records the detour and stays in grill instead of guessing or advancing.

## Prototype detour

If a Grill question needs a runnable answer, put it under `## Prototype detour`.
The Pilot records `Prototype: pending` and stays in Grill. Start the detour:

```bash
./scripts/pilot.sh prototype --begin
# Build the throwaway answer on the new prototype/<stamp> branch.
./scripts/pilot.sh prototype --answer "The answer, with evidence."
```

`--begin` refuses a dirty tree, creates the branch and records it. `--answer`
commits the throwaway work on that branch, writes
`docs/automation/prototype-answer.md`, returns to the original branch, and
records `Prototype: answered`. It never merges the branch. Rerun `grill-done`
to advance to spec with the answer; the spec can link the answer file.

## Unblock ticket

When one unknown fact stops the work, create one linked unblock ticket instead
of guessing:

```bash
./scripts/pilot.sh unblock --text "Does the supplier API accept offline keys?" --parent 42
```

The new ticket carries `ready-for-agent` and the parent is blocked by it with a
native GitHub edge. Ralph drains the unblock ticket first. The parent becomes
ready only after the unblock ticket closes. The command records `Unblock`,
`UnblockParent` and `UnblockUrl`. Without `gh` it fails and asks the user; it
never writes a guessed answer or a fake ticket. A ticket-plan cycle is refused
by `tickets`, and a time budget or human-only blocker stops the chain with a
visible reason.

## Spec

When the grill has advanced to spec, write the spec without a second
interview:

```bash
./scripts/pilot.sh spec --text "$(cat docs/automation/spec.md)" --title "Shift Board"
./scripts/pilot.sh spec --approve
```

The spec needs the eight headings Problem, Objectives, Stories, Requirements,
Constraints, Acceptance criteria, Exclusions and Risks. It must use at least
one glossary term. The command appends a Domain references section with the
glossary and ADR links, writes `docs/automation/spec.md`, and records `Spec`,
`SpecTitle`, `SpecFile` and `SpecApproved` in the checkpoint.

With `--publish` and a working `gh`, it runs `gh issue create` with the title
`Spec: <title>` and the `ready-for-agent` label. Without `gh`, the local file
is kept and the exact publish command is printed. `spec --approve` records the
approval and moves to tickets; `phase tickets` refuses before that approval.

## Tickets

When the spec is approved, write one vertical-slice ticket per `## 01 Title`
heading. Each ticket needs `### What to build`, `### Acceptance criteria` and
`### Blocked by`. Use `none` for an unblocked ticket and the two-digit ticket
ID for an edge:

```bash
./scripts/pilot.sh tickets --text "$(cat /tmp/tickets.md)" --publish
./scripts/pilot.sh tickets --approve
```

The command rejects a missing section, an unknown blocker and a cycle. It
requires at least one unblocked frontier ticket, writes one file per ticket
under `docs/automation/tickets/`, and records `Tickets`, `TicketsApproved` and
`Frontier`. With `--publish` and a working `gh`, it creates issues with the
`ready-for-agent` label and adds native blocking edges; the ticket body keeps
the text edge as the fallback. Without `gh`, it writes local files and prints
the exact publish commands. `tickets --approve` moves to implement; `phase
implement` refuses before approval.

## Implement

After the ticket plan is approved, the first code-writing step is one Ralph
iteration for the frontier ticket:

```bash
./scripts/pilot.sh implement
# Do the work in this session.
./scripts/pilot.sh implement --done
```

The first command refuses a dirty tree and prepares the inline Ralph prompt for
the frontier ticket. It does not run a second agent. The second command runs
the full gate, commits, closes the ticket, and moves the Pilot to review. Set
`RALPH_AGENT_CMD` or pass `--agent "<headless command>"` only when you want an
external bounded loop; the default is inline. Ralph never pushes or merges.

## Review

In phase review, record one finding per line with a file, line and severity:

```bash
./scripts/pilot.sh review --text "scripts/pilot.sh:12 medium: The check is not covered." --approve
```

The default label is `self-review`. Use `--independent` only after a separate
reviewer actually ran. The findings are saved to `docs/automation/review.md`
and the record. `--approve` moves to retro.

## Retro

In phase retro, record the recurring cause and what it becomes:

```bash
./scripts/pilot.sh retro --text "The missing check recurred; add a gate check." --done
```

The text must name a check, doc or ticket. The retro is saved to
`docs/automation/retro.md`; `--done` completes the Pilot and clears the next
action.

## Command module

The non-phase commands `research`, `role` and `unblock` live in
`scripts/pilot-commands.sh`. `scripts/pilot.sh` owns the state helpers and
sources that module before dispatch. It reads the same `$state`; it has no
state of its own.

## Record

The checkpoint contains the task, phase, next action, important files,
validation, file digests, the Grill summary (`Grill`), round (`GrillRound`),
frontier (`Frontier`), the agency result (`Agency`), the research brief
(`Research`, `ResearchStatus`, `ResearchTool`, `ResearchUnblock`), the spec (`Spec`),
`SpecTitle`, `SpecFile`, `SpecApproved`, the ticket plan (`Tickets`) and
`TicketsApproved`, `Implement`, `Review`, `ReviewFile` and `Retro`. The full summary is in `docs/automation/grill-summary.md`;
the spec is in `docs/automation/spec.md`; the tickets are in
`docs/automation/tickets/`. The Pilot is the only writer of the Pilot fields.
An old checkpoint without them stays valid.

## Session start

Run `scripts/session-start.sh` at session start, or use the hook example in
`docs/agents/hooks.md`. It shows the active Pilot record, checks a normal
checkpoint, or says there is none. It writes nothing.

## Concern flow

When the user raises a concern, run:

```bash
./bin/tpl concern "the concern, in the user's words"
```

The command records the concern and prints one flow: Grill With Docs, To Spec,
To Tickets, Implement one ticket, Retro. The skills are prompt-driven, so the
agent runs them; the command records the concern and the phase, and prints the
exact phase command after each step. Code Review is inside Implement for this
flow. On a fresh project the output starts with step 0: finish setup. Do not
skip a step unless the user says so.

## Start detection

```bash
./scripts/pilot.sh detect "hello"
```

The command exits 0 for a start request. It accepts greetings and start
phrases, ignores case and punctuation, and rejects a normal engineering
request. The agent may start the Pilot from any clear request; detection is a
hint, not a gate.
