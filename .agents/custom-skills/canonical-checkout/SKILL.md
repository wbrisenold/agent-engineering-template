---
name: canonical-checkout
description: "Find or create the one local checkout of a repository and record it in the registry."
---

# Canonical checkout

## When to use

Before cloning anything, or when two copies of a repository are suspected.

## Inputs

Repository URL, or a path to audit.

## Prerequisites

`git`; `gh` for remote confirmation.

## Procedure

1. Search for existing checkouts: `find ~ -maxdepth 4 -name .git -type d`.
2. For each candidate, read `git remote -v` and `git status --short`.
3. Reuse the correct clean or intentionally dirty checkout.
4. Clone only when none exists, into the documented root.
5. Record purpose, remote and absolute path in
   `docs/engineering/repositories.md`.
6. Remove temporary worktrees when their work is committed.

## Verification

`gh repo view` from the directory prints the expected repository, and the
registry has exactly one row for it.

## Failure handling

A checkout with uncommitted work is never deleted. A duplicate with work is
reported to the user, not merged by force.

## Safety

No `git clean`, no `reset --hard`, no worktree pruning without inspection.
