# Retro: wiring Hindsight into the template

Date: 2026-12-11
Scope: the Hindsight audit, the `./bin/tpl hindsight` entry point, and the
first live run on a Linux desktop.

This retro looks at the **environment**, not the code alone. The question is
what would have made this session shorter and safer if the next person repeats
it on a new repo and a new machine.

## What cost the most time

| Cost | Cause | Fix that landed |
| --- | --- | --- |
| Three failed server starts | `PORT=0` in the shell overrode llama.cpp's port; the pg0 helper clashed with a host library; the database had no `vector` extension | `./bin/tpl hindsight serve` performs all three steps, with `--dry-run` |
| Repeated manual restarts | The host restarted mid-run, and each restart killed the server | The smoke test ran detached, wrote results to files, and was polled |
| One false readiness label | `status` never compared the live entry to the written one | New `differs` and `invalid` labels |

## Sources

- Server log: `/tmp/hs-api.log`; Postgres log `/tmp/hs-pg.log`; smoke test
  transcript `/tmp/hs-test.log`, result bodies `/tmp/hs-retain.json` and
  `/tmp/hs-recall.json`.
- Failure evidence kept in the record: the pg0 probe error, the missing
  `vector` extension, the wrong recall route (`Not Found`), and the 120 s
  llama.cpp readiness timeout.
- Code and docs: commit `d050f6e` and `docs/agents/hindsight.md`.

## Candidates, by severity

1. **Information access (fixed).** The recovery steps lived in prose. A new
   machine would repeat the three failures. They are now one command, with a
   dry-run that starts nothing and a gate check that the plan prints the
   expected tools.
2. **Automated checks (partly fixed).** CI caught a shellcheck error the local
   gate cannot, because shellcheck is not installed here. The gate cannot fix
   that. What it can do is stop a script from claiming states it cannot
   produce: C45 now accepts only the five labels the code emits.
3. **Coding standards (fixed).** The first `setup` could overwrite a user's own
   `hindsight` entry and then delete it. That is a data-loss bug, so it got a
   test, not a rule: refusal without `--force`, and seven new fixtures cover
   the failure modes around it.
4. **Navigation (fixed).** `docs/getting-started.md` did not mention agent
   memory at all. It now has a short optional section that points at the
   details, so a new user finds the feature without reading the README twice.
5. **No-ops (none found).** The docs repeat the manual steps after the `serve`
   command on purpose: the command can fail, and the steps are the fallback.

## What stays open

- **Model extraction is unproven on CPU.** `chunks` mode stores text without
  the model. `concise` mode ran past two minutes for one sentence. Recorded in
  `docs/agents/hindsight.md`; do not claim it works.
- **Freebuff Desktop cannot load the entry.** It reads stdio only. The label
  stops at `http-only`. Re-check when Desktop ships HTTP support.
- **No local lint.** `shellcheck` and `actionlint` run only in CI.
- **The entry is written per repo.** `setup` is not run globally on purpose:
  the bank name is derived from the repo directory.

## What to try next time

Run the smoke test detached from the first minute, and write its result to a
file. A long model call on a shared machine is not a reliable foreground step.
