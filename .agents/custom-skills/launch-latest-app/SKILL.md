---
name: launch-latest-app
description: "Launch the application built from the current session's changes, replacing a stale instance."
---

# Launch latest app

## When to use

The user says open, launch, run, show me the app, let me test it, or open the
latest version.

## Inputs

`RUN_CMD` and `BUILD_CMD` in `config/project.env`.

## Prerequisites

The canonical checkout is current; no other build is running.

## Procedure

1. Run `./bin/tpl open`: warm build, then `scripts/launch.sh`.
2. If an old instance is running, stop only that process, identified by its
   command line, not by name patterns that could match other programs.
3. Confirm the new process is alive and read its log for startup errors.
4. Report the command, PID, log path and result.

## Verification

The process stays up for at least two seconds and its log has no fatal error.

## Failure handling

If no display is available, give the exact command and state that it was not
run. If the build fails, fix it; never launch the previous build.

## Safety

Do not kill unrelated processes. Do not rebuild from clean. Do not discard
uncommitted work to launch.
