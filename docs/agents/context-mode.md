# Context Mode

Context Mode is the preferred engine for large tool output. It is optional.
The template works without it.

- Upstream: <https://github.com/mksglu/context-mode>
- Pinned version: `2.2.12`
- Package sha256: `7f3bf7064f717333ebda319ed21c43dd92afdd4dd76a1777594f76858d6e84d4`
- Licence: Elastic-2.0, separate from this repository's MIT licence. No
  upstream code is vendored.
- Needs: Node 24.15 or later, with `node:sqlite`.

Entry point: `./bin/tpl context <command>`. The script is
[scripts/context-mode.sh](../../scripts/context-mode.sh).

## Commands

| Command | Effect |
| --- | --- |
| `./bin/tpl context status` | Report install, MCP, hooks, approval and readiness. Changes nothing. |
| `./bin/tpl context status --json` | The same facts as JSON. |
| `./bin/tpl context doctor` | Environment and upstream `doctor`. Changes nothing. |
| `./bin/tpl context install` | Show the download plan. No change. |
| `./bin/tpl context install --apply` | Download, verify the sha256, extract to `~/.local/share/context-mode/<version>`, write `~/.local/bin/context-mode`. |
| `./bin/tpl context setup --harness freebuff` | Show the config plan. No change. |
| `./bin/tpl context setup --harness freebuff --apply` | Merge the MCP server and hook entries into `~/.agents/`. |
| `./bin/tpl context setup --harness freebuff --apply --no-hooks` | MCP only. |
| `./bin/tpl context remove --harness freebuff --apply` | Delete only the entries this script added. |

Every command that changes something needs `--apply`. Without it, the command
prints the plan.

## Freebuff is a compatibility shim, not native support

Upstream `2.2.12` has eleven native hosts: Claude Code, Codex, Gemini, Qwen,
Copilot CLI, VS Code, Kiro, ZCode, Pi, OpenCode and OMP. Freebuff is not one
of them. The word `freebuff` does not appear in the package.

The script therefore does what a working Freebuff Desktop setup does:

```json
{
  "mcpServers": {
    "context-mode": {
      "command": "/home/<user>/.local/bin/context-mode",
      "args": ["server", "--agent", "codex"]
    }
  }
}
```

Record the two facts separately:

- `harness=freebuff` — the real host.
- `context_adapter=codex` — the shim that makes project resolution work.

Do not describe this as native Codex support and do not describe it as native
Freebuff support. Re-test after every Context Mode or Freebuff upgrade.

## Use it from the upstream repository

The template ships no copy. Get Context Mode from its own repository:
<https://github.com/mksglu/context-mode>.

- Needs Node 24.15 or later, with `node:sqlite`.
- The npm package and the command are both named `context-mode`.

```bash
npm i -g context-mode          # latest, or pin: context-mode@2.2.12
context-mode --version         # 2.2.12
```

Upstream writes the host config for the hosts on its list:

```bash
context-mode setup --agents codex    # prints a plan, then applies it
context-mode doctor --agents codex   # one PASS or one fix per check
```

Freebuff is not on that list. Point Freebuff at the server by hand in
`~/.agents/mcp.json`. This is the entry that ran on 2026-12-11:

```json
{
  "mcpServers": {
    "context-mode": {
      "command": "/bin/sh",
      "args": [
        "-c",
        "cd /path/to/repo && exec /home/<user>/.local/bin/context-mode server --agent codex"
      ],
      "env": { "HOME": "/home/<user>" }
    }
  }
}
```

Why the `sh -c` wrapper: when the host does not start the server in the
project, the server answers `NO_PROJECT`. `cd` sets the directory; `exec`
keeps one process. The wrapper pins one repository. `mcpServers` is a map
keyed by name, so two `context-mode` entries cannot exist at once. To use
another repository, change the `cd` path and restart Freebuff.

The template's own plan writes `command: <launcher>` with
`args: ["server", "--agent", "codex"]` and no `cd`. Test that shape on your
host before you rely on it. The wrapper above is the shape that ran here. If
the template's entry reports `NO_PROJECT`, use the wrapper.

Restart Freebuff after you change `~/.agents/mcp.json`. Then check the route:

| Check | Call | Expected |
| --- | --- | --- |
| Sandbox | `ctx_execute({language:"shell", code:"printf ok"})` | `ok` |
| Hook | read one file over 16 KB | the hook stops it and names `ctx_execute` |
| Install | `ctx_doctor({})` | one `PASS` or one fix per check |
| Saving | `ctx_stats({})` | the bytes kept out of the chat |

## What ran on Freebuff

On 2026-12-11, a Freebuff Desktop session loaded the server named
`context-mode` and reported these facts from `ctx_doctor` and the calls above:

- `ctx_execute` with `printf ok` returned `ok`.
- All twelve `ctx_doctor` checks passed: version 2.2.12, Node 26.13.1, host
  config, old entries, hook round trip, double-fire, MCP, project and worktree,
  `context.db`, index (158 sources, 32,211 chunks), enforcement mode
  `deny-reason`, and shell.
- A `Read` of a 21,843-byte file was stopped by the hook, which named the exact
  `ctx_execute` call instead. That is the deny rule working.
- The host identified itself as `freebuff-desktop`, with agent `codex` 1.0.0.
- The hook config that ran was `context-mode hook --agent claude-code` with an
  unanchored matcher. The template's `setup --harness freebuff` writes
  `hook --agent codex` with an anchored matcher. That shape is unproven.

This proves the MCP route, the hook round trip and the database on that
machine, with the hook config named above. It does not prove the template's own
hook command, another Freebuff version or another OS, and it does not prove
that the host keeps a hook approval after a restart. Run `ctx_doctor` again
after an upgrade.

## What setup writes

| File | Change | Ownership |
| --- | --- | --- |
| `~/.agents/mcp.json` | Adds the `context-mode` server. All other servers, keys and values stay. | Recorded in the manifest |
| `~/.agents/hooks.json` | Adds one `PreToolUse` and one `PostToolUse` group. Other hooks, matchers and order stay. | Recorded in the manifest |
| `~/.local/state/agent-engineering-template/context-mode-owned.json` | The manifest: what was added, so removal is exact. | This script |
| `~/.local/state/agent-engineering-template/backups/<stamp>/` | Timestamped copies of each file before a change. | This script |

The hook matcher is `^(Bash|Read|Grep|Edit|Write)$`. That is the reported
Freebuff set. The upstream Codex adapter matches only
`^(Bash|apply_patch|mcp__context_mode__ctx_.*)$`, so Freebuff and Codex are not
the same target. Read and Edit interception is therefore not proven by
upstream tests.

A merge is refused on invalid JSON. The file is left byte for byte. A repeat
run is a no-op when the entries already match.

## Readiness labels

`status` prints one readiness value. Each layer is separate on purpose.

| Label | Meaning |
| --- | --- |
| `fallback` | No usable binary. The reading policy and checkpoint still work. |
| `installed-only` | Binary works, MCP entry missing or different. |
| `mcp-ready` | MCP entry matches, hooks missing or different. |
| `configured` | Binary and both config files match. **Not verified.** |
| `hooks-pending-approval` | The host must approve the hooks. |
| `not-tested` | `hook_approval` and `credential_store` until the host proves them. |

`configured` means the files on disk match the plan. It does not mean the host
loaded them, ran a hook, approved it or stored the approval.

`differs` is not proof of breakage. A hand-written entry, such as the wrapper
above, does not match the plan, so `status` reports `mcp: differs` while the
route works. `configured` is only about the files the template wrote.

## What a person must still check

Two items passed on 2026-12-11 with the wrapper entry and the installed
`claude-code` hook: the tools loaded (item 1) and `ctx_execute` returned `ok`
(item 2). The hook fired, but it named `ctx_execute`, not the `ctx_search`
pointer that item 3 expects, and no approval prompt was observed in that
session (item 4). Item 5 is open.

Inside a restarted host, with the owner present:

1. The nine tools appear: `ctx_execute`, `ctx_batch`, `ctx_index`,
   `ctx_search`, `ctx_resume`, `ctx_stats`, `ctx_doctor`, `ctx_upgrade`,
   `ctx_purge`.
2. A small `ctx_execute` call returns `OK` in the right project.
3. A large read is offered with a `ctx_search` pointer instead of the full
   text, and the full text is retrievable.
4. The pre- and post-hooks run. The approval prompt appears.
5. The approval survives a restart. If it does not, the credential store is
   the cause; see below.

## Credential store on Linux and Electron

Freebuff Desktop uses Electron storage for hook approvals. Under Hyprland,
Electron may pick `basic_text`, which is not encrypted, and Freebuff then
refuses to save an approval.

`doctor` reports only what it can see: the platform and whether `secret-tool`
exists. It prints `unknown` rather than guessing. To learn the real backend,
read the application's own sanitized log or its settings.

This template does not rewrite launchers and does not start Freebuff with a
password-store flag. That repair changes a desktop entry, needs the owner's
decision and must be tested with a restart. Until then, the honest result is
`hooks-pending-approval` and MCP-only operation.

## Fallback and scope

- No Context Mode: use the reading policy, raw bounded reads, RTK for noisy
  commands and `scripts/checkpoint.sh`.
- Both RTK and Context Mode installed: let Context Mode handle the large
  output. Do not run the same command through both filters.
- Failed builds and security evidence: keep raw output. A shortened view is
  not evidence.
- Project isolation: the database is per project root. Check the project
  before an `ctx_index` or `ctx_search` that crosses a child repository.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `NO_PROJECT` from the server | The client sent no project directory. | Use the `--agent codex` shim, and start the host in the project. |
| `checksum mismatch` | Download truncated or a different release. | Check `CONTEXT_MODE_VERSION` and the sha256 in this file. |
| `status` says `differs` | The entry exists with another command. | Read the diff in `setup` output, then decide. The script will replace only its own entry name. |
| Hooks never run | Not approved, or the host reads another file. | Approve in the host, then restart. Check `status`. |
| Node too old | Below 24.15. | Upgrade Node, or stay on the fallback. |

## Verification

- `tests/context-mode.sh` runs offline with a fixture home and a fake binary.
- It proves the merge, the idempotence, the refusal on bad JSON, the scoped
  removal and the fallback status.
- It cannot prove a live host or encrypted storage. Say so in any report.
