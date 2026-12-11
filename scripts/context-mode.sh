#!/usr/bin/env bash
# Context Mode for one host at a time: locate, install, merge config, report.
# Dry-run is the default; a change needs --apply. No sudo, no autostart.
#
# Freebuff has no native Context Mode adapter. This script writes the two
# entries that ran there, and records the split:
#   harness=freebuff  hook_adapter=claude-code  server_adapter=codex
set -uo pipefail

version_default=2.2.12
sha256_default=7f3bf7064f717333ebda319ed21c43dd92afdd4dd76a1777594f76858d6e84d4

home=${HOME:?HOME must be set}
version=${CONTEXT_MODE_VERSION:-$version_default}
want_sha=${CONTEXT_MODE_SHA256:-$sha256_default}
url=${CONTEXT_MODE_URL:-https://github.com/mksglu/context-mode/releases/download/v$version/context-mode.tar.gz}
install_root=${CONTEXT_MODE_HOME:-$home/.local/share/context-mode}
bin_dir=${CONTEXT_MODE_BIN_DIR:-$home/.local/bin}
launcher=$bin_dir/context-mode
agents_dir=${CONTEXT_MODE_AGENTS_DIR:-$home/.agents}
state_dir=${CONTEXT_MODE_STATE_DIR:-${XDG_STATE_HOME:-$home/.local/state}/agent-engineering-template}
manifest=$state_dir/context-mode-owned.json
hook_adapter=claude-code
server_adapter=codex
hook_matcher='Bash|Read|Grep|Edit|Write'
project_dir=${CONTEXT_MODE_PROJECT_DIR:-}
if [ -z "$project_dir" ]; then
  project_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
fi
stamp=$(date -u +%Y%m%dT%H%M%SZ)

say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf '%s\n' "$*" >&2; exit "${2:-1}"; }

usage() {
  cat <<'TXT'
usage: context-mode.sh <command> [options]

  status   [--harness H] [--json]   report install, MCP, hooks, readiness
  doctor   [--harness H]            diagnose; changes nothing
  install  [--apply]                install the pinned release into ~/.local
  setup    [--harness H] [--apply] [--no-hooks] [--hooks] [--force]
                                    merge the MCP server and hook entries
  remove   [--harness H] [--apply]  delete only entries this script added

  -h, --help                        this text

Harness: freebuff (compatibility shim: hooks use the Claude Code adapter, the
MCP server uses the Codex adapter), or one of
claude-code, codex, gemini, qwen, copilot-cli, vscode, kiro, zcode, pi,
opencode, omp (these use the upstream installer; this script changes nothing).

Environment: CONTEXT_MODE_BIN, CONTEXT_MODE_HOME, CONTEXT_MODE_BIN_DIR,
CONTEXT_MODE_AGENTS_DIR, CONTEXT_MODE_STATE_DIR, CONTEXT_MODE_VERSION,
CONTEXT_MODE_PROJECT_DIR.

Exit codes: 0 ok, 1 failure, 2 usage, 3 blocked (missing binary or host).
TXT
}

# ----------------------------------------------------------------- harness

upstream_hosts="claude-code codex gemini qwen copilot-cli vscode kiro zcode pi opencode omp"

known_host() {
  case "$1" in
    freebuff|unknown) return 0 ;;
  esac
  for h in $upstream_hosts; do [ "$h" = "$1" ] && return 0; done
  return 1
}

# Prints "<harness> <source>".
resolve_harness() {
  local explicit=${1:-} value
  if [ -n "$explicit" ]; then printf '%s explicit\n' "$explicit"; return 0; fi
  value=${CONTEXT_MODE_HARNESS:-${AGENT_HARNESS:-}}
  if [ -n "$value" ]; then printf '%s env\n' "$value"; return 0; fi
  if [ -n "${FREEBUFF_BUN:-}" ] || [ -n "${FREEBUFF_SESSION:-}" ] || [ -n "${CODEBUFF_API_KEY:-}" ]; then
    printf 'freebuff env\n'; return 0
  fi
  if [ -n "${CLAUDE_CODE_ENTRYPOINT:-}" ] || [ -n "${CLAUDE_PROJECT_DIR:-}" ]; then
    printf 'claude-code env\n'; return 0
  fi
  if [ -d "$agents_dir" ]; then printf 'freebuff config-dir\n'; return 0; fi
  printf 'unknown none\n'
}

candidates() {
  local found=0
  for d in "$home/.agents" "$home/.claude" "$home/.codex" "$home/.gemini" "$home/.config/opencode"; do
    [ -d "$d" ] && { printf '  config dir: %s\n' "$d"; found=1; }
  done
  [ "$found" -eq 1 ] || printf '  no host config directory found\n'
}

# ----------------------------------------------------------------- install

find_binary() {
  if [ -n "${CONTEXT_MODE_BIN:-}" ] && [ -x "${CONTEXT_MODE_BIN}" ]; then
    printf '%s\n' "$CONTEXT_MODE_BIN"; return 0
  fi
  if [ -x "$launcher" ]; then printf '%s\n' "$launcher"; return 0; fi
  if command -v context-mode >/dev/null 2>&1; then command -v context-mode; return 0; fi
  return 1
}

binary_version() {
  "$1" --version 2>/dev/null | head -1
}

sum_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
  else return 1
  fi
}

write_launcher() {
  local target=$1 mode=${2:-check} tmp
  [ "$mode" = apply ] || { say "plan: write launcher $launcher -> $target"; return 0; }
  mkdir -p "$bin_dir" || die "cannot create $bin_dir"
  if [ -e "$launcher" ] && [ ! -L "$launcher" ]; then
    grep -q 'context-mode launcher' "$launcher" 2>/dev/null ||
      die "refusing: $launcher exists and was not written by this script"
  fi
  tmp="$launcher.tmp.$$"
  {
    cat <<EOF
#!/bin/sh
# context-mode launcher (written by the agent engineering template)
exec $(command -v node || printf node) $(printf '%q' "$target") "\$@"
EOF
  } >"$tmp" || die "cannot write $tmp"
  chmod 755 "$tmp"
  mv "$tmp" "$launcher" || die "cannot replace $launcher"
  say "wrote launcher $launcher"
}

cmd_install() {
  local mode=check bin dir stage
  while [ $# -gt 0 ]; do
    case "$1" in
      --apply) mode=apply; shift ;;
      --dry-run) mode=check; shift ;;
      *) die "install: unknown option $1" 2 ;;
    esac
  done
  if bin=$(find_binary); then
    say "present: $bin ($(binary_version "$bin"))"
    return 0
  fi
  if ! command -v node >/dev/null 2>&1; then die "need node 24.15 or later"; fi
  dir="$install_root/$version"
  if [ -x "$dir/cli.mjs" ] || [ -f "$dir/cli.mjs" ]; then
    say "package present: $dir"
  else
    say "plan: download $url"
    say "plan: verify sha256 $want_sha"
    say "plan: extract into $dir"
  fi
  write_launcher "$dir/cli.mjs" "$mode"
  [ "$mode" = apply ] || { say "dry run: nothing changed (add --apply)"; return 0; }

  if [ ! -f "$dir/cli.mjs" ]; then
    stage="$install_root/.stage.$$"
    rm -rf "$stage"
    mkdir -p "$stage" || die "cannot create $stage"
    if ! curl -fsSL --max-time 300 --connect-timeout 15 -o "$stage/context-mode.tar.gz" "$url"; then
      rm -rf "$stage"; die "download failed: $url"
    fi
    got=$(sum_of "$stage/context-mode.tar.gz") || { rm -rf "$stage"; die "need sha256sum or shasum"; }
    if [ "$got" != "$want_sha" ]; then
      rm -rf "$stage"; die "checksum mismatch: got $got want $want_sha"
    fi
    tar xzf "$stage/context-mode.tar.gz" -C "$stage" || { rm -rf "$stage"; die "extract failed"; }
    [ -f "$stage/cli.mjs" ] || { rm -rf "$stage"; die "archive has no cli.mjs"; }
    mkdir -p "$install_root" || die "cannot create $install_root"
    rm -rf "$dir"
    mv "$stage" "$dir" || die "cannot move $stage to $dir"
    say "installed $version into $dir"
  else
    say "package present: $dir"
  fi
  bin=$(find_binary) || die "launcher not usable: $launcher"
  say "ready: $bin ($(binary_version "$bin"))"
}

# ------------------------------------------------------------------ config

backup_file() {
  local file=$1 dir
  [ -f "$file" ] || return 0
  dir="$state_dir/backups/$stamp"
  mkdir -p "$dir" || die "cannot create $dir"
  cp -p "$file" "$dir/$(basename "$file")" || die "backup failed: $file"
  say "backup: $dir/$(basename "$file")"
}

mcp_entry_json() {
  python3 - "$launcher" "$project_dir" "$home" <<'PY'
import json, shlex, sys
launcher, project, home = sys.argv[1:4]
command = "cd " + shlex.quote(project) + " && exec " + shlex.quote(launcher) + " server --agent codex"
print(json.dumps({"command": "/bin/sh", "args": ["-c", command], "env": {"HOME": home}}, sort_keys=True))
PY
}

# mcp_merge <check|apply> [force]. Exit 0 changed, 10 unchanged, 1 error,
# 2 needs --force to replace an entry this script did not write.
mcp_merge() {
  python3 - "$agents_dir/mcp.json" "$(mcp_entry_json)" "$1" "${2:-0}" <<'PY'
import json, os, sys

path, entry_json, mode, force = sys.argv[1:5]
entry = json.loads(entry_json)
data = {}
if os.path.exists(path):
    try:
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        data = json.loads(text) if text.strip() else {}
    except json.JSONDecodeError as exc:
        print(f"mcp: invalid JSON in {path}: {exc}", file=sys.stderr)
        sys.exit(1)
    except OSError as exc:
        print(f"mcp: cannot read {path}: {exc}", file=sys.stderr)
        sys.exit(1)
if not isinstance(data, dict):
    print("mcp: top level is not an object", file=sys.stderr)
    sys.exit(1)
servers = data.setdefault("mcpServers", {})
if not isinstance(servers, dict):
    print("mcp: mcpServers is not an object", file=sys.stderr)
    sys.exit(1)
current = servers.get("context-mode")
if current == entry:
    print("mcp: entry matches")
    sys.exit(10)
if current is not None:
    print("mcp: entry differs: " + json.dumps(current, sort_keys=True))
    if force != "1":
        print("mcp: existing entry has another command; use --force to replace it")
        sys.exit(2)
if mode != "apply":
    print("mcp: would set context-mode server -> " + entry["command"] + " " + " ".join(entry["args"]))
    sys.exit(0)
servers["context-mode"] = entry
mode_bits = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o600
tmp = path + ".tmp"
os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.chmod(tmp, mode_bits)
os.replace(tmp, path)
print("mcp: wrote context-mode server")
PY
}

# hooks_merge <check|apply>. Exit 0 changed, 10 unchanged, 1 error.
hooks_merge() {
  python3 - "$agents_dir/hooks.json" "$launcher hook --agent $hook_adapter" "$hook_matcher" "$1" <<'PY'
import json, os, sys

path, command, matcher, mode = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
events = ("PreToolUse", "PostToolUse")
data = {}
if os.path.exists(path):
    try:
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        data = json.loads(text) if text.strip() else {}
    except json.JSONDecodeError as exc:
        print(f"hooks: invalid JSON in {path}: {exc}", file=sys.stderr)
        sys.exit(1)
if not isinstance(data, dict):
    print("hooks: top level is not an object", file=sys.stderr)
    sys.exit(1)
hooks = data.setdefault("hooks", {})
if not isinstance(hooks, dict):
    print("hooks: hooks is not an object", file=sys.stderr)
    sys.exit(1)

todo = []
for event in events:
    group = hooks.setdefault(event, [])
    if not isinstance(group, list):
        print(f"hooks: {event} is not an array", file=sys.stderr)
        sys.exit(1)
    present = any(
        isinstance(g, dict)
        and g.get("matcher") == matcher
        and any(isinstance(h, dict) and h.get("command") == command for h in g.get("hooks", []))
        for g in group
    )
    if not present:
        todo.append(event)

if not todo:
    print("hooks: entries match")
    sys.exit(10)
if mode != "apply":
    print("hooks: would add " + ", ".join(todo) + " -> " + command)
    sys.exit(0)
for event in todo:
    hooks[event].append({"matcher": matcher, "hooks": [{"type": "command", "command": command, "timeout": 10}]})
mode_bits = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o600
tmp = path + ".tmp"
os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.chmod(tmp, mode_bits)
os.replace(tmp, path)
print("hooks: wrote " + ", ".join(todo))
PY
}

write_manifest() {
  mkdir -p "$state_dir" || return 1
  python3 - "$manifest" "$(mcp_entry_json)" "$launcher" "$hook_adapter" "$hook_matcher" <<'PY'
import json, os, sys
path, entry_json, launcher, hook_adapter, matcher = sys.argv[1:6]
data = {
    "tool": "context-mode",
    "harness": "freebuff",
    "hook_adapter": hook_adapter,
    "server_adapter": "codex",
    "mcp": {"file": "mcp.json", "key": "context-mode", "entry": json.loads(entry_json)},
    "hooks": {"file": "hooks.json", "command": launcher + " hook --agent " + hook_adapter,
              "matcher": matcher, "events": ["PreToolUse", "PostToolUse"]},
}
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.replace(tmp, path)
PY
}

# ---------------------------------------------------------------- commands

cmd_setup() {
  local explicit="" mode=check hooks=1 force=0 rc hooks_rc=10 mode_label
  while [ $# -gt 0 ]; do
    case "$1" in
      --harness) [ $# -ge 2 ] || die "--harness needs a value" 2; explicit=$2; shift 2 ;;
      --apply) mode=apply; shift ;;
      --dry-run) mode=check; shift ;;
      --hooks) hooks=1; shift ;;
      --no-hooks) hooks=0; shift ;;
      --force) force=1; shift ;;
      *) die "setup: unknown option $1" 2 ;;
    esac
  done
  local resolved
  resolved=$(resolve_harness "$explicit")
  local harness=${resolved% *}
  local source=${resolved#* }
  known_host "$harness" || die "setup: unknown harness $harness (see --help)" 2

  if [ "$harness" = unknown ]; then
    say "setup: cannot tell which host is active. Name it with --harness."
    candidates
    return 3
  fi
  if [ "$harness" != freebuff ]; then
    say "setup: $harness has an upstream route; this template changes nothing."
    say "  run: context-mode setup --agents $harness --dry-run"
    say "  then: context-mode setup --agents $harness --yes"
    say "  verify: context-mode doctor --agents $harness"
    return 0
  fi
  case "$project_dir" in
    /*) ;;
    *) die "setup: CONTEXT_MODE_PROJECT_DIR must be absolute: $project_dir" 2 ;;
  esac
  [ -d "$project_dir" ] || die "setup: project directory does not exist: $project_dir" 2

  say "harness: $harness ($source)"
  say "adapter: $hook_adapter (hooks) / $server_adapter (server); compatibility shim"
  say "config:  $agents_dir"
  if [ "$mode" = apply ]; then mode_label=apply; else mode_label='dry run'; fi
  say "mode:    $mode_label"
  if ! find_binary >/dev/null; then
    say "binary:  missing; run: ./bin/tpl context install --apply"
  else
    say "binary:  $(find_binary) ($(binary_version "$(find_binary)"))"
  fi

  if [ "$mode" = apply ]; then
    mkdir -p "$agents_dir" || die "cannot create $agents_dir"
  fi
  if [ "$hooks" -eq 1 ]; then
    hooks_merge check >/dev/null 2>&1
    hooks_rc=$?
    if [ "$hooks_rc" -eq 1 ]; then die "setup: refuse to touch an invalid hooks.json"; fi
  fi

  mcp_merge check "$force" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 1 ]; then die "setup: refuse to touch an invalid mcp.json"; fi
  if [ "$rc" -eq 2 ]; then
    if [ "$mode" = apply ]; then die "setup: mcp entry has another command; use --force to replace it"; fi
    say "mcp: entry has another command; --force replaces it"
    say "dry run: nothing changed (add --apply)"
    return 0
  fi
  if [ "$rc" -ne 10 ] && [ "$mode" = apply ]; then backup_file "$agents_dir/mcp.json"; fi
  mcp_merge "$mode" "$force"; rc=$?
  case "$rc" in
    0|10) ;;
    2) die "setup: mcp entry has another command; use --force to replace it" ;;
    *) die "setup: mcp merge failed" ;;
  esac
  if [ "$mode" = apply ]; then
    write_manifest || warn "could not write $manifest"
  fi

  if [ "$hooks" -eq 1 ]; then
    if [ "$hooks_rc" -ne 10 ] && [ "$mode" = apply ]; then backup_file "$agents_dir/hooks.json"; fi
    hooks_merge "$mode"; rc=$?
    [ "$rc" -le 10 ] || die "setup: hooks merge failed"
  else
    say "hooks: skipped (--no-hooks)"
  fi

  if [ "$mode" = apply ]; then
    say "next: restart the host, then approve the hooks in its interface"
    say "state: configured; hooks-pending-approval; not verified here"
  else
    say "dry run: nothing changed (add --apply)"
  fi
}

cmd_remove() {
  local explicit="" mode=check resolved harness source rc
  while [ $# -gt 0 ]; do
    case "$1" in
      --harness) [ $# -ge 2 ] || die "--harness needs a value" 2; explicit=$2; shift 2 ;;
      --apply) mode=apply; shift ;;
      --dry-run) mode=check; shift ;;
      *) die "remove: unknown option $1" 2 ;;
    esac
  done
  resolved=$(resolve_harness "$explicit")
  harness=${resolved% *}
  source=${resolved#* }
  [ "$source" = none ] || say "harness: $harness ($source)"
  if [ ! -f "$manifest" ]; then
    say "remove: no entries recorded by this script; nothing to do"
    return 0
  fi
  say "plan: remove the recorded MCP entry and hook entries from $agents_dir"
  [ "$mode" = apply ] || { say "dry run: nothing changed (add --apply)"; return 0; }

  python3 - "$manifest" "$agents_dir" "$mode" <<'PY'
import json, os, shutil, sys, time

manifest_path, agents_dir, mode = sys.argv[1:4]
with open(manifest_path, encoding="utf-8") as fh:
    owned = json.load(fh)
stamp = time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())
backup_dir = os.path.join(os.path.dirname(manifest_path), "backups", stamp)
changed = []

def load(path):
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    return json.loads(text) if text.strip() else {}

def save(path, data):
    os.makedirs(backup_dir, exist_ok=True)
    shutil.copy2(path, os.path.join(backup_dir, os.path.basename(path)))
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2)
        fh.write("\n")
    os.replace(tmp, path)

mcp_path = os.path.join(agents_dir, owned["mcp"]["file"])
try:
    data = load(mcp_path)
except json.JSONDecodeError as exc:
    print(f"remove: invalid JSON in {mcp_path}: {exc}", file=sys.stderr)
    sys.exit(1)
if isinstance(data, dict):
    servers = data.get("mcpServers")
    if isinstance(servers, dict) and owned["mcp"]["key"] in servers:
        entry = servers[owned["mcp"]["key"]]
        expected = owned["mcp"].get("entry")
        if expected is not None:
            owned_here = entry == expected
        else:
            owned_here = isinstance(entry, dict) and entry.get("command") == owned["mcp"]["command"]
        if owned_here:
            del servers[owned["mcp"]["key"]]
            save(mcp_path, data)
            changed.append("mcp")

hooks_path = os.path.join(agents_dir, owned["hooks"]["file"])
try:
    data = load(hooks_path)
except json.JSONDecodeError as exc:
    print(f"remove: invalid JSON in {hooks_path}: {exc}", file=sys.stderr)
    sys.exit(1)
if isinstance(data, dict) and isinstance(data.get("hooks"), dict):
    touched = False
    for event in owned["hooks"]["events"]:
        group = data["hooks"].get(event)
        if not isinstance(group, list):
            continue
        kept = [
            g for g in group
            if not (
                isinstance(g, dict)
                and g.get("matcher") == owned["hooks"]["matcher"]
                and all(
                    isinstance(h, dict) and h.get("command") == owned["hooks"]["command"]
                    for h in g.get("hooks", [])
                )
                and g.get("hooks")
            )
        ]
        if len(kept) != len(group):
            data["hooks"][event] = kept
            touched = True
    if touched:
        save(hooks_path, data)
        changed.append("hooks")

print("remove: cleared " + (", ".join(changed) if changed else "nothing; entries had changed since setup"))
PY
  rc=$?
  [ "$rc" -eq 0 ] || die "remove: failed; files left unchanged"
  say "remove: finished; other settings stay"
}

status_mcp() {
  mcp_merge check >/dev/null 2>&1
  case $? in
    0) printf 'differs' ;;
    10) printf 'configured' ;;
    *) printf 'invalid' ;;
  esac
}

status_hooks() {
  hooks_merge check >/dev/null 2>&1
  case $? in
    0) printf 'differs' ;;
    10) printf 'configured' ;;
    *) printf 'invalid' ;;
  esac
}

keyring_state() {
  if [ "$(uname -s)" != Linux ]; then printf 'not-applicable'; return; fi
  if command -v secret-tool >/dev/null 2>&1; then printf 'probe-available'; else printf 'unknown'; fi
}

readiness() {
  local bin=$1 mcp=$2 hooks=$3
  if [ -z "$bin" ]; then printf 'fallback'; return; fi
  if [ "$mcp" != configured ]; then printf 'installed-only'; return; fi
  if [ "$hooks" != configured ]; then printf 'mcp-ready'; return; fi
  printf 'configured'
}

cmd_status() {
  local explicit="" json=0 resolved harness source bin="" ver="" mcp hooks keyring ready
  while [ $# -gt 0 ]; do
    case "$1" in
      --harness) [ $# -ge 2 ] || die "--harness needs a value" 2; explicit=$2; shift 2 ;;
      --json) json=1; shift ;;
      *) die "status: unknown option $1" 2 ;;
    esac
  done
  resolved=$(resolve_harness "$explicit")
  harness=${resolved% *}
  source=${resolved#* }
  if bin=$(find_binary); then ver=$(binary_version "$bin"); fi
  mcp=$(status_mcp)
  hooks=$(status_hooks)
  keyring=$(keyring_state)
  ready=$(readiness "${bin:-}" "$mcp" "$hooks")

  if [ "$json" -eq 1 ]; then
    python3 - "$harness" "$source" "$hook_adapter" "$server_adapter" "$bin" "$ver" "$mcp" "$hooks" "$keyring" "$ready" "$version" <<'PY'
import json, sys
harness, source, hook_adapter, server_adapter, binary, ver, mcp, hooks, keyring, ready, want = sys.argv[1:12]
print(json.dumps({
    "harness": harness,
    "harness_source": source,
    "context_adapter": hook_adapter if harness == "freebuff" else None,
    "server_adapter": server_adapter if harness == "freebuff" else None,
    "native_adapter": False,
    "install": {"path": binary or None, "version": ver or None, "expected": want},
    "mcp": mcp,
    "hooks": hooks,
    "credential_store": keyring,
    "hook_approval": "not-tested",
    "readiness": ready,
}, indent=2))
PY
    return 0
  fi

  say "Harness:          $harness ($source)"
  if [ "$harness" = freebuff ]; then say "Adapter:          $hook_adapter (hooks) / $server_adapter (server); not native"; fi
  if [ -n "$bin" ]; then
    say "Installed:        $ver at $bin"
  else
    say "Installed:        no (./bin/tpl context install --apply)"
  fi
  say "MCP server:       $mcp"
  say "Hooks:            $hooks"
  say "Hook approval:    not tested here; the host must approve it"
  say "Credential store: $keyring"
  say "Readiness:        $ready"
  say ""
  say "Readiness labels are separate. configured is not verified."
}

cmd_doctor() {
  local explicit="" resolved harness source bin rc
  while [ $# -gt 0 ]; do
    case "$1" in
      --harness) [ $# -ge 2 ] || die "--harness needs a value" 2; explicit=$2; shift 2 ;;
      *) die "doctor: unknown option $1" 2 ;;
    esac
  done
  resolved=$(resolve_harness "$explicit")
  harness=${resolved% *}
  source=${resolved#* }
  say "host:    $harness ($source)"
  if [ "$harness" = freebuff ]; then say "adapter: $hook_adapter (hooks) / $server_adapter (server)"; fi
  if ! command -v node >/dev/null 2>&1; then
    say "node:    missing; Context Mode needs 24.15 or later"
  else
    say "node:    $(node --version)"
    if node -e 'require("node:sqlite")' >/dev/null 2>&1; then
      say "sqlite:  node:sqlite present"
    else
      say "sqlite:  node:sqlite missing; Context Mode cannot store evidence"
    fi
  fi
  if bin=$(find_binary); then
    say "binary:  $bin ($(binary_version "$bin"))"
    say "-- upstream doctor --"
    "$bin" doctor 2>&1 | head -20
    rc=${PIPESTATUS[0]}
    say "-- end (exit $rc) --"
  else
    say "binary:  missing; ./bin/tpl context install --apply"
  fi
  say "mcp:     $(status_mcp)"
  say "hooks:   $(status_hooks)"
  say "keyring: $(keyring_state)"
  say "note:    doctor changes nothing. Hook approval and encrypted storage"
  say "         must be checked inside the restarted host."
  return 0
}

command=${1:-help}
[ $# -gt 0 ] && shift
case "$command" in
  status) cmd_status "$@" ;;
  doctor) cmd_doctor "$@" ;;
  install) cmd_install "$@" ;;
  setup) cmd_setup "$@" ;;
  remove) cmd_remove "$@" ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
