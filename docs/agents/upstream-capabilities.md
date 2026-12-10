# Upstream capability inventory: Freebuff

This upgrade adapts engineering behaviour from Freebuff's agents. No upstream
TypeScript, model configuration or runtime is copied or executed.

- Upstream: <https://github.com/CodebuffAI/freebuff/tree/5a66e51fde20223f0e9192326a0711ac7d1688e0/agents>
- Commit inspected: `5a66e51fde20223f0e9192326a0711ac7d1688e0`
- Date: 2026-12-10
- Files under `agents/`: 120
- Licence: Apache-2.0. The licence and attribution are recorded in
  `THIRD_PARTY_NOTICES.md`.

## Method

1. Listed every file under `agents/` with the Git tree API.
2. Read the core prompts and implementations: `base3`, `base3-fast`,
   `base2/base2`, `context-pruner`, `lean-context`, `basher`,
   `file-explorer/*`, `reviewer`, `thinker`, `researcher/*`, `librarian` and
   `browser-use`.
3. Read the context-pruner test and the core discovery prompts.
4. Grouped the model-specific variants by capability. They differ in model
   identifiers and provider settings, not engineering behaviour, so they are
   excluded as duplicates.
5. Added only portable Markdown and deterministic shell. No dependency on
   Freebuff, Bun, TypeScript or a model provider.

## Inventory

| Upstream | Purpose | Decision | Our capability |
| --- | --- | --- | --- |
| `base3`, `base3-fast`, `base2/*`, `base-chat` | Single-loop coding agent, tool batching, context budget, delegation | Adapted | `orchestration` skill; audit and routing docs |
| `projects-subagent`, `tmux-cli` | Delegate project and terminal tasks | Consolidated | Routing and orchestration; no custom runtime |
| `context-pruner`, `lean-context`, tests | Condense history; preserve request, todos, errors | Adapted | `context-management` skill and `scripts/checkpoint.sh` |
| `file-explorer/file-picker`, `file-lister`, `directory-lister`, `code-searcher`, `glob-matcher` | Deterministic discovery: fuzzy file pick, list, search, glob | Adapted | `codebase-discovery` skill |
| `reviewer/*` | Critical review of recent changes with no tools | Adapted | Existing `code-review` skill plus audit review rules |
| `thinker/*` | Deep reasoning with no tools | Adapted | Audit deep tier and planning guidance; no separate runtime |
| `basher` | Shell command with timeout, exit status and raw-output passthrough under ~2k chars | Adapted | Audit/context command rules; RTK integration |
| `researcher/researcher-web`, `researcher-docs` | Web and documentation research with citations | Consolidated | Existing `/research` skill; source links and uncertainty rules |
| `librarian/*` | Shallow-clone and inspect an external repository | Deferred | Remote-first research; clone only when the user asks |
| `browser-use/*` | Chrome DevTools browser automation | Deferred | Optional; no browser dependency in the template |
| `types/*`, `constants.ts`, `package.json` | Runtime types, model IDs and dependencies | Excluded | Not applicable to a portable template |
| ~70 model-specific `base2`, `base3`, `base3-fast`, `reviewer` and `thinker` variants | Provider/model tuning | Excluded | One capability per behaviour; provider chosen by the harness |
| `__tests__`, `e2e` | Upstream runtime tests | Excluded | Replaced by portable gate checks and `tests/checkpoint.sh` |

## Adopted behaviour

- A proportionate pre-, continuous and post-execution audit.
- Context pruning that preserves the request, unresolved work, errors and
  decisions, and that never claims to alter a model's window.
- Search first, read narrowly, and prefer deterministic tools over model calls.
- Review that checks the original request, missing requirements, dead code,
  unnecessary complexity and style, with no write access.
- Command execution that preserves exit status and raw failure evidence, and
  does not spend a model call to shorten short output. The audit doc records
  the working-directory, timeout and raw-evidence rules.
- Review checks for missing requirements, dead code, reuse, scope and style;
  `docs/agents/audit.md` §Review pass carries them.
- Terminal, research and external-repository rules that prefer primary
  sources, citation and read-only access.
- Task routing by request type, with native, portable and minimum levels.

## Excluded or deferred

- **Runtime agents and orchestration code.** They depend on Freebuff's
  TypeScript runtime, `spawn_agents` and model routing. This template stays
  Markdown plus shell.
- **Model-specific definitions.** Equivalent agents were consolidated. The
  harness picks the model; the repository does not pin one.
- **Browser automation.** Valuable for web projects, but a mandatory browser,
  Chrome DevTools MCP or network service would break the local-first rule.
  Treat it as an optional harness capability.
- **Librarian clone flow.** Useful for external code, but cloning into `/tmp`
  by default adds disk and licence risk. Research inspects remote sources
  first; clone only with a reason.
- **Upstream tests.** They test upstream code we did not import. Our tests
  cover the portable scripts and prompt contract instead.

## Security review

The upstream code was read, not executed. The inventory rejected anything that
required arbitrary dynamic code, MCP configuration, environment secrets,
telemetry, network calls or filesystem permission beyond this repository.
New scripts use only `git`, `printf`, `sed`, `mktemp` and standard shell. They
make no network calls and write only `docs/automation/state.md`, which Git
ignores.

## Attribution

Freebuff is Apache-2.0, Copyright CodebuffAI. This repository adapts ideas and
workflow patterns, not source code. No upstream source code is copied. The upstream commit and links are recorded
here and in `THIRD_PARTY_NOTICES.md`.
