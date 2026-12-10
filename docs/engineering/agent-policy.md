# Agent policy

Default engineering policy for every agent session, every subagent and every
Ralph iteration. Read it at session start, after `AGENTS.md`, before the first
code change. The three tools below are always on unless the user turns one
off; they never override the quality gate or the request.

## Ponytail: the smallest complete change

Read `.agents/skills/ponytail/SKILL.md` in full (MIT,
<https://github.com/DietrichGebert/ponytail>, pinned in `skills-lock.json`).
Before writing, read the code the change touches. Then take the first option
that fully works:

1. Does it need to exist?
2. Is it already in this codebase?
3. Does the standard library or platform do it?
4. Does an installed dependency do it?
5. Can it be one line a reader understands?
6. Otherwise, the minimum code that works.

Finish every caller, test and fixture the change reaches. Never cut input
validation, error handling that prevents data loss, security, accessibility or
anything the user asked for. Non-trivial logic leaves one small test. A
deliberate limit gets a `shortcut: <limit>, <when to upgrade>` comment.

Default level `full`. `lite` and `ultra` apply when the user names them. Stop
only on "stop ponytail" or "normal mode". Report what you skipped and what
risk remains, in one or two lines.

## Caveman: terse, exact reporting

Read `.agents/skills/caveman/SKILL.md` in full (Apache-2.0,
<https://github.com/JuliusBrussee/caveman>, pinned in `skills-lock.json`).
Every reply, progress line and handoff uses the caveman voice at default
intensity: answer first, no ceremony, one idea per sentence, articles optional.
Keep every fact. Never drop `not`, `never`, `no`, `only` or `except`, and never
change code, commands, paths, numbers, units, API names or error strings.

Commit messages, code comments and `docs/` follow their own standards, not the
caveman voice. Stop on "stop caveman" or "normal mode". If the user needs a
full explanation, give it: correctness outranks brevity.

## RTK: compact command output

RTK is an optional CLI proxy that compresses command output before the agent
reads it (Apache-2.0 core, BUSL-1.1 engine, <https://github.com/rtk-ai/rtk>).
It passes exit codes through and falls back to raw output when a filter fails.
It is not required to use this template and is not vendored here.

- Detect once per session: `command -v rtk`.
- Present: route noisy verification commands through it, either with the
  harness hook (`rtk init -g`, `rtk init -g --codex`, `--gemini`, `--copilot`,
  `--agent <name>`) or by prefixing a command: `rtk git diff`, `rtk cargo
  test`, `rtk pytest`. `rtk gain` reports savings; `rtk session` reports
  adoption.
- Absent: say it once ("rtk not installed; raw output"), then run the raw
  command. Never install a binary, hook or pipeline without the user's
  agreement; installation changes their machine.
- Never let compression hide a failure, a warning or a stack trace. Rerun the
  raw command with `rtk bypass <command>` when the compacted output is unclear.
- Compression is for command output, not for evidence. Quote exact errors,
  paths and numbers in reports.

Install, if the user agrees: `brew install rtk`, `winget install rtk-ai.rtk`,
or the install script on the project page, then `rtk init -g`. The full build
includes the BUSL-1.1 engine; `RTK_EDITION=oss` installs the Apache-2.0 build.
Telemetry is off by default.

## Order of precedence

1. The user's explicit instruction.
2. Safety: data loss, secrets, security, accessibility.
3. `./bin/tpl check` and the standards in `docs/engineering/`.
4. This policy.

If two rules collide, take the safer option and say which one you dropped.

## Ralph

`scripts/ralph.sh` writes this policy into every iteration prompt and names
the Ponytail and Caveman skill files. An unattended loop must not install RTK
or change harness configuration. When RTK is present it may prefix its own
verification commands; when absent it runs them raw. The loop's progress line
uses the caveman voice; commit messages do not.

## Session checklist

1. Read `AGENTS.md`, then this file.
2. Read `.agents/skills/ponytail/SKILL.md` and
   `.agents/skills/caveman/SKILL.md` in full.
3. Run `command -v rtk`; note the result.
4. Work under all three without weakening verification.
