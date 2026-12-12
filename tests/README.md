# Tests

Project tests live here, named for the behaviour they protect. Keep fixtures
small; never add secrets or personal data.

`smoke-build.sh` is the template's own end-to-end test: it copies the
repository to a temporary directory, adds a small C program, and drives
`build`, `open`, `test`, `clean` and `build-release` through `bin/tpl`. Check
C17 runs it on every `./bin/tpl check`. It needs a C compiler and prints
`skip` without one.

`checkpoint.sh` tests the context checkpoint: write, show, structure check,
stale-HEAD warning and rejection of a missing task, a multiline value and an
unknown command. Check C30 runs it.

`context-mode.sh` tests the Context Mode entry point offline: a fixture home,
a fake binary, a merge that keeps unrelated servers and hooks, idempotence,
refusal of invalid JSON, scoped removal and the fallback status. Check C39 runs
it. The RTK ownership rule has its own fixture in check C40.

`pilot-drift.sh` checks that the Pilot phase line, the canonical start point and
the three start docs agree. It also proves a missing phase, extra phase, trigger
or link fails. Check C61 runs it.

`session-hook.sh` tests the opt-in session-start installer offline: it adds
the bounded hook, preserves foreign hooks, is idempotent, removes only its own
entry, and returns 0 when the status command fails or is slow. Check C60 runs
it. `skill-hooks.sh` tests the optional skill-hook installer offline: Claude,
Codex and Freebuff configs, preservation of unrelated and Context Mode hooks,
idempotence, scoped removal, refusal of invalid JSON and the missing-Node
fail-open path. Check C59 runs it. It does not need Node or the hook runtime.

Template checks do not live here: they are `scripts/validate.sh`, run by
`./bin/tpl check` and CI.
