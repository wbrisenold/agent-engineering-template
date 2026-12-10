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

RTK is a CLI proxy that compresses command output before the agent reads it
(Apache-2.0 core, BUSL-1.1 engine, <https://github.com/rtk-ai/rtk>). It passes
exit codes through and falls back to raw output when a filter fails. It is not
vendored here; this template installs it when it is missing.

- Install at session start: run `scripts/rtk.sh ensure` before the first
  verification command. The script uses `brew install rtk` or
  `winget install rtk-ai.rtk` when available, otherwise the official installer
  into `$HOME/.local/bin`. The official installer verifies the SHA-256
  checksum and archive paths. The script then checks that `rtk gain` works,
  prints the binary path and `RTK_DIR`, and warns when that directory is not
  on `PATH`.
- Usable in this session: if `RTK_DIR` is not on `PATH`, run
  `export PATH="$RTK_DIR:$PATH"` or call the printed full path. An install
  that the session cannot call is not finished.
- If another program named `rtk` is on PATH, the script refuses to replace it
  and exits 3. Do not force the install; report it.
- If the install fails (offline, no curl), say so once, run raw commands and
  continue. Installation is best effort; it never blocks the task.
- Use it: prefix noisy commands (`rtk git diff`, `rtk cargo test`, `rtk pytest`).
- Hook: `scripts/rtk.sh hook` installs the harness hook for the detected harness
  (`claude`, `codex`, `gemini`, `copilot`, `opencode`, `cursor`), or pass one.
  Detection looks for `~/.claude`, then `~/.codex`, `~/.gemini`, then
  `~/.config/opencode`; pass a name when you use more than one.
  `./bin/tpl bootstrap` does this after the install. The harness must restart
  before the hook rewrites commands; until then, use the prefix. Codex may ask
  you to trust the hook in `/hooks`; the others patch without a prompt.
  `./bin/tpl doctor` reports the hook state. Without a hook, nothing breaks.
  `rtk gain` reports savings.
- Never let compression hide a failure, a warning or a stack trace. Rerun the
  raw command with `rtk bypass <command>` when the compacted output is unclear.
- Compression is for command output, not for evidence. Quote exact errors,
  paths and numbers in reports.
- Editions: the default build includes the BUSL-1.1 engine; set
  `RTK_EDITION=oss` for the Apache-2.0-only build. `RTK_VERSION=vX.Y.Z` pins a
  release. Telemetry is off by default.

## Order of precedence

1. The user's explicit instruction.
2. Safety: data loss, secrets, security, accessibility.
3. `./bin/tpl check` and the standards in `docs/engineering/`.
4. This policy.

If two rules collide, take the safer option and say which one you dropped.

## Ralph

`scripts/ralph.sh` writes this policy into every iteration prompt and names
the Ponytail and Caveman skill files. Before the first iteration it runs
`scripts/rtk.sh ensure`, so an unattended run installs RTK when the machine
lacks it; the hook comes from `./bin/tpl bootstrap`, not from the loop. If the install fails, the prompt
says so and the loop uses raw output. The loop's progress line uses the
caveman voice; commit messages do not.

## Session checklist

1. Read `AGENTS.md`, then this file.
2. Read `.agents/skills/ponytail/SKILL.md` and
   `.agents/skills/caveman/SKILL.md` in full.
3. Run `scripts/rtk.sh ensure`, or `./bin/tpl bootstrap` on a new machine;
   use `rtk` for noisy commands.
4. Work under all three without weakening verification.
