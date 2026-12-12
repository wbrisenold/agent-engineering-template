#!/usr/bin/env bash
# Offline checks for the opt-in session-start hook installer.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

config="$work/settings.json"
cat > "$config" <<'JSON'
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {"type": "command", "command": "foreign-session.sh"}
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {"type": "command", "command": "foreign-guard.sh"}
        ]
      }
    ]
  }
}
JSON

SESSION_HOOK_CONFIG="$config" "$root/scripts/session-hook.sh" install --harness claude --apply >"$work/install.log" 2>&1
if python3 - "$config" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
groups = data["hooks"]["SessionStart"]
commands = [h["command"] for g in groups for h in g.get("hooks", [])]
assert any("session-hook-run.sh" in c for c in commands)
assert any("foreign-session.sh" in c for c in commands)
assert data["hooks"]["PreToolUse"][0]["hooks"][0]["command"] == "foreign-guard.sh"
PY
then
  ok "install adds the hook and keeps foreign hooks"
else
  bad "install adds the hook and keeps foreign hooks"
  cat "$work/install.log"
fi

before=$(cksum <"$config")
SESSION_HOOK_CONFIG="$config" "$root/scripts/session-hook.sh" install --harness claude --apply >"$work/install2.log" 2>&1
after=$(cksum <"$config")
if [ "$before" = "$after" ] && grep -q 'unchanged' "$work/install2.log"; then
  ok "install is idempotent"
else
  bad "install is idempotent"
  cat "$work/install2.log"
fi

SESSION_HOOK_CONFIG="$config" "$root/scripts/session-hook.sh" remove --harness claude --apply >"$work/remove.log" 2>&1
if python3 - "$config" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
commands = [h["command"] for g in data["hooks"]["SessionStart"] for h in g.get("hooks", [])]
assert any("foreign-session.sh" in c for c in commands)
assert not any("session-hook-run.sh" in c for c in commands)
assert data["hooks"]["PreToolUse"][0]["hooks"][0]["command"] == "foreign-guard.sh"
PY
then
  ok "remove drops only the pilot hook"
else
  bad "remove drops only the pilot hook"
  cat "$work/remove.log"
fi

fake="$work/fake"
mkdir -p "$fake/scripts"
printf '#!/bin/sh\nexit 1\n' > "$fake/scripts/session-start.sh"
chmod +x "$fake/scripts/session-start.sh"
if "$root/scripts/session-hook-run.sh" "$fake" >/dev/null 2>&1; then
  ok "a failing status command cannot fail the session"
else
  bad "a failing status command cannot fail the session"
fi

printf '#!/bin/sh\nsleep 1\n' > "$fake/scripts/session-start.sh"
if "$root/scripts/session-hook-run.sh" "$fake" >/dev/null 2>&1; then
  ok "a slow status command returns control"
else
  bad "a slow status command returns control"
fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
