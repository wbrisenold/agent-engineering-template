# Agent evaluation

Evals compare harnesses, prompts and models on the same task. They are
optional, isolated and model-neutral. The runner does not call a model itself;
you give it any command that reads a prompt on stdin.

The default agent in this workspace is **Freebuff Desktop**. It has no headless
stdin command: the `freebuff` CLI opens the interactive TUI. Run a scenario in
a fresh Git copy with the Freebuff agent: copy `fixture/`, read `task.md`, make
the change, then run `check.sh`. A new CLI chat can run the scenarios
interactively; the fresh-session baseline used that route. The shell runner
below is for a harness with a headless command; it has no built-in default.

## Runner

```bash
scripts/agent-eval.sh --list
scripts/agent-eval.sh --scenario bug-fix --agent "<headless agent command>" --timeout 600
scripts/agent-eval.sh --scenario bug-fix --agent "my-agent --stdin" --keep
```

Each run:

1. copies the scenario fixture to a fresh temporary Git repository;
2. sends `task.md` on stdin to the agent command;
3. runs `check.sh` in the fixture after the agent exits;
4. writes a Markdown result to `evals/results/` (ignored by Git);
5. exits non-zero when the agent or the check fails.

The agent starts in the temporary repository, not this checkout. This isolates
artifacts, not the process: the agent inherits the environment and can read
absolute paths. Do not run an untrusted agent or expose secrets. Results
include exit status, duration, changed-file count, diff summary, check output
and the agent output tail, with common secret patterns redacted.

## Scenario contract

```
evals/scenarios/<name>/
  task.md      prompt, constraints and the check to run
  fixture/     files copied into the temporary repository
  check.sh     exits 0 only when the task is complete
```

Keep fixtures small. A check must verify behaviour, not source text. Add a
scenario only when a failure would be a real incident, not a style preference.
When the task must be diagnosed from symptoms, keep the tests out of `fixture/`
and run them from the scenario directory in `check.sh`; `payment-retry` does
this so the tests do not name the cause.
The included scenarios are real failing tasks: `bug-fix` (wrong arithmetic),
`feature-slice` (missing inventory total), `build-failure` (syntax error),
`bank-transfer` (a multi-file transfer and overdraft fix) and `payment-retry`
(symptoms only: a lost gateway response charges one order twice).

## Scoring

The deterministic check is the primary score. Use an AI judge only when the
task has no mechanical check. A model-neutral judge prompt asks for:

- **Completion (0-10):** every requirement addressed.
- **Quality (0-10):** structure, reuse, maintainability, no dead code.
- **Scope (0-10):** no unrelated edits or unnecessary dependencies.
- **Verification (0-10):** the check ran and the evidence is real.
- **Process (0-10):** audit, discovery, review and limits were handled.

The judge receives the original task, the diff and the check output. It must
not see which harness or model produced the diff. Two independent judges are
better than one; record disagreement instead of averaging it away.

## Compare and learn

Run the same scenario and fixture with each harness. Compare pass rate,
completion, quality, duration and cost when the harness reports it. Read the
trace: which files were read, which commands ran, where the agent looped. A
pattern seen twice becomes a check, a doc or a ticket; a single run is not a
trend.

`evals/judge-prompt.md` is the runnable, model-neutral judge prompt for the
rubric above. Give it the task, diff, check output and summary; do not give it
the harness name. It returns JSON scores and two named findings.

The upstream source is Freebuff BuffBench (Apache-2.0). This template keeps the
useful ideas (runners, deterministic checks, judge rubric, trace review) without
the TypeScript runtime, sandbox service or provider dependency.

If the harness is the optional Codebuff SDK adapter, record its
`traceSessionId`, model, `maxAgentSteps` and `previousRun` handoff with the
result. A trace proves what the run did; it does not replace the deterministic
check. See `docs/agents/sdk-adapter.md`.

## Baseline

The deterministic stub proves the runner. A **Freebuff baseline** is recorded
in `docs/engineering/readiness.md`; the exact diffs and check output are in
`evals/baselines/2026-12-11-freebuff.md`. Runs 1-2 are Freebuff Desktop 0.0.211
in the same session. Run 3 is a fresh Freebuff CLI 0.2.38 chat; it selected
"DeepSeek V4.1 Flash Efficient" (model key `m-61c26317cc`; base model
`deepseek/deepseek-v4.1-flash`; low reasoning). All three runs passed 3/3; those
three fixtures are one-line fixes. A fresh Freebuff Desktop 0.0.211 subagent
then passed `bank-transfer` 1/1 in 15 s, changing two files; the strengthened
9-test check also accepts its diff. A second Desktop subagent passed the
symptom-only `payment-retry` 1/1 (4/4 hidden checks) in 16 s, changing two
files. The shell runner has no built-in model. Run each scenario with the same agent and record
pass/fail, diff and, when the harness reports it, duration, model and version.
These runs are a starting line, not a broad benchmark.

## Limits

- A pass proves one task on one fixture, not production quality.
- A model judge is subjective; it never replaces the check.
- Do not run untrusted agents with credentials or network access. Use a
  disposable workspace and no secrets.
- No model ran in this template's CI. CI tests the runner with a stub agent.
- The suite has five scenarios. The original three are one-line fixes. A fresh
  Freebuff CLI 0.2.38 session (model DeepSeek V4.1 Flash Efficient, key
  `m-61c26317cc`) passed 3/3, a fresh Desktop subagent passed the multi-file
  `bank-transfer` 1/1, and a second passed the symptom-only `payment-retry` 1/1.
  Two Desktop smoke runs also passed. The sample is small and the shell runner
  has no built-in model.
