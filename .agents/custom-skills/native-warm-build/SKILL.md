---
name: native-warm-build
description: "Build the project incrementally with warm caches, and decide when a clean build is genuinely required."
---

# Native warm build

## When to use

Before running, testing or shipping a change, and whenever the user asks for a
build. Not for a first-time environment setup (`environment-audit`).

## Inputs

The project's `config/project.env`, the current branch, and the last build
result.

## Prerequisites

`./bin/tpl doctor` reports the required tools present and disk above 2 GB.

## Procedure

1. Run `./bin/tpl build`. It reuses dependency and compiler caches.
2. If it fails, read the first error. Fix the cause; rebuild warm.
3. Only if a correct fix still fails, suspect a stale cache. Name it, then run
   `./bin/tpl build-clean` and rebuild.
4. Report the command, the result and the cache state you used.

## Verification

The build exits 0 and `./bin/tpl check` passes.

## Failure handling

A toolchain mismatch needs a toolchain update, not a cache wipe. A missing
dependency needs the project's documented install step. Say what you tried.

## Safety

Never delete `target/`, `node_modules/`, `.venv/` or other dependency state to
"make it work". Never run a clean build as a first resort.
