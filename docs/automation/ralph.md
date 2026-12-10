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
(`.agents/skills/ponytail/SKILL.md`) and the Caveman skill
(`.agents/skills/caveman/SKILL.md`). Each iteration starts with a fresh context,
so it must load the policy again. The loop may use RTK to compact verification
output when `rtk` is installed; it must not install RTK, hooks or pipelines,
and it must not hide a failure behind compression. Its progress line uses the
caveman voice; commit messages do not.

## One iteration

1. The loop refuses to start on a dirty working tree; unattended commits must
   contain only the agent's work.
2. The prompt names `AGENTS.md`, the workflow and one startable
   `ready-for-agent` issue.
3. The agent implements and runs `./bin/tpl check`; it does not commit.
4. The loop runs the gate again, commits with the issue number and title, then
   closes the issue with the commit in a comment. It starts the next iteration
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
Another session resumes by reading it and the issue state, not by replaying a
chat. `git log` is the second record.

## When the harness cannot run unattended

Run one iteration manually: follow the same prompt, run the gate, commit, and
append the progress line yourself. The procedure is identical.
