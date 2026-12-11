# 0004: Hindsight is an optional memory service, not a template dependency

Date: 2026-12-11

## Context

Hindsight is a strong local-first memory service: MIT licence, a docker image,
an embedded database, 25+ model providers. It goes deep on one job the template
does not do: remembering facts across sessions.

It also brings three problems. Its MCP endpoint is Streamable HTTP only.
Freebuff Desktop loads stdio entries only. Its server needs a model key or an
existing subscription. And its own installer wires 22 harnesses, none of them
Freebuff.

## Decision

Treat Hindsight as an external service that a project may opt into, the same way
the template treats a database.

1. One entry point, `./bin/tpl hindsight`, with `status`, `doctor`, `setup` and
   `remove`. Dry-run is the default.
2. `setup` writes one entry, named `hindsight`, into `~/.agents/mcp.json`, and
   records it in an ownership manifest. `remove` deletes only that entry.
3. No vendored code, no stdio proxy, no automatic server start, no image pull.
4. The readiness label stops at `http-only` until Freebuff Desktop accepts an
   HTTP entry. The docs say so in plain words.
5. Context Mode keeps its job: compressing one session's tool output. Hindsight
   keeps facts across sessions. The template works with neither.

## Consequences

- The CLI and SDK get memory tools today. Desktop users wait, or use the CLI.
- The user runs one local install command and needs no key, or runs one docker
  command and supplies a key. The template holds neither.
- If upstream adds Freebuff to its installer, this shim shrinks to a pointer.
- `docs/agents/hindsight.md` carries the audit record and the re-run steps, so
  the next person can check the facts instead of trusting this page.
