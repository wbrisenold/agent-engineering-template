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

Move the phase with `./scripts/pilot.sh phase <name>`. The phase document and
the drift gate are added by the drift ticket.

## Setup

`start` runs the existing setup command. Without `gh`, it does the local work
and prints the exact command to finish the GitHub steps. The setup skill
guardrails still apply: keep the canonical instructions canonical, keep the
harness pointer short, keep existing domain docs, and create only missing
labels.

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
and stays in grill. A complete summary is recorded in that file and the state,
then the read-only finder runs. Review the matches, then rerun with `--yes` to
install them or `--skip` to choose no agents. It advances to spec only after one
of those flags; `phase spec` refuses while no finder result is recorded. Use
`--source` when the checkout is not at `/tmp/agency-agents` or
`AGENCY_AGENTS_SOURCE`. If no checkout exists, give the documented clone
command; do not invent a match.

Add settled terms under `## Domain terms` as `- **Term**: definition`. Add a
hard-to-reverse choice under `## Decisions` with `### Decision: Title`, followed
by Context, Decision and Consequences text. `grill-done` appends new glossary rows and
creates the next ADR number. Existing entries and ADRs stay unchanged. Put a
question needing runnable evidence under `## Prototype detour`; the Pilot
records the detour and stays in grill instead of guessing or advancing.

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

## Record

The checkpoint contains the task, phase, next action, important files,
validation, file digests, the Grill summary (`Grill`), round (`GrillRound`),
frontier (`Frontier`), the agency result (`Agency`), the spec (`Spec`),
`SpecTitle`, `SpecFile` and `SpecApproved`. The full summary is in
`docs/automation/grill-summary.md`; the spec is in
`docs/automation/spec.md`. The Pilot is the only writer of the Pilot fields.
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
