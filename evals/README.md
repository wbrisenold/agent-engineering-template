# Evals

Portable agent eval scenarios. Read `docs/agents/evaluation.md` first.

The default agent is Freebuff Desktop. It has no headless stdin command; run a
scenario in a fresh Git copy with the Freebuff agent, or in a new CLI chat. The
shell runner needs a headless command and has no default.

```bash
./bin/tpl eval --list
./bin/tpl eval --scenario bug-fix --agent "<headless agent command>"
```

A scenario is a directory with `task.md`, an optional `fixture/` and a
`check.sh`. The runner copies the fixture to a temporary Git repository, sends
the task to any agent command on stdin, runs the check and writes a result to
`evals/results/` (ignored).

The included scenarios are `bug-fix` (wrong arithmetic), `feature-slice`
(missing inventory total), `build-failure` (syntax error), `bank-transfer`
(a multi-file transfer and overdraft fix) and `payment-retry` (symptoms only:
a lost gateway response charges one order twice). Add scenarios only
for failures that would be a real incident. Prefer a deterministic check over an
AI judge; if a judge is needed, use the rubric in the evaluation doc and hide
the harness identity. The Freebuff baseline is in
`docs/engineering/readiness.md`; its exact diffs are in
`evals/baselines/2026-12-11-freebuff.md`. A fresh Freebuff CLI 0.2.38 session
(model DeepSeek V4.1 Flash Efficient, key `m-61c26317cc`) passed 3/3, and
Freebuff Desktop subagents passed `bank-transfer` 1/1 and `payment-retry` 1/1
(4/4 hidden checks). The shell runner has no built-in model.

`judge-prompt.md` is the optional model-neutral judge. Give it the task, diff,
check output and summary, not the harness name.

CI runs `tests/agent-eval.sh`, which proves the runner with a stub agent. CI
does not call a model.
