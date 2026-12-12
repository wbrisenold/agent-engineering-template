# Ralph: bounded autonomous loop

`scripts/ralph.sh` runs a coding agent repeatedly, one ticket at a time, with a
fresh context each iteration and a persistent progress file.

## Run it

```bash
./bin/tpl ralph --agent "<headless agent command>" --iterations 3 --max-minutes 90
./bin/tpl ralph --agent "<headless agent command>" --ticket 42
./bin/tpl ralph --all --agent "<headless agent command>" --max-minutes 240
```

`--agent` is any command that reads a prompt on stdin. The loop writes the
prompt; the harness choice is yours. The Freebuff CLI opens an interactive TUI
and the desktop app has no headless stdin command; neither can be this shell
command. Use a harness with a headless mode.

## Inline mode

Use inline mode when the current agent, not a separate process, must do the
work. It selects one ticket and writes its prompt; it never starts Codex, a
Freebuff TUI or another external session.

```bash
./bin/tpl ralph --inline
# Implement the printed ticket in this session.
./bin/tpl ralph --finish
```

`--inline` refuses a dirty tree and writes the ticket and prompt under
`.git/ralph-inline/`. The current agent implements the ticket and runs the
focused checks. `--finish` runs the full gate, commits, closes the ticket,
appends progress and removes the inline state. It preserves the same safety
rules: no push, merge, rebase or reset. Run `--inline` again for the next
ticket. The prompt file is local and is not committed.

## All ticket work

`--all` drains the ready queue. It selects the lowest-numbered open issue that
is labelled `ready-for-agent`, has no open blocker, is not titled `Spec:` and
is not excluded. Each ticket gets a fresh context and one commit; the loop then
starts the next ticket. It stops when no startable ticket remains, the
iteration cap is reached, the time budget ends, or three consecutive iterations
fail. The default cap in all mode is 100 iterations; `--iterations` narrows it.

An umbrella spec is a plan, not a ticket, so all mode skips titles that start
with `Spec:` and prints `skip: #N is a spec, not a ticket`. Use `--ticket N` to
run one deliberately. Use `--exclude 2,3` for other umbrellas.

An all-blocked queue is not an empty queue. Ralph prints every blocked ticket
with its open blockers, marks a blocker whose title starts with `Human:` as
needing a human, and exits 1. An empty ready queue exits 0. Use
`./scripts/pilot.sh unblock --text "<one unknown>" --parent N` to add a linked
unblock ticket; the parent becomes ready only after that ticket closes.

A finished ticket that is still open blocks its children. Close it. `--exclude`
only hides a ticket; it does not unblock its children. If the agent makes no
changes, the loop stops non-zero and does not close the ticket, so a finished
open ticket cannot be closed with an empty commit. An explicit `--ticket 0` is
the sentinel used to capture the prompt; it does not fail.

Every run creates a local review branch, `ralph/<stamp>` by default or
`--branch NAME`, before the first iteration. It leaves you on that branch;
review and merge it yourself. Token cost is owned by the harness: use its
budget and `--max-minutes`; the script has no token counter.

All mode still refuses a dirty working tree. It never pushes, merges, rebases
or resets.

## Default policy in every iteration

The prompt names `docs/engineering/agent-policy.md`, the Ponytail skill
(`.agents/skills/ponytail/SKILL.md`), the Caveman skill
(`.agents/skills/caveman/SKILL.md`), the audit and routing docs and the audit,
context-management and codebase-discovery skills. Each iteration starts with a
fresh context, so it must load them again. Before iteration 1 the loop runs
`scripts/rtk.sh ensure`, so it installs RTK when the machine lacks it; it never
installs a harness hook and never hides a failure behind compression. A failed
install is not fatal: the prompt says RTK is unavailable and commands run raw.
Its progress line uses the caveman voice; commit messages do not.

## One iteration

1. The loop refuses to start on a dirty working tree; unattended commits must
   contain only the agent's work.
2. The prompt names `AGENTS.md`, the workflow, the audit and context policies
   and one startable `ready-for-agent` issue.
3. The loop writes `docs/automation/state.md` (when `scripts/checkpoint.sh`
   exists), then the agent runs the proportionate audit, implements and runs
   `./bin/tpl check`; it does not commit.
4. The loop runs the gate again, commits with the issue number and title,
   updates the checkpoint with the changed files and validation, then closes
   the issue with the commit in a comment. It starts the next iteration
   with fresh context.

## Safeguards

| Limit | Default | Effect |
| --- | --- | --- |
| Iterations | 1 (100 with `--all`) | Stops after N |
| Minutes | 60 | Stops when the budget is spent |
| Consecutive failures | 3 | Stops on the third |
| Free disk | 2 GB | Refuses to start below it |
| Clean tree | required | Refuses to start with uncommitted changes |
| All queue | off | `--all` drains ready tickets; `--exclude N[,N]` skips more |
| Branch | `ralph/<stamp>` | Review before merge; `--branch NAME` overrides |
| Inline | off | `--inline` prepares one prompt; `--finish` commits it |
| Exit status | - | Non-zero when any iteration failed |

It never pushes, merges, rebases or resets. It commits locally only.

A failure is loud: the loop exits non-zero when any iteration failed, even if a
later iteration succeeded. A failed gate leaves the agent's changes in the tree,
because discarding them is destructive; the next run refuses to start until a
human commits or reverts them. An explicit `--ticket` is retried while it
fails; it is consumed only after a successful commit.

## Progress and resumption

`docs/automation/progress.md` records iteration, issue and result.
`scripts/checkpoint.sh` records the work inside an iteration; its state file is
ignored by Git. Another session resumes by reading those records, the issue and
the diff, not by replaying a chat. `git log` is the second record.

## When the harness cannot run unattended

Run one iteration manually: follow the same prompt, run the gate, commit, and
append the progress line yourself. The procedure is identical.
