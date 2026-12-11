#!/usr/bin/env bash
# Harness detection: flag, then documented marker, then a question.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }
tool="$root/scripts/harness.sh"

if [ ! -x "$tool" ]; then
  printf 'FAIL scripts/harness.sh is not executable\n'
  exit 1
fi

out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN -u CLAUDECODE -u CLAUDE_CODE \
  -u CODEX_THREAD_ID -u CODEX_SANDBOX -u OPENINTERPRETER -u AGENT_HARNESS \
  "$tool" detect --harness codex 2>&1)
if grep -q '^harness: codex (explicit flag)$' <<<"$out"; then
  ok "the explicit flag wins"
else
  bad "the explicit flag wins"
  printf '%s\n' "$out"
fi

out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN -u CLAUDECODE -u CLAUDE_CODE \
  -u CODEX_THREAD_ID -u CODEX_SANDBOX -u OPENINTERPRETER AGENT_HARNESS=freebuff \
  FREEBUFF_BUN=1 "$tool" detect 2>&1)
if grep -q '^harness: freebuff (AGENT_HARNESS)$' <<<"$out"; then
  ok "AGENT_HARNESS wins over an environment marker"
else
  bad "AGENT_HARNESS wins over an environment marker"
  printf '%s\n' "$out"
fi

for entry in freebuff:FREEBUFF_SESSION claude:CLAUDECODE codex:CODEX_THREAD_ID openinterpreter:OPENINTERPRETER; do
  name=${entry%%:*}
  marker=${entry#*:}
  out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN -u CLAUDECODE -u CLAUDE_CODE \
    -u CODEX_THREAD_ID -u CODEX_SANDBOX -u OPENINTERPRETER -u AGENT_HARNESS \
    "$marker"=1 "$tool" detect 2>&1)
  if grep -qx "harness: $name ($marker)" <<<"$out"; then
    ok "$marker selects $name"
  else
    bad "$marker selects $name"
    printf '%s\n' "$out"
  fi
done

mkdir -p "$work/guess/.claude" "$work/guess/.codex" "$work/guess/.agents"
out=$(cd "$work/guess" && env -u FREEBUFF_SESSION -u FREEBUFF_BUN -u CLAUDECODE \
  -u CLAUDE_CODE -u CODEX_THREAD_ID -u CODEX_SANDBOX -u OPENINTERPRETER \
  -u AGENT_HARNESS "$tool" detect 2>&1) && rc=0 || rc=$?
if [ "$rc" -eq 3 ] && grep -q 'ambiguous' <<<"$out" && grep -q 'Ask the user' <<<"$out"; then
  ok "a directory guess alone stays ambiguous and asks"
else
  bad "a directory guess alone stays ambiguous and asks"
  printf 'rc=%s\n%s\n' "$rc" "$out"
fi

out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN AGENT_HARNESS=claude CLAUDECODE=1 \
  SESSION_HOOK_CONFIG="$work/declined.json" "$tool" setup 2>&1)
if grep -q 'proposed hook:' <<<"$out" && grep -q 'No change written' <<<"$out" &&
  [ ! -e "$work/declined.json" ]; then
  ok "setup without --yes writes nothing"
else
  bad "setup without --yes writes nothing"
  printf '%s\n' "$out"
fi

out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN AGENT_HARNESS=claude CLAUDECODE=1 \
  SESSION_HOOK_CONFIG="$work/settings.json" "$tool" setup --yes 2>&1)
if grep -q 'installed: session-start hook' <<<"$out" &&
  grep -q 'Restart step: restart Claude Code' <<<"$out" &&
  grep -q 'session-hook-run.sh' "$work/settings.json"; then
  ok "setup --yes installs the Claude hook and prints the restart step"
else
  bad "setup --yes installs the Claude hook and prints the restart step"
  printf '%s\n' "$out"
fi

out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN -u CLAUDECODE -u CLAUDE_CODE \
  -u CODEX_THREAD_ID -u CODEX_SANDBOX AGENT_HARNESS=freebuff HOME="$work/home" \
  "$tool" setup --yes 2>&1)
if grep -q 'adapter: freebuff' <<<"$out" && grep -q 'Claude-compatible' <<<"$out" &&
  grep -q 'session-hook-run.sh' "$work/home/.agents/hooks.json"; then
  ok "Freebuff uses its documented Claude-compatible hook file"
else
  bad "Freebuff uses its documented Claude-compatible hook file"
  printf '%s\n' "$out"
fi

out=$(env -u FREEBUFF_SESSION -u FREEBUFF_BUN -u CLAUDECODE -u CLAUDE_CODE \
  -u CODEX_THREAD_ID -u CODEX_SANDBOX AGENT_HARNESS=openinterpreter \
  "$tool" setup --yes 2>&1)
if grep -q 'optional fourth harness' <<<"$out" &&
  grep -q 'does not use the hook installer' <<<"$out" &&
  grep -q 'scripts/session-start.sh' <<<"$out"; then
  ok "OpenInterpreter is optional and uses no hook installer"
else
  bad "OpenInterpreter is optional and uses no hook installer"
  printf '%s\n' "$out"
fi

if grep -Eq '(pkill|killall|kill -|osascript.*quit|taskkill)' "$tool"; then
  bad "the detector never restarts or kills a harness"
else
  ok "the detector never restarts or kills a harness"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
