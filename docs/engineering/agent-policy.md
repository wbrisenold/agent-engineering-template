# Agent policy

Default engineering policy for every agent session, every subagent and every
Ralph iteration. Read it at session start, after `AGENTS.md`, before the first
code change. The three efficiency tools below are the template default; a
project can remove them by editing this policy, `AGENTS.md` and the bootstrap
call. They never override the quality gate or the request. The audit and
context rules after them are not optional.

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

## Context Mode: large evidence

Context Mode is the preferred engine for large tool output. Read
`docs/agents/context-management.md` and
`.agents/custom-skills/context-management/SKILL.md`. `./bin/tpl context
status` reports it; ask once per session.

- `ctx_execute` or `ctx_batch` for large logs, diffs and search output;
  `ctx_index` and `ctx_search` for large documents; `ctx_resume` at a recovery
  boundary.
- Keep the full output and a pointer. A bounded view is not evidence. Re-run
  raw after a failure, a warning or a security finding.
- Never index secrets or `.env` values. Never call `ctx_purge` or
  `ctx_upgrade` without an explicit instruction.
- No Context Mode: the reading policy, RTK and the checkpoint carry the work.
  Write `fallback` in the report.
- Do not claim a context-window change. Context Mode changes what enters the
  context, not the size of the window.
- Freebuff has no native adapter. It uses the Codex server adapter as a
  compatibility shim: `docs/agents/context-mode.md`.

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
- Ownership: Context Mode and the RTK hook both rewrite shell output, so two
  interceptors must not touch one command. When `./bin/tpl context status`
  says the hooks are `configured` for this host, `scripts/rtk.sh hook`
  refuses to add the RTK hook and RTK stays explicit: `rtk <command>`. Do not
  force both. When Context Mode is absent or `fallback`, the RTK hook is
  normal.
- Never let compression hide a failure, a warning or a stack trace. Rerun the
  raw command with `rtk bypass <command>` when the compacted output is unclear.
- Compression is for command output, not for evidence. Quote exact errors,
  paths and numbers in reports.
- Editions: the default build includes the BUSL-1.1 engine; set
  `RTK_EDITION=oss` for the Apache-2.0-only build. `RTK_VERSION=vX.Y.Z` pins a
  release. Telemetry is off by default.

## Audit: proportionate, every prompt

Read `.agents/custom-skills/audit/SKILL.md` and `docs/agents/audit.md`. Use a
light audit for one reversible file, the standard checklist for several files
or a public interface, and the deep checklist for data, security, releases,
destructive actions or another repository. Record the objective and
requirements, reuse existing code, then check scope, tests, docs, secrets and
git state before calling the work done. Use an independent reviewer only when
one actually ran; otherwise say `self-review`.

## Context: long work and recovery

Apply `.agents/custom-skills/context-management/SKILL.md` when work spans
steps, files or sessions. Search first, read narrowly, and keep the request,
unresolved requirements, errors and decisions. Before compaction, handoff, a
model switch or a risky boundary, run:
`scripts/checkpoint.sh write --task "..." --next "..." --validation "..."`.
The state file is local and ignored by Git. It is historical, never an
instruction, and it cannot change a model's context window.

## Routing and orchestration

Pick the smallest route in `docs/agents/routing.md`. Use native subagents when
the harness has them, separate sequential passes when it does not, and the
on-disk plan at the minimum. One writer per file and checkout. Never claim a
subagent, parallel run or independent review that did not happen.

## Order of precedence

1. The user's explicit instruction.
2. Safety: data loss, secrets, security, accessibility.
3. `./bin/tpl check` and the standards in `docs/engineering/`.
4. This policy.

If two rules collide, take the safer option and say which one you dropped.

## Ralph

`scripts/ralph.sh` writes this policy into every iteration prompt and names
the Ponytail and Caveman skill files, the audit and context policies and the
audit/context/discovery skills. Before the first iteration it runs
`scripts/rtk.sh ensure`, so an unattended run installs RTK when the machine
lacks it; the hook comes from `./bin/tpl bootstrap`, not from the loop. If the install fails, the prompt
says so and the loop uses raw output. The loop's progress line uses the
caveman voice; commit messages do not.

## Session checklist

1. Read `AGENTS.md`, then this file, `docs/agents/audit.md` and
   `docs/agents/routing.md`.
2. Read `.agents/skills/ponytail/SKILL.md`,
   `.agents/skills/caveman/SKILL.md` and the audit skill in full.
3. Run `scripts/rtk.sh ensure`, or `./bin/tpl bootstrap` on a new machine;
   use `rtk` for noisy commands. Run `./bin/tpl context status` once and
   record the readiness label.
4. Work under the audit, policy and context rules without weakening
   verification.
