# Hindsight: audit record and integration

Hindsight is an agent memory service. This page records how it was audited, what
the audit found, and what the template can wire today.

Checked on 2026-12-11 against `hindsightai/hindsight` and the Freebuff docs.

## Method

Every fact below came from a command or a page, not from memory.

| Step | Command or source |
| --- | --- |
| Repo facts | `gh repo view hindsightai/hindsight --json …` |
| File layout | `gh api repos/hindsightai/hindsight/git/trees/HEAD?recursive=1` |
| Readme | `gh api repos/hindsightai/hindsight/readme` |
| Coding agents | <https://hindsight.ai/oss/sdks/integrations/coding-agents> |
| MCP server | <https://hindsight.ai/oss/developer/mcp-server> |
| Package facts | `registry.npmjs.org/@vectorize-io/hindsight-coding-agents/latest` |
| Freebuff MCP | <https://docs.freebuff.page/mcp-servers> |
| Freebuff Desktop HTTP gap | CodebuffAI/freebuff issue 1540 |
| This machine | `docker`, `curl`, `~/.codex/auth.json`, `~/.agents/mcp.json` |

## Upstream findings

| Item | Fact |
| --- | --- |
| Project | `hindsightai/hindsight`, "Agent Memory That Learns" |
| Licence | MIT (readme badge); GitHub reports no SPDX file it can identify |
| Server | Docker image `images.hindsight.ai/hindsight`, API on 8888, UI on 9999 |
| Storage | Embedded Postgres in `/home/hindsight/.pg0`, or external Postgres |
| LLM | 25+ providers. `openai-codex` and `claude-code` need no API key |
| MCP | Built in, enabled by default, **Streamable HTTP only** |
| MCP URL | `http://localhost:8888/mcp/{bank_id}/` or `/mcp/` for all banks |
| Bank | Path segment, `X-Bank-Id` header, or `HINDSIGHT_MCP_BANK_ID` |
| Installer | `@vectorize-io/hindsight-coding-agents` (0.8.8) |
| Harnesses | 22 named harnesses, all wired by that installer |
| Freebuff | **Not in the list** |
| stdio bridge | Not shipped. Every bin entry is an installer or a hook |

The installer supports Claude Code, Codex CLI, opencode, Cursor CLI, Copilot
CLI, Kilo, Cline, Devin, pi, Prime Agent, Grok Build, DeepSeek Harness,
WorkBuddy, CodeBuddy and others. Freebuff is absent, so the upstream installer
cannot wire it.

## Freebuff findings

| Item | Fact |
| --- | --- |
| Config | `~/.agents/mcp.json`, shared with the CLI |
| CLI transports | stdio, Streamable HTTP, SSE |
| Desktop transports | **stdio only** |
| HTTP entry shape | `{"type": "http", "url": …, "headers": …}` |
| Desktop HTTP support | Open request in issue 1540, not shipped |

So the honest position is: an HTTP MCP entry reaches the Freebuff CLI and SDK,
and does not reach Freebuff Desktop.

## This machine

| Item | State |
| --- | --- |
| Docker | 29.10.1, daemon running |
| Hindsight image | not pulled |
| Server | started, answered health 200, stopped after the test |
| `~/.codex/auth.json` | present, so provider `openai-codex` is possible |
| `~/.agents/mcp.json` | exists, holds `super-productivity` and `context-mode` |
| npm, npx | absent. Not needed: the HTTP entry installs nothing |

## Decision

1. Do **not** vendor Hindsight and do not add a second installer. The server is
   an external service with its own release cycle.
2. Wire one HTTP MCP entry, named `hindsight`, through `./bin/tpl hindsight`.
   Dry-run is the default. Removal deletes only that entry, checked against an
   ownership manifest.
3. Do not write a stdio proxy. A proxy would be our code, not upstream's, and
   it would carry the whole MCP handshake. Wait for Desktop HTTP support, or
   use the Freebuff CLI.
4. Do not start a server automatically. A memory service holds private work;
   the user starts it, and chooses the bank.
5. Keep Context Mode separate. Context Mode compresses one session's tool
   output. Hindsight keeps facts across sessions. They do not replace each
   other, and neither is required.

## Readiness labels

`./bin/tpl hindsight status --json` reports one label.

| Label | Meaning |
| --- | --- |
| `absent` | no entry in `~/.agents/mcp.json` |
| `unreachable` | entry written, server not answering |
| `http-only` | server answering, entry matches, CLI and SDK only |
| `differs` | an entry exists, and it is not the one this template writes |
| `invalid` | the config file is not valid JSON |

`configured` is reserved for the day Freebuff Desktop loads HTTP entries. The
script does not claim it now.

## Commands

```bash
./bin/tpl hindsight status          # text report
./bin/tpl hindsight status --json   # same facts for a script
./bin/tpl hindsight doctor          # curl, docker, credentials, port
./bin/tpl hindsight serve           # local stack, foreground
./bin/tpl hindsight serve --dry-run # show the steps, start nothing
./bin/tpl hindsight setup           # dry run, shows the entry
./bin/tpl hindsight setup --apply   # writes the entry and a manifest
./bin/tpl hindsight remove --apply  # deletes only the entry it wrote
```

Start a server yourself, bound to loopback:

```bash
docker run -d --name hindsight --restart unless-stopped \
  -p 127.0.0.1:8888:8888 -e HINDSIGHT_API_LLM_API_KEY=<key> \
  -v hindsight-data:/home/hindsight/.pg0 \
  images.hindsight.ai/hindsight:latest
```

Then restart the Freebuff CLI and check `./bin/tpl hindsight status`.

## Local models, no Docker, no key

This path was installed and started on 2026-12-11. It uses Hindsight's own
`llamacpp` provider. The model and the embedder run here. The reranker is set to
`rrf`, which turns neural reranking off.

One command runs the whole stack on a machine that has the package installed.
It checks pgvector and prints the build step when that is missing:

```bash
uv tool install --python 3.12 'hindsight-api-slim[local-llm,local-onnx,embedded-db]'
./bin/tpl hindsight serve --dry-run   # show the steps, start nothing
./bin/tpl hindsight serve             # Postgres, pgvector check, model, server
./bin/tpl hindsight serve --chunks    # CPU-only: skip model extraction
```

`serve` runs in the foreground. Ctrl+C stops the server and any Postgres it
started. The steps it performs are below, for when you need them by hand.

The first start downloads a Gemma 4 E2B GGUF file (about 3.5 GB) into
`~/.hindsight/models`. Later starts are fast.

On a CPU-only machine, add `HINDSIGHT_API_RETAIN_EXTRACTION_MODE=chunks` to
skip LLM fact extraction. Writes then finish in under a second.

### Three things that break on a Linux desktop

1. **A `PORT` variable in the shell wins over `--port`.** The llama.cpp server
   child reads `PORT` as its own setting, so Hindsight polls a port that is
   never opened and gives up after 120 s. Start with `env -u PORT`.
2. **The embedded database helper fails here.** `pg0` runs a probe through
   `sh` and the bundled library clashes with the host, so startup dies with
   `undefined symbol: rl_print_keybinding`. The fix is to run the same Postgres
   directly and give Hindsight its URL:

   ```bash
   pgb=$HOME/.pg0/installation/18.7.0/bin
   $pgb/initdb -D ~/.local/share/hindsight-pg --auth=trust -U hindsight
   $pgb/pg_ctl -D ~/.local/share/hindsight-pg -l /tmp/hs-pg.log \
     -o "-p 54329 -k /tmp -c listen_addresses=127.0.0.1" start
   $pgb/createdb -h 127.0.0.1 -p 54329 -U hindsight hindsight
   ```

   ```bash
   pgb=$HOME/.pg0/installation/18.7.0/bin
   HINDSIGHT_API_DATABASE_URL=postgresql://hindsight@127.0.0.1:54329/hindsight \
     env -u PORT hindsight-api --host 127.0.0.1 --port 8888
   ```
3. **That Postgres has no `vector` extension.** Build it from source against
   the same install:

   ```bash
   git clone --depth 1 https://github.com/pgvector/pgvector.git /tmp/pgvector-src
   make -C /tmp/pgvector-src PG_CONFIG=$HOME/.pg0/installation/18.7.0/bin/pg_config install
   $pgb/psql -h 127.0.0.1 -p 54329 -U hindsight -d hindsight -c 'CREATE EXTENSION vector;'
   ```

   Use the pgvector default branch, not v0.8.0: that tag does not compile
   against PostgreSQL 18.

### What was verified

Run on 2026-12-11, with the bank `smoke`, on loopback.

| Step | Result |
| --- | --- |
| Server start with the local model | `health` returned 200 |
| Model download and load | 3.5 GB GGUF, loaded on CPU |
| REST retain | `{"success": true, "items_count": 1}` |
| REST recall | returned the stored sentence, semantic score 0.84 |
| MCP handshake | `initialize` returned `hindsight-mcp-server` 1.3.2 |
| MCP tools | 37 tools, from `retain` and `recall` to `get_page_tree` |
| MCP tool call | `recall` returned the stored sentence |

The recall route is `POST /v1/default/banks/{bank}/memories/recall`.
`/banks/{bank}/recall` answers `Not Found`.

### The write path and the model

The retain above ran with `HINDSIGHT_API_RETAIN_EXTRACTION_MODE=chunks`. That
mode stores the text and skips the LLM, so the write finishes in under a second
and the embedder does the work.

The default mode, `concise`, sends every chunk through the local model to
extract facts. On this CPU-only machine that call ran past two minutes for one
sentence, and each attempt was cut short by a host restart. Fact extraction
through the local model is therefore **not proven** here. A host with a GPU, or
a smaller model, may finish where this one did not.

So: the server, the database, the embedder, the MCP surface and the memory
round trip work. The extraction question is open.

## Re-run the audit

Run the commands in the method table again. If the harness list gains
`freebuff`, delete this shim and use the upstream installer. If Freebuff
Desktop ships HTTP MCP support, raise the readiness label to `configured` and
say so in `docs/agents/upstream-capabilities.md`.
