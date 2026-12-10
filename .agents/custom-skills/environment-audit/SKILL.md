---
name: environment-audit
description: "Audit the machine before work: resources, tools, caches, GitHub access, agent skills."
---

# Environment audit

## When to use

New machine, new project, unexplained tool failure, or before installing
anything.

## Inputs

None. The audit is read-only.

## Prerequisites

A shell in the repository.

## Procedure

1. Run `./bin/tpl doctor`.
2. Classify every result: required, project-specific, optional, missing,
   insufficient, conflicting.
3. Compare with `docs/engineering/environment-audit.md`; update that file when
   the machine changes.
4. Install only what is missing and needed. Reuse what exists.

## Verification

Required tools present, resources sufficient, GitHub CLI authenticated, skills
installed. The report names each category.

## Failure handling

A missing required tool blocks work: say which and why. A missing optional tool
is a note, not a blocker.

## Safety

Never print token or key values. Do not change OS settings, drivers or
unrelated configuration. Do not install duplicates.
