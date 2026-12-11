#!/usr/bin/env bash
# Offline fixtures for scripts/skill-hooks.sh. No Node or network is needed.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

project="$work/project"
home="$work/home"
mkdir -p "$project/scripts" "$project/.claude/hooks" "$project/.codex/hooks" "$home/.agents"
cp "$root/scripts/skill-hooks.sh" "$project/scripts/"
cp "$root"/.claude/hooks/*.sh "$project/.claude/hooks/"
cp "$root/.codex/hooks/_codex-adapter.sh" "$project/.codex/hooks/"
chmod +x "$project/scripts/skill-hooks.sh" "$project"/.claude/hooks/*.sh "$project/.codex/hooks/_codex-adapter.sh"

syntax_ok=1
for file in "$project"/.claude/hooks/*.sh "$project/.codex/hooks/_codex-adapter.sh"; do
  bash -n "$file" || syntax_ok=0
done
if [ "$syntax_ok" -eq 1 ]; then ok "hook shell syntax"; else bad "hook shell syntax"; fi

# A tsx shim without a node binary must fail open, not exit 127.
mkdir -p "$project/.claude/hooks/node_modules/.bin" "$work/nonode"
printf '#!/bin/sh\nexit 99\n' >"$project/.claude/hooks/node_modules/.bin/tsx"
chmod +x "$project/.claude/hooks/node_modules/.bin/tsx"
for tool in cat dirname; do ln -s "$(command -v "$tool")" "$work/nonode/$tool"; done
out=$(printf '{}' | env -i PATH="$work/nonode" CLAUDE_PROJECT_DIR="$project" \
  "$project/.claude/hooks/skill-activation-prompt.sh" 2>&1)
code=$?
if [ "$code" -eq 0 ] && printf '%s' "$out" | grep -qi 'node'; then
  ok "missing node fails open"
else
  bad "missing node fails open (exit $code)"; printf '%s\n' "$out"
fi

run() { HOME="$home" "$project/scripts/skill-hooks.sh" "$@"; }

cat >"$project/.claude/settings.json" <<'JSON'
{
  "permissions": { "allow": ["Bash"] },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "^Bash$",
        "hooks": [
          { "type": "command", "command": "/usr/local/bin/context-check" }
        ]
      }
    ]
  }
}
JSON

if out=$(run setup --harness claude --apply) && python3 - "$project/.claude/settings.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding="utf-8"))
assert d["permissions"] == {"allow": ["Bash"]}, d
pre = d["hooks"]["PreToolUse"]
assert any(g.get("matcher") == "^Bash$" and g["hooks"][0]["command"] == "/usr/local/bin/context-check" for g in pre), pre
commands = [h["command"] for g in pre for h in g["hooks"] if "hooks" in g]
assert any("$CLAUDE_PROJECT_DIR/.claude/hooks/skill-verification-guard.sh" == c for c in commands), commands
post = d["hooks"]["PostToolUse"]
assert sum(1 for g in post if any("post-tool-use-tracker.sh" in h["command"] for h in g["hooks"])) == 1, post
assert sum(1 for g in post if any("skill-activation-tracker.sh" in h["command"] for h in g["hooks"])) == 1, post
assert len(d["hooks"]["UserPromptSubmit"]) == 1, d
PY
then ok "Claude setup merges the context hook"; else bad "Claude setup merges the context hook"; printf '%s\n' "$out"; fi

before=$(cksum <"$project/.claude/settings.json")
run setup --harness claude --apply >/dev/null
after=$(cksum <"$project/.claude/settings.json")
if [ "$before" = "$after" ] && python3 - "$project/.claude/settings.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
commands = [h["command"] for g in d["hooks"]["PreToolUse"] for h in g["hooks"]]
assert sum("skill-verification-guard.sh" in c for c in commands) == 1, commands
PY
then ok "Claude setup is idempotent"; else bad "Claude setup is idempotent"; fi

if out=$(run remove --harness claude --apply) && python3 - "$project/.claude/settings.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
text = json.dumps(d)
assert "skill-activation-prompt.sh" not in text, text
assert "skill-verification-guard.sh" not in text, text
assert "post-tool-use-tracker.sh" not in text, text
assert "skill-activation-tracker.sh" not in text, text
assert "/usr/local/bin/context-check" in text, text
assert d["permissions"] == {"allow": ["Bash"]}, d
PY
then ok "Claude remove keeps the context hook"; else bad "Claude remove keeps the context hook"; printf '%s\n' "$out"; fi

cat >"$project/.codex/hooks.json" <<'JSON'
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "^Bash$",
        "hooks": [
          { "type": "command", "command": "/usr/local/bin/codex-context" }
        ]
      }
    ]
  }
}
JSON

if out=$(run setup --harness codex --apply) && python3 - "$project/.codex/hooks.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
text = json.dumps(d)
assert "/usr/local/bin/codex-context" in text, text
assert ".codex/hooks/_codex-adapter.sh skill-activation-prompt.sh" in text, text
assert ".codex/hooks/_codex-adapter.sh skill-verification-guard.sh" in text, text
assert ".codex/hooks/_codex-adapter.sh post-tool-use-tracker.sh" in text, text
pre = d["hooks"]["PreToolUse"]
assert any(g.get("matcher") == "Edit|MultiEdit|Write|apply_patch" for g in pre), pre
PY
then ok "Codex setup uses the adapter and keeps the context hook"; else bad "Codex setup uses the adapter and keeps the context hook"; printf '%s\n' "$out"; fi

cat >"$home/.agents/hooks.json" <<'JSON'
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|Read|Grep|Edit|Write",
        "hooks": [
          { "type": "command", "command": "context-mode hook --agent claude-code" }
        ]
      }
    ]
  }
}
JSON

if out=$(run setup --harness freebuff --apply) && python3 - "$home/.agents/hooks.json" "$project" <<'PY'
import json, sys
path, project = sys.argv[1:3]
d = json.load(open(path, encoding="utf-8"))
text = json.dumps(d)
assert "context-mode hook --agent claude-code" in text, text
assert "env CLAUDE_PROJECT_DIR=" in text, text
assert project.replace("\\", "\\\\") in text, text
assert "skill-activation-prompt.sh" in text, text
PY
then ok "Freebuff setup merges Context Mode"; else bad "Freebuff setup merges Context Mode"; printf '%s\n' "$out"; fi

if out=$(run remove --harness freebuff --apply) && python3 - "$home/.agents/hooks.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
text = json.dumps(d)
assert "context-mode hook --agent claude-code" in text, text
assert "skill-activation-prompt.sh" not in text, text
assert "skill-verification-guard.sh" not in text, text
PY
then ok "Freebuff remove keeps Context Mode"; else bad "Freebuff remove keeps Context Mode"; printf '%s\n' "$out"; fi

printf '{ broken\n' >"$project/.claude/settings.json"
before=$(cksum <"$project/.claude/settings.json")
code=0
out=$(run setup --harness claude --apply 2>&1) || code=$?
if [ "$code" -ne 0 ] && [ "$(cksum <"$project/.claude/settings.json")" = "$before" ]; then
  ok "invalid JSON is refused without a write"
else
  bad "invalid JSON is refused without a write (exit $code)"; printf '%s\n' "$out"
fi

if python3 - "$root/.claude/skills/skill-rules.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["version"] == "2.0", d
assert "grill-with-docs" in d["skills"], d
assert all(rule["enforcement"] == "suggest" for rule in d["skills"].values()), d
PY
then ok "skill rules are valid and advisory"; else bad "skill rules are valid and advisory"; fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
