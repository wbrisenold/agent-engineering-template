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

## One iteration

1. The prompt names `AGENTS.md`, the workflow and one `ready-for-agent` issue.
2. The agent implements, runs `./bin/tpl check`, and commits.
3. The loop verifies: the working tree changed, the gate passed, a commit
   exists. It then starts the next iteration with fresh context.

## Safeguards

| Limit | Default | Effect |
| --- | --- | --- |
| Iterations | 1 | Stops after N |
| Minutes | 60 | Stops when the budget is spent |
| Consecutive failures | 3 | Stops on the third |
| Free disk | 2 GB | Refuses to start below it |

It never pushes, merges, rebases or resets. It commits locally only.

## Progress and resumption

`docs/automation/progress.md` records iteration, issue, commit and result.
Another session resumes by reading it and the issue state, not by replaying a
chat. `git log` is the second record.

## When the harness cannot run unattended

Run one iteration manually: follow the same prompt, run the gate, commit, and
append the progress line yourself. The procedure is identical.
