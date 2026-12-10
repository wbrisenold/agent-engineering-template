---
name: repo-cleanup
description: "Report and reclaim repository space without touching warm caches, dependencies or user work."
---

# Repo cleanup

## When to use

Disk pressure, before archiving a repository, or after a long build session.

## Inputs

Repository path; an optional named target to remove.

## Prerequisites

Git status inspected; no build or download running.

## Procedure

1. `./bin/tpl clean` for ignored build output.
2. `scripts/cleanup.sh --report` for candidates and protected paths.
3. If RepoClean is available, `repoclean --path . --report --findings` and read
   its findings; apply nothing by default.
4. Remove a specific candidate only with `scripts/cleanup.sh --apply <path>`,
   after confirming it is ignored by Git.
5. Record reclaimed space.

## Verification

`git status` unchanged; build still warm for protected caches; reclaim measured.

## Failure handling

If a path is tracked, stop: it is source, not junk. Restore anything removed by
mistake from Git.

## Safety

Never sweep the home directory. Never delete dependencies, lockfiles, skills,
docs or uncommitted work.
