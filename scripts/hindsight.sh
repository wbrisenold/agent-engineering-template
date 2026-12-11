#!/usr/bin/env bash
# Hindsight for Freebuff: report the local server, point the MCP config at it.
# Dry-run is the default; a change needs --apply. No sudo, no autostart.
#
# Hindsight exposes MCP over Streamable HTTP only. Freebuff's CLI and SDK read
# an HTTP entry from ~/.agents/mcp.json; Desktop loads stdio entries only, so
# this script reports that gap instead of hiding it.
set -uo pipefail

home=${HOME:?HOME must be set}
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
repo_name=$(basename "$root")

api_url=${HINDSIGHT_API_URL:-http://127.0.0.1:8888}
api_url=${api_url%/}
token=${HINDSIGHT_API_TOKEN:-}
bank=${HINDSIGHT_BANK_ID:-coding-agent::$repo_name}
agents_dir=${HINDSIGHT_AGENTS_DIR:-$home/.agents}
mcp=$agents_dir/mcp.json
state_dir=${HINDSIGHT_STATE_DIR:-${XDG_STATE_HOME:-$home/.local/state}/agent-engineering-template}
manifest=$state_dir/hindsight-owned.json
server_name=hindsight

say() { printf '%s\n' "$*"; }
die() { printf '%s\n' "$1" >&2; exit "${2:-1}"; }

usage() {
  cat <<'TXT'
Hindsight is an optional long-term memory service for agents.

  status [--json]     server, MCP entry, readiness
  doctor              prerequisites for a local server
  serve [--dry-run]   run the local stack: Postgres, pgvector, the model
  setup [--apply]     write the MCP entry into ~/.agents/mcp.json
  remove [--apply]    delete the entry this template wrote, nothing else

Options:
  --url <url>         API base, default http://127.0.0.1:8888
  --bank <id>         memory bank, default coding-agent::<repo dir>
  --force             replace a `hindsight` entry this template does not own
  --chunks            with serve: skip model extraction on a slow CPU

Environment: HINDSIGHT_API_URL, HINDSIGHT_API_TOKEN, HINDSIGHT_BANK_ID,
HINDSIGHT_AGENTS_DIR, HINDSIGHT_STATE_DIR.
TXT
}

server_code() {
  local code
  code=$(curl -s -m 2 -o /dev/null -w '%{http_code}' "$api_url/health" 2>/dev/null) || code=000
  if [ "$code" = 000 ]; then
    code=$(curl -s -m 2 -o /dev/null -w '%{http_code}' "$api_url/" 2>/dev/null) || code=000
  fi
  printf '%s' "$code"
}

server_state() {
  if ! command -v curl >/dev/null 2>&1; then
    printf 'no-curl'
    return 0
  fi
  case $(server_code) in
    ''|000) printf 'unreachable' ;;
    2*|3*|401|403) printf 'listening' ;;
    *) printf 'unexpected' ;;
  esac
}

# One source of truth for the entry this template writes.
entry_env() {
  HINDSIGHT_ENTRY_URL="$api_url/mcp/$bank/" HINDSIGHT_ENTRY_TOKEN="$token"
  export HINDSIGHT_ENTRY_URL HINDSIGHT_ENTRY_TOKEN
}

# mcp_merge <check|apply> [force]. Exit 0 changed, 10 unchanged, 2 refused, 1 error.
mcp_merge() {
  local mode=$1 force=${2:-0}
  entry_env
  HINDSIGHT_MCP_PATH="$mcp" HINDSIGHT_MCP_NAME="$server_name" \
  HINDSIGHT_MANIFEST="$manifest" HINDSIGHT_MODE="$mode" HINDSIGHT_FORCE="$force" \
  python3 - <<'PY'
import json, os, sys

path = os.environ["HINDSIGHT_MCP_PATH"]
name = os.environ["HINDSIGHT_MCP_NAME"]
manifest = os.environ["HINDSIGHT_MANIFEST"]
mode = os.environ["HINDSIGHT_MODE"]
force = os.environ["HINDSIGHT_FORCE"] == "1"

entry = {"type": "http", "url": os.environ["HINDSIGHT_ENTRY_URL"]}
token = os.environ.get("HINDSIGHT_ENTRY_TOKEN") or ""
if token:
    entry["headers"] = {"Authorization": "Bearer " + token}

owned = None
try:
    with open(manifest, encoding="utf-8") as fh:
        owned = json.load(fh)["mcp"]["entry"]
except (OSError, KeyError, json.JSONDecodeError):
    owned = None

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

current = servers.get(name)
if current == entry:
    if mode == "apply" and owned != entry:
        os.makedirs(os.path.dirname(manifest) or ".", exist_ok=True)
        with open(manifest, "w", encoding="utf-8") as fh:
            json.dump({"mcp": {"path": path, "name": name, "entry": entry},
                       "written": os.environ.get("HINDSIGHT_STAMP", "")}, fh, indent=2)
            fh.write("\n")
        os.chmod(manifest, 0o600)
        print("mcp: entry matches and is now recorded")
        sys.exit(0)
    print("mcp: entry matches")
    sys.exit(10)
if current is not None and not force and owned != current:
    print("mcp: a different " + name + " entry exists and this template does not own it", file=sys.stderr)
    print("mcp: entry left unchanged: " + json.dumps(current, sort_keys=True), file=sys.stderr)
    print("mcp: pass --force to replace it", file=sys.stderr)
    sys.exit(2)
if mode != "apply":
    if current is not None:
        print("mcp: would replace the existing " + name + " entry")
    print("mcp: would set " + name + " -> " + entry["url"])
    sys.exit(0)
servers[name] = entry
os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
mode_bits = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o600
backup = path + ".hindsight-backup"
if os.path.exists(path) and not os.path.exists(backup):
    try:
        with open(path, encoding="utf-8") as src, open(backup, "w", encoding="utf-8") as dst:
            dst.write(src.read())
        os.chmod(backup, mode_bits)
    except OSError as exc:
        print(f"mcp: cannot back up {path}: {exc}", file=sys.stderr)
        sys.exit(1)
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.chmod(tmp, mode_bits)
os.replace(tmp, path)
print("mcp: wrote " + name + " server")
PY
}

# mcp_state prints: absent | invalid | match | differs | other
mcp_state() {
  entry_env
  HINDSIGHT_MCP_PATH="$mcp" HINDSIGHT_MCP_NAME="$server_name" python3 - <<'PY'
import json, os, sys

path = os.environ["HINDSIGHT_MCP_PATH"]
name = os.environ["HINDSIGHT_MCP_NAME"]
entry = {"type": "http", "url": os.environ["HINDSIGHT_ENTRY_URL"]}
token = os.environ.get("HINDSIGHT_ENTRY_TOKEN") or ""
if token:
    entry["headers"] = {"Authorization": "Bearer " + token}
if not os.path.exists(path):
    print("absent")
    sys.exit(0)
try:
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    data = json.loads(text) if text.strip() else {}
except (OSError, json.JSONDecodeError):
    print("invalid")
    sys.exit(0)
servers = data.get("mcpServers") if isinstance(data, dict) else None
if not isinstance(servers, dict) or name not in servers:
    print("absent")
    sys.exit(0)
current = servers[name]
if current == entry:
    print("match")
elif isinstance(current, dict) and current.get("type") == "http" and current.get("url"):
    print("differs")
else:
    print("other")
PY
}

write_manifest() {
  entry_env
  HINDSIGHT_MANIFEST="$manifest" HINDSIGHT_MCP_PATH="$mcp" HINDSIGHT_MCP_NAME="$server_name" \
  HINDSIGHT_STAMP="$(date -u +%Y%m%dT%H%M%SZ)" python3 - <<'PY'
import json, os

entry = {"type": "http", "url": os.environ["HINDSIGHT_ENTRY_URL"]}
token = os.environ.get("HINDSIGHT_ENTRY_TOKEN") or ""
if token:
    entry["headers"] = {"Authorization": "Bearer " + token}
path = os.environ["HINDSIGHT_MANIFEST"]
data = {"mcp": {"path": os.environ["HINDSIGHT_MCP_PATH"],
                "name": os.environ["HINDSIGHT_MCP_NAME"],
                "entry": entry},
        "written": os.environ["HINDSIGHT_STAMP"]}
os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.chmod(tmp, 0o600)
os.replace(tmp, path)
PY
}

readiness() {
  local server=$1 state=$2
  case $state in
    absent|invalid) printf '%s' "$state" ;;
    differs|other) printf 'differs' ;;
    match)
      if [ "$server" = listening ]; then
        printf 'http-only'
      else
        printf 'unreachable'
      fi
      ;;
    *) printf 'unknown' ;;
  esac
}

print_desktop_gap() {
  say ""
  say "Freebuff Desktop loads stdio MCP servers only. This entry works in the"
  say "Freebuff CLI and SDK. Start the server, then use the CLI until Desktop"
  say "can load an HTTP entry."
}

cmd_status() {
  local json=0
  [ "${1:-}" = "--json" ] && json=1
  local server state ready cred="unset"
  if [ -n "$token" ]; then
    cred="set"
  fi
  server=$(server_state)
  state=$(mcp_state)
  ready=$(readiness "$server" "$state")
  if [ "$json" -eq 1 ]; then
    HINDSIGHT_SERVER="$server" HINDSIGHT_MCP="$state" HINDSIGHT_READY="$ready" \
    HINDSIGHT_BANK="$bank" HINDSIGHT_URL="$api_url" HINDSIGHT_TRANSPORT=http \
    HINDSIGHT_CRED="$cred" python3 -c '
import json, os
print(json.dumps({
    "service": "hindsight",
    "harness": "freebuff",
    "transport": os.environ["HINDSIGHT_TRANSPORT"],
    "server": os.environ["HINDSIGHT_SERVER"],
    "mcp": os.environ["HINDSIGHT_MCP"],
    "readiness": os.environ["HINDSIGHT_READY"],
    "bank": os.environ["HINDSIGHT_BANK"],
    "url": os.environ["HINDSIGHT_URL"],
    "token": os.environ["HINDSIGHT_CRED"],
    "desktop": "stdio-only",
}, indent=2))'
    return 0
  fi
  say "service    hindsight"
  say "harness    freebuff (MCP, HTTP entry)"
  say "server     $server ($api_url)"
  say "mcp entry  $state ($mcp)"
  say "bank       $bank"
  say "token      $cred"
  say "readiness  $ready"
  case $ready in
    http-only) say "note       Desktop loads stdio only; the CLI reads this entry" ;;
    unreachable) say "next       start the server, then run: ./bin/tpl hindsight status" ;;
    differs) say "next       the entry is not the one this template writes; setup shows the difference" ;;
    invalid) say "next       fix the JSON in $mcp before setup can merge into it" ;;
    *) say "next       ./bin/tpl hindsight setup --apply" ;;
  esac
}

cmd_doctor() {
  local problems=0 server port
  server=$(server_state)
  say "hindsight doctor"
  if command -v curl >/dev/null 2>&1; then say "  ok   curl"; else say "  fail curl"; problems=1; fi
  if command -v docker >/dev/null 2>&1; then
    if docker info >/dev/null 2>&1; then say "  ok   docker daemon"; else say "  warn docker installed, daemon not running"; fi
  elif command -v podman >/dev/null 2>&1; then
    say "  ok   podman"
  else
    say "  info no container runtime; the local pip path needs none"
  fi
  if command -v hindsight-api >/dev/null 2>&1; then
    say "  ok   hindsight-api on PATH (local model path)"
  else
    say "  info no hindsight-api; see docs/agents/hindsight.md for the local recipe"
  fi
  if [ -f "$home/.codex/auth.json" ]; then
    say "  ok   codex credentials (provider openai-codex needs no key)"
  else
    say "  info no codex credentials"
  fi
  if [ -n "$token" ]; then say "  ok   HINDSIGHT_API_TOKEN set"; else say "  info HINDSIGHT_API_TOKEN unset (fine for a local server without auth)"; fi
  say "  info api url $api_url"
  say "  info server $server"
  say "  info mcp entry $(mcp_state) in $mcp"
  port=$(port_state "$api_url")
  if [ -n "$port" ]; then
    say "  info port $port"
  fi
  if [ "$problems" -eq 1 ]; then
    return 1
  fi
  say "done: nothing above blocks a local server"
}

port_state() {
  local url=$1 port
  port=${url##*:}
  port=${port%%/*}
  case $port in
    ''|*[!0-9]*) return 0 ;;
  esac
  if (ss -ltn 2>/dev/null || true) | grep -q ":$port "; then
    printf '%s in use' "$port"
  else
    printf '%s free' "$port"
  fi
}

parse_setup_args() {
  apply=0
  force=0
  while [ $# -gt 0 ]; do
    case $1 in
      --apply) apply=1 ;;
      --force) force=1 ;;
      --url)
        [ $# -ge 2 ] || die "--url needs a value" 2
        shift
        api_url=${1%/}
        ;;
      --bank)
        [ $# -ge 2 ] || die "--bank needs a value" 2
        shift
        bank=$1
        ;;
      -h|--help) usage; exit 0 ;;
      *) die "unknown option: $1" 2 ;;
    esac
    shift
  done
}

cmd_setup() {
  local apply force
  parse_setup_args "$@"
  say "hindsight setup (bank $bank)"
  say "  config $mcp"
  local code=0
  if [ "$apply" -eq 1 ]; then
    mcp_merge apply "$force" || code=$?
  else
    mcp_merge check "$force" || code=$?
  fi
  case $code in
    0)
      if [ "$apply" -eq 1 ]; then
        write_manifest
        say "  manifest $manifest (mode 600)"
      fi
      ;;
    10) say "  unchanged" ;;
    2) die "setup refused: another hindsight entry exists. Re-run with --force to replace it." 2 ;;
    *) die "setup failed" 2 ;;
  esac
  say ""
  say "Start a fully local server when you need one (no Docker, no key):"
  say "  uv tool install --python 3.12 'hindsight-api-slim[local-llm,local-onnx,embedded-db]'"
  say "  env -u PORT hindsight-api --host 127.0.0.1 --port 8888"
  say "  (a PORT variable in the shell overrides llama.cpp's port; unset it)"
  say "Full recipe, including the database fallback: docs/agents/hindsight.md"
  print_desktop_gap
}

# Rebuild the local stack on a new machine with one command. Foreground:
# Ctrl+C stops the server and any Postgres this script started.
cmd_serve() {
  local dry=0 chunks=0 pgdir pgport apiport pgbin started_pg=0
  pgdir=${HINDSIGHT_PG_DIR:-$home/.local/share/hindsight-pg}
  pgport=${HINDSIGHT_PG_PORT:-54329}
  apiport=${HINDSIGHT_API_PORT:-8888}
  while [ $# -gt 0 ]; do
    case $1 in
      --dry-run) dry=1 ;;
      --chunks) chunks=1 ;;
      -h|--help) usage; return 0 ;;
      *) die "unknown option: $1" 2 ;;
    esac
    shift
  done
  pgbin=
  for d in "$home"/.pg0/installation/*/bin; do
    if [ -x "$d/postgres" ]; then
      pgbin=$d
    fi
  done
  if [ -z "$pgbin" ]; then
    pgbin=$home/.pg0/installation/18.7.0/bin
  fi
  say "hindsight serve"
  if [ "$dry" -eq 0 ] && ! command -v hindsight-api >/dev/null 2>&1; then
    say "  missing hindsight-api. Install it first:"
    say "  uv tool install --python 3.12 'hindsight-api-slim[local-llm,local-onnx,embedded-db]'"
    return 4
  fi
  if [ "$dry" -eq 0 ] && [ ! -x "$pgbin/postgres" ]; then
    say "  missing Postgres under $home/.pg0. Install hindsight-api first; it fetches it."
    return 4
  fi
  say "  postgres  $pgdir on port $pgport"
  say "  server    http://127.0.0.1:$apiport"
  say "  model     llamacpp, downloaded on first run"
  if [ "$chunks" -eq 1 ]; then
    say "  retain    chunks (no model extraction)"
  fi
  if [ "$dry" -eq 1 ]; then
    say ""
    say "would run:"
    say "  $pgbin/initdb -D $pgdir --auth=trust -U hindsight   # only when missing"
    say "  $pgbin/pg_ctl -D $pgdir -l /tmp/hs-pg.log -o \"-p $pgport -k /tmp -c listen_addresses=127.0.0.1\" start"
    say "  $pgbin/createdb -h 127.0.0.1 -p $pgport -U hindsight hindsight"
    say "  $pgbin/psql ... -c 'CREATE EXTENSION IF NOT EXISTS vector;'"
    say "  env -u PORT hindsight-api --host 127.0.0.1 --port $apiport"
    return 0
  fi
  server_pid=
  data_dir=
  stop_all() {
    if [ -n "$server_pid" ] && kill -0 "$server_pid" 2>/dev/null; then
      kill -TERM "$server_pid" 2>/dev/null
      for _ in 1 2 3 4 5; do
        kill -0 "$server_pid" 2>/dev/null || break
        sleep 1
      done
      kill -KILL "$server_pid" 2>/dev/null
    fi
    pkill -f "llama_cpp.server --model $home/.hindsight/models" 2>/dev/null || true
    if [ "$started_pg" -eq 1 ]; then
      "$pgbin/pg_ctl" -D "$pgdir" stop -m fast >/dev/null 2>&1
    fi
  }
  if "$pgbin/pg_isready" -h 127.0.0.1 -p "$pgport" >/dev/null 2>&1; then
    data_dir=$("$pgbin/psql" -h 127.0.0.1 -p "$pgport" -U hindsight -d postgres \
      -tAc 'SHOW data_directory' 2>/dev/null)
    if [ -z "$data_dir" ] || [ "$(realpath "$data_dir" 2>/dev/null)" != "$(realpath "$pgdir" 2>/dev/null)" ]; then
      die "port $pgport belongs to another Postgres (${data_dir:-unknown}). Set HINDSIGHT_PG_PORT." 5
    fi
  fi
  if [ ! -d "$pgdir" ]; then
    say "initialising the database"
    "$pgbin/initdb" -D "$pgdir" --auth=trust -U hindsight >/tmp/hs-initdb.log 2>&1 \
      || die "initdb failed; see /tmp/hs-initdb.log"
  fi
  if ! "$pgbin/pg_isready" -h 127.0.0.1 -p "$pgport" >/dev/null 2>&1; then
    say "starting Postgres"
    "$pgbin/pg_ctl" -D "$pgdir" -l /tmp/hs-pg.log \
      -o "-p $pgport -k /tmp -c listen_addresses=127.0.0.1" start >/dev/null 2>&1 \
      || die "Postgres did not start; see /tmp/hs-pg.log"
    started_pg=1
  fi
  trap 'stop_all' EXIT
  trap 'exit 130' INT TERM
  if ! "$pgbin/psql" -h 127.0.0.1 -p "$pgport" -U hindsight -d postgres -tAc \
      "SELECT 1 FROM pg_database WHERE datname='hindsight'" 2>/dev/null | grep -q 1; then
    "$pgbin/createdb" -h 127.0.0.1 -p "$pgport" -U hindsight hindsight \
      || die "createdb failed; see /tmp/hs-pg.log"
  fi
  if ! "$pgbin/psql" -h 127.0.0.1 -p "$pgport" -U hindsight -d hindsight \
      -c 'CREATE EXTENSION IF NOT EXISTS vector;' >/dev/null 2>&1; then
    say ""
    say "The vector extension is missing. Build it against this Postgres:"
    say "  git clone --depth 1 https://github.com/pgvector/pgvector.git /tmp/pgvector-src"
    say "  make -C /tmp/pgvector-src PG_CONFIG=$pgbin/pg_config install"
    exit 3
  fi
  serve_env=(env -u PORT
    HINDSIGHT_API_DATABASE_URL="postgresql://hindsight@127.0.0.1:$pgport/hindsight"
    HINDSIGHT_API_LLM_PROVIDER=llamacpp
    HINDSIGHT_API_LLAMACPP_GPU_LAYERS=0
    HINDSIGHT_API_LLAMACPP_CONTEXT_SIZE=4096
    HINDSIGHT_API_EMBEDDINGS_PROVIDER=onnx
    HINDSIGHT_API_RERANKER_PROVIDER=rrf)
  if [ "$chunks" -eq 1 ]; then
    serve_env+=(HINDSIGHT_API_RETAIN_EXTRACTION_MODE=chunks)
  fi
  "${serve_env[@]}" hindsight-api --host 127.0.0.1 --port "$apiport" >>/tmp/hs-api.log 2>&1 &
  server_pid=$!
  code=000
  for _ in $(seq 1 40); do
    if ! kill -0 "$server_pid" 2>/dev/null; then
      break
    fi
    code=$(curl -s -m 2 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$apiport/health")
    [ "$code" = 200 ] && break
    sleep 3
  done
  if [ "$code" != 200 ]; then
    say "server did not answer. Last log lines:"
    tail -5 /tmp/hs-api.log >&2 || true
    exit 1
  fi
  say "serving on http://127.0.0.1:$apiport. Ctrl+C stops the server and this Postgres."
  wait "$server_pid"
}

cmd_remove() {
  local apply=0 rc=0
  while [ $# -gt 0 ]; do
    case $1 in
      --apply) apply=1 ;;
      -h|--help) usage; return 0 ;;
      *) die "unknown option: $1" 2 ;;
    esac
    shift
  done
  [ -f "$manifest" ] || die "no ownership record at $manifest; nothing to remove"
  if [ "$apply" -eq 0 ]; then
    say "would remove the hindsight entry recorded in $manifest"
    return 0
  fi
  HINDSIGHT_MCP_PATH="$mcp" HINDSIGHT_MANIFEST="$manifest" python3 - <<'PY'
import json, os, sys

path = os.environ["HINDSIGHT_MCP_PATH"]
manifest = os.environ["HINDSIGHT_MANIFEST"]
try:
    with open(manifest, encoding="utf-8") as fh:
        owned = json.load(fh)["mcp"]
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, KeyError, json.JSONDecodeError) as exc:
    print(f"remove: cannot read state: {exc}", file=sys.stderr)
    sys.exit(1)
servers = data.get("mcpServers") or {}
entry = servers.get(owned["name"])
if entry is None:
    print("remove: entry already absent")
    sys.exit(0)
if entry != owned["entry"]:
    print("remove: entry changed since setup; left in place", file=sys.stderr)
    sys.exit(1)
del servers[owned["name"]]
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.chmod(tmp, os.stat(path).st_mode & 0o777)
os.replace(tmp, path)
print("remove: deleted the hindsight entry")
PY
  rc=$?
  if [ "$rc" -eq 0 ]; then
    rm -f "$manifest"
    say "  manifest removed"
  fi
  return "$rc"
}

command=${1:-help}
shift || true
case "$command" in
  help|-h|--help) usage ;;
  status) cmd_status "${1:-}" ;;
  doctor) cmd_doctor ;;
  serve) cmd_serve "$@" ;;
  setup) cmd_setup "$@" ;;
  remove) cmd_remove "$@" ;;
  *) usage; exit 2 ;;
esac
