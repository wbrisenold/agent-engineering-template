#!/usr/bin/env bash
# Offline fixtures for scripts/hindsight.sh. No docker, no network, no host state.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script=$root/scripts/hindsight.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0

ok() { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL %s\n' "$1"; }

export HINDSIGHT_API_URL=http://127.0.0.1:9
export HINDSIGHT_AGENTS_DIR="$tmp/agents"
export HINDSIGHT_STATE_DIR="$tmp/state"
unset HINDSIGHT_API_TOKEN HINDSIGHT_BANK_ID HINDSIGHT_MCP_PATH 2>/dev/null || true
mkdir -p "$HINDSIGHT_AGENTS_DIR"

# 1. status on an empty config reports absent
if "$script" status --json >"$tmp/status.json" 2>"$tmp/status.err" &&
  python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
for key in ("service", "harness", "transport", "server", "mcp", "readiness", "bank"):
    assert key in d, key
assert d["readiness"] == "absent", d
assert d["transport"] == "http", d' "$tmp/status.json"; then
  ok "status reports absent on an empty config"
else
  bad "status reports absent on an empty config"
fi

# 2. dry run writes nothing
if "$script" setup >"$tmp/setup.out" 2>&1 && [ ! -f "$HINDSIGHT_AGENTS_DIR/mcp.json" ]; then
  ok "setup dry run writes nothing"
else
  bad "setup dry run writes nothing"
fi

# 3. apply adds one entry and keeps the neighbours
printf '{"mcpServers":{"other":{"command":"true"}}}\n' >"$HINDSIGHT_AGENTS_DIR/mcp.json"
if "$script" setup --apply >"$tmp/apply.out" 2>&1 &&
  python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
s = d["mcpServers"]
assert "other" in s, s
assert s["hindsight"]["type"] == "http", s
assert s["hindsight"]["url"].startswith("http://127.0.0.1:9/mcp/"), s' "$HINDSIGHT_AGENTS_DIR/mcp.json" &&
  [ -f "$HINDSIGHT_STATE_DIR/hindsight-owned.json" ]; then
  ok "setup apply adds the entry and keeps other servers"
else
  bad "setup apply adds the entry and keeps other servers"
fi

# 4. a second apply is idempotent
if "$script" setup --apply >"$tmp/again.out" 2>&1 && grep -q unchanged "$tmp/again.out"; then
  ok "setup apply is idempotent"
else
  bad "setup apply is idempotent"
fi

# 5. remove deletes only the entry this script wrote
if "$script" remove --apply >"$tmp/remove.out" 2>&1 &&
  python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
s = d["mcpServers"]
assert "hindsight" not in s, s
assert "other" in s, s' "$HINDSIGHT_AGENTS_DIR/mcp.json" &&
  [ ! -f "$HINDSIGHT_STATE_DIR/hindsight-owned.json" ]; then
  ok "remove keeps other servers and drops the manifest"
else
  bad "remove keeps other servers and drops the manifest"
fi

# 6. remove without a manifest refuses
if "$script" remove --apply >"$tmp/remove2.out" 2>&1; then
  bad "remove without a manifest refuses"
else
  ok "remove without a manifest refuses"
fi

# 7. an edited entry is left in place
"$script" setup --apply >/dev/null 2>&1
python3 - "$HINDSIGHT_AGENTS_DIR/mcp.json" <<'PY'
import json, sys
path = sys.argv[1]
d = json.load(open(path))
d["mcpServers"]["hindsight"]["url"] = "http://example.invalid/mcp/edited/"
json.dump(d, open(path, "w"), indent=2)
PY
if "$script" remove --apply >"$tmp/remove3.out" 2>&1; then
  bad "remove refuses a changed entry"
else
  ok "remove refuses a changed entry"
fi

# 8. a hindsight entry this template does not own is refused, and status says so
sandbox=$tmp/foreign
mkdir -p "$sandbox/agents" "$sandbox/state"
printf '{"mcpServers":{"hindsight":{"type":"http","url":"https://api.hindsight.ai/mcp/"}}}\n' >"$sandbox/agents/mcp.json"
if ! HINDSIGHT_AGENTS_DIR="$sandbox/agents" HINDSIGHT_STATE_DIR="$sandbox/state" \
  "$script" setup --apply >"$tmp/foreign.out" 2>&1; then
  ok "setup refuses to replace an entry it does not own"
else
  bad "setup refuses to replace an entry it does not own"
fi
if HINDSIGHT_AGENTS_DIR="$sandbox/agents" HINDSIGHT_STATE_DIR="$sandbox/state" \
  "$script" status --json | grep -q '"readiness": "differs"'; then
  ok "status reports differs for a foreign entry"
else
  bad "status reports differs for a foreign entry"
fi

# 9. --force replaces it, and the manifest is private
if HINDSIGHT_AGENTS_DIR="$sandbox/agents" HINDSIGHT_STATE_DIR="$sandbox/state" \
  HINDSIGHT_API_TOKEN=secret-abc "$script" setup --apply --force >"$tmp/force.out" 2>&1; then
  mode=$(stat -c '%a' "$sandbox/state/hindsight-owned.json")
  if [ "$mode" = 600 ]; then
    ok "force replaces the entry and the manifest is mode 600"
  else
    bad "force replaces the entry and the manifest is mode 600 (mode $mode)"
  fi
else
  bad "force replaces the entry and the manifest is mode 600"
fi

# 10. a lost manifest is rebuilt when the entry already matches
rm -f "$sandbox/state/hindsight-owned.json"
if HINDSIGHT_AGENTS_DIR="$sandbox/agents" HINDSIGHT_STATE_DIR="$sandbox/state" \
  HINDSIGHT_API_TOKEN=secret-abc "$script" setup --apply >"$tmp/adopt.out" 2>&1 &&
  [ -f "$sandbox/state/hindsight-owned.json" ] && grep -q "recorded" "$tmp/adopt.out"; then
  ok "setup records an entry that already matches"
else
  bad "setup records an entry that already matches"
fi

# 11. broken JSON is reported as invalid, not as absent
broke=$tmp/broken
mkdir -p "$broke/agents" "$broke/state"
printf '{ not json\n' >"$broke/agents/mcp.json"
if HINDSIGHT_AGENTS_DIR="$broke/agents" HINDSIGHT_STATE_DIR="$broke/state" \
  "$script" status --json | grep -q '"readiness": "invalid"'; then
  ok "status reports invalid JSON"
else
  bad "status reports invalid JSON"
fi
if HINDSIGHT_AGENTS_DIR="$broke/agents" HINDSIGHT_STATE_DIR="$broke/state" \
  "$script" setup --apply >"$tmp/broken.out" 2>&1; then
  bad "setup refuses invalid JSON"
else
  ok "setup refuses invalid JSON"
fi

# 12. a flag without its value is a usage error, not a crash
if "$script" setup --url >"$tmp/usage.out" 2>&1; then
  bad "a flag without a value is refused"
elif grep -q -- '--url needs a value' "$tmp/usage.out"; then
  ok "a flag without a value is refused"
else
  bad "a flag without a value is refused"
fi

# 13. serve --dry-run prints the plan and touches nothing
if HINDSIGHT_PG_DIR="$tmp/pg" "$script" serve --dry-run >"$tmp/serve.out" 2>&1 &&
  grep -q 'hindsight-api' "$tmp/serve.out" &&
  grep -q 'pg_ctl' "$tmp/serve.out" &&
  [ ! -d "$tmp/pg" ]; then
  ok "serve dry run prints the plan and touches nothing"
else
  bad "serve dry run prints the plan and touches nothing"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
