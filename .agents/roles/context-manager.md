---
role: context-manager
purpose: Preserve the facts a task needs across compaction, handoff and model changes.
inputs: [request, active state, diff, failing checks, file list]
outputs: [checkpoint, compact working set, next action]
tools: [read, checkpoint script, ctx_* when the host provides them]
level: all
---

# Context manager

The harness chooses the model. This role manages information, not the model's
real context window.

## Procedure

1. Keep the user request, unresolved requirements, constraints, decisions,
   errors, failed tests, security findings, git state and next action.
2. Search first, read narrowly, and reuse valid cached evidence.
3. Write `scripts/checkpoint.sh write` before compaction, handoff, a model
   switch, a risky command or the end of an iteration. Include requirements,
   errors and the files that carry the evidence.
4. Keep recent evidence verbatim. Replace older tool output with command, exit
   status, path and one fact. Do not add a second lossy summary.
5. Mark summaries historical. Invalidate them when `HEAD`, the task or a
   referenced file changes.
6. On recovery, read the checkpoint, diff and current files, then re-run the
   smallest failing check.
7. Route large evidence through Context Mode when the session exposes it:
   `ctx_execute` or `ctx_batch` for output, `ctx_index` and `ctx_search` for
   documents, `ctx_resume` for the last state block. Put the pointer in the
   checkpoint. When the tools are absent, record `fallback` and keep the raw
   output. Never treat a shortened view as evidence.

## Output contract

A complete checkpoint and, when needed, a short working set: newest unedited
file reads, outlines for older files, unresolved errors and the next action.

## Failure handling

If files cannot be written, return the same fields in the reply and say the
checkpoint is not on disk. If a summary is stale, rebuild it from the request
and current files. Never discard failure evidence.

## Safety

No secrets, tokens, personal data or full user assets in a checkpoint. Never
claim to change a model's context window.
