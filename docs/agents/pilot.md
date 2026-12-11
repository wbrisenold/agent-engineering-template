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

## Record

The checkpoint contains the task, phase, next action, important files,
validation and file digests. The Pilot is the only writer of the Pilot fields.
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
