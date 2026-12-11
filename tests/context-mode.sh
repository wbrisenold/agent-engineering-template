#!/usr/bin/env bash
# Offline fixtures for scripts/context-mode.sh. No network, no real HOME.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
# Keep the fixtures hermetic: no real host signal may leak in.
unset FREEBUFF_BUN FREEBUFF_SESSION CODEBUFF_API_KEY CLAUDE_CODE_ENTRYPOINT \
  CLAUDE_PROJECT_DIR CONTEXT_MODE_HARNESS AGENT_HARNESS CONTEXT_MODE_BIN
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

fake_home="$work/home"
mkdir -p "$fake_home/.agents" "$fake_home/.local/bin"
script="$root/scripts/context-mode.sh"
[ -x "$script" ] || { printf 'FAIL script not executable\n'; exit 1; }

# A fake context-mode binary: status and doctor only.
cat >"$fake_home/.local/bin/context-mode" <<'FAKE'
#!/bin/sh
case "${1:-}" in
  --version) echo "2.2.12" ;;
  doctor) echo "fake doctor: all checks pass" ;;
  *) exit 0 ;;
esac
FAKE
chmod +x "$fake_home/.local/bin/context-mode"

cat >"$fake_home/.agents/mcp.json" <<'JSON'
{
  "mcpServers": {
    "super-productivity": {
      "url": "http://127.0.0.1:3000/mcp"
    }
  },
  "unrelated": true
}
JSON
cat >"$fake_home/.agents/hooks.json" <<'JSON'
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "^Bash$",
        "hooks": [
          { "type": "command", "command": "/usr/local/bin/security-check" }
        ]
      }
    ]
  }
}
JSON
before_mcp=$(cksum <"$fake_home/.agents/mcp.json")
before_hooks=$(cksum <"$fake_home/.agents/hooks.json")

run() { HOME="$fake_home" CONTEXT_MODE_STATE_DIR="$work/state" "$script" "$@" 2>&1; }

# 1 dry run changes nothing
if out=$(run setup --harness freebuff) &&
  [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before_mcp" ] &&
  [ "$(cksum <"$fake_home/.agents/hooks.json")" = "$before_hooks" ]; then
  ok "dry run writes nothing"
else
  bad "dry run writes nothing"; printf '%s\n' "$out"
fi

# 2 apply merges and preserves unrelated settings
if out=$(run setup --harness freebuff --apply) && python3 - "$fake_home" "$root" <<'PY'
import json, sys
home, root = sys.argv[1], sys.argv[2]
mcp = json.load(open(f"{home}/.agents/mcp.json", encoding="utf-8"))
servers = mcp["mcpServers"]
entry = servers["context-mode"]
assert entry["command"] == "/bin/sh", entry
assert entry["args"][0] == "-c", entry
assert entry["args"][1].startswith("cd " + root + " && exec "), entry
assert entry["args"][1].endswith(" server --agent codex"), entry
assert entry["env"] == {"HOME": home}, entry
assert "super-productivity" in servers
assert mcp["unrelated"] is True
hooks = json.load(open(f"{home}/.agents/hooks.json", encoding="utf-8"))["hooks"]
pre = hooks["PreToolUse"]
assert any(g["matcher"] == "^Bash$" for g in pre), pre
ctx = [g for g in pre if g.get("matcher") != "^Bash$"]
assert len(ctx) == 1, ctx
assert ctx[0]["matcher"] == "Bash|Read|Grep|Edit|Write", ctx
assert ctx[0]["hooks"][0]["command"].endswith(" hook --agent claude-code"), ctx
assert ctx[0]["hooks"][0]["timeout"] == 10, ctx
assert len(hooks["PostToolUse"]) == 1
PY
then ok "apply merges and preserves"; else bad "apply merges and preserves"; printf '%s\n' "$out"; fi

# 3 repeat apply is a no-op
before=$(cksum <"$fake_home/.agents/mcp.json")
out=$(run setup --harness freebuff --apply)
if [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before" ] &&
  printf '%s' "$out" | grep -q 'mcp: entry matches' &&
  printf '%s' "$out" | grep -q 'hooks: entries match'; then
  ok "repeat apply is a no-op"
else
  bad "repeat apply is a no-op"; printf '%s\n' "$out"
fi

# 4 status json is valid and labelled
out=$(run status --harness freebuff --json)
if printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["harness"] == "freebuff", d
assert d["context_adapter"] == "claude-code", d
assert d["server_adapter"] == "codex", d
assert d["native_adapter"] is False, d
assert d["mcp"] == "configured", d
assert d["hooks"] == "configured", d
assert d["readiness"] == "configured", d
assert d["hook_approval"] == "not-tested", d
'; then ok "status json"; else bad "status json"; printf '%s\n' "$out"; fi

# 5 unknown host is blocked and writes nothing
before=$(cksum <"$fake_home/.agents/mcp.json")
code=0
out=$(HOME="$work/empty" CONTEXT_MODE_STATE_DIR="$work/state" "$script" setup 2>&1) || code=$?
if [ "$code" -eq 3 ] && [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before" ]; then
  ok "unknown host is blocked"
else
  bad "unknown host is blocked (exit $code)"; printf '%s\n' "$out"
fi

# 7 --no-hooks leaves hooks untouched
cp "$fake_home/.agents/hooks.json" "$work/hooks.before"
run setup --harness freebuff --apply --no-hooks >/dev/null
if cmp -s "$fake_home/.agents/hooks.json" "$work/hooks.before"; then
  ok "--no-hooks leaves hooks alone"
else
  bad "--no-hooks leaves hooks alone"
fi

# 8 remove deletes only owned entries
if out=$(run remove --apply) && python3 - "$fake_home" <<'PY'
import json, sys
home = sys.argv[1]
mcp = json.load(open(f"{home}/.agents/mcp.json", encoding="utf-8"))
assert "context-mode" not in mcp["mcpServers"], mcp
assert "super-productivity" in mcp["mcpServers"], mcp
assert mcp["unrelated"] is True
hooks = json.load(open(f"{home}/.agents/hooks.json", encoding="utf-8"))["hooks"]
pre = hooks["PreToolUse"]
assert len(pre) == 1 and pre[0]["matcher"] == "^Bash$", pre
assert hooks["PostToolUse"] == [], hooks
PY
then ok "remove keeps unrelated settings"; else bad "remove keeps unrelated settings"; printf '%s\n' "$out"; fi

# 9 remove without a manifest touches nothing
rm -f "$work/state/context-mode-owned.json"
if out=$(run remove --apply) && printf '%s' "$out" | grep -q 'nothing to do'; then
  ok "remove without manifest is safe"
else
  bad "remove without manifest is safe"; printf '%s\n' "$out"
fi

# 10 invalid JSON is refused and left byte for byte
printf '{ broken' >"$fake_home/.agents/mcp.json"
before=$(cksum <"$fake_home/.agents/mcp.json")
code=0
out=$(run setup --harness freebuff --apply) || code=$?
if [ "$code" -ne 0 ] && [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before" ]; then
  ok "invalid JSON is refused"
else
  bad "invalid JSON is refused (exit $code)"; printf '%s\n' "$out"
fi

# 11 missing binary reports fallback, not ready
cat >"$fake_home/.agents/mcp.json" <<'JSON'
{"mcpServers": {}}
JSON
out=$(env -u CONTEXT_MODE_BIN PATH=/usr/bin:/bin HOME="$work/nobin" \
  CONTEXT_MODE_STATE_DIR="$work/state" "$script" status --json 2>&1)
if printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["install"]["path"] is None, d
assert d["readiness"] == "fallback", d
'; then ok "missing binary is fallback"; else bad "missing binary is fallback"; printf '%s\n' "$out"; fi

# 12 a foreign context-mode entry is refused, then replaced with --force
cat >"$fake_home/.agents/mcp.json" <<'JSON'
{"mcpServers": {"context-mode": {"command": "/bin/sh", "args": ["-c", "cd /elsewhere && exec context-mode server --agent codex"]}}}
JSON
if out=$(run status --harness freebuff --json) && printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["mcp"] == "differs", d
assert d["readiness"] == "installed-only", d
'; then ok "a foreign entry is reported as differs"; else bad "a foreign entry is reported as differs"; printf '%s\n' "$out"; fi

before=$(cksum <"$fake_home/.agents/mcp.json")
code=0
out=$(run setup --harness freebuff --apply) || code=$?
if [ "$code" -ne 0 ] && [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before" ] &&
  printf '%s' "$out" | grep -q 'use --force'; then
  ok "foreign mcp entry is refused"
else
  bad "foreign mcp entry is refused (exit $code)"; printf '%s\n' "$out"
fi
if out=$(run setup --harness freebuff --apply --force) && python3 - "$fake_home" "$root" <<'PY'
import json, sys
home, root = sys.argv[1], sys.argv[2]
entry = json.load(open(f"{home}/.agents/mcp.json", encoding="utf-8"))["mcpServers"]["context-mode"]
assert entry["args"][1].startswith("cd " + root + " && exec "), entry
assert entry["args"][1].endswith(" server --agent codex"), entry
PY
then ok "force replaces a foreign mcp entry"; else bad "force replaces a foreign mcp entry"; printf '%s\n' "$out"; fi

# 13 a project path with a space is quoted for the shell
mkdir -p "$work/space dir"
if out=$(HOME="$fake_home" CONTEXT_MODE_PROJECT_DIR="$work/space dir" CONTEXT_MODE_STATE_DIR="$work/state" \
  "$script" setup --harness freebuff --apply --force 2>&1) && python3 - "$fake_home" "$work/space dir" <<'PY'
import json, shlex, sys
home, project = sys.argv[1], sys.argv[2]
entry = json.load(open(f"{home}/.agents/mcp.json", encoding="utf-8"))["mcpServers"]["context-mode"]
words = shlex.split(entry["args"][1])
assert words[0] == "cd", words
assert words[1] == project, words
assert words[2] == "&&" and words[3] == "exec", words
PY
then ok "a project path with a space is quoted"; else bad "a project path with a space is quoted"; printf '%s\n' "$out"; fi

# 14 a relative project dir is refused and writes nothing
before=$(cksum <"$fake_home/.agents/mcp.json")
code=0
out=$(HOME="$fake_home" CONTEXT_MODE_PROJECT_DIR=relative CONTEXT_MODE_STATE_DIR="$work/state" \
  "$script" setup --harness freebuff --apply 2>&1) || code=$?
if [ "$code" -eq 2 ] && [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before" ] &&
  printf '%s' "$out" | grep -q 'must be absolute'; then
  ok "a relative project dir is refused"
else
  bad "a relative project dir is refused (exit $code)"; printf '%s\n' "$out"
fi

# 15 a binary outside ~/.local/bin is still seen as configured
mkdir -p "$work/altbin"
cp "$fake_home/.local/bin/context-mode" "$work/altbin/context-mode"
alt="$work/altbin/context-mode"
if out=$(CONTEXT_MODE_BIN="$alt" HOME="$fake_home" CONTEXT_MODE_STATE_DIR="$work/state" \
  "$script" setup --harness freebuff --apply --force 2>&1) && \
  out=$(CONTEXT_MODE_BIN="$alt" HOME="$fake_home" CONTEXT_MODE_STATE_DIR="$work/state" \
  "$script" status --harness freebuff --json 2>&1) && printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["install"]["path"] == sys.argv[1], d
assert d["mcp"] == "configured", d
assert d["hooks"] == "configured", d
assert d["readiness"] == "configured", d
' "$alt"; then
  ok "a binary outside ~/.local/bin is configured"
else
  bad "a binary outside ~/.local/bin is configured"; printf '%s\n' "$out"
fi

# 16 invalid hooks.json stops setup before any MCP write
cat >"$fake_home/.agents/mcp.json" <<'JSON'
{"mcpServers": {}}
JSON
printf '{ broken' >"$fake_home/.agents/hooks.json"
before=$(cksum <"$fake_home/.agents/mcp.json")
rm -f "$work/state/context-mode-owned.json"
code=0
out=$(run setup --harness freebuff --apply) || code=$?
if [ "$code" -ne 0 ] && [ "$(cksum <"$fake_home/.agents/mcp.json")" = "$before" ] &&
  [ ! -f "$work/state/context-mode-owned.json" ]; then
  ok "invalid hooks.json stops setup before any write"
else
  bad "invalid hooks.json stops setup before any write (exit $code)"; printf '%s\n' "$out"
fi

# 17 a dry run shows the plan when no binary is installed
if out=$(env -u CONTEXT_MODE_BIN PATH=/usr/bin:/bin HOME="$work/nobin" \
  CONTEXT_MODE_STATE_DIR="$work/state" "$script" setup --harness freebuff 2>&1) && \
  printf '%s' "$out" | grep -q 'binary:  missing' && \
  printf '%s' "$out" | grep -q 'would set context-mode server'; then
  ok "a dry run works without a binary"
else
  bad "a dry run works without a binary"; printf '%s\n' "$out"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
