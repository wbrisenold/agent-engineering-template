# Ralph: bounded autonomous loop

`scripts/ralph.sh` runs a coding agent repeatedly, one ticket at a time, with a
fresh context each iteration and a persistent progress file.

## Run it

```bash
scripts/ralph.sh --agent "codex exec" --iterations 3 --max-minutes 90
scripts/ralph.sh --agent "claude -p" --ticket 42
```

`--agent` is any command that reads a prompt on stdin. The loop writes the
prompt; the harness choice is yours.

## Default policy in every iteration

The prompt names `docs/engineering/agent-policy.md`, the Ponytail skill
(`.agents/skills/ponytail/SKILL.md`), the Caveman skill
(`.agents/skills/caveman/SKILL.md`), the audit and routing docs and the audit,
context-management and codebase-discovery skills. Each iteration starts with a
fresh context, so it must load them again. Before iteration 1 the loop runs
`scripts/rtk.sh ensure`, so it installs RTK when the machine lacks it; it never
installs a harness hook and never hides a failure behind compression. A failed
install is not fatal: the prompt says RTK is unavailable and commands run raw. Before iteration 1 the loop
runs `scripts/rtk.sh ensure`; a failed install is not fatal, and the prompt then
tells the agent to run raw commands. Its progress line uses the caveman voice;
commit messages do not.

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
| Iterations | 1 | Stops after N |
| Minutes | 60 | Stops when the budget is spent |
| Consecutive failures | 3 | Stops on the third |
| Free disk | 2 GB | Refuses to start below it |
| Clean tree | required | Refuses to start with uncommitted changes |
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
