#!/usr/bin/env bash
# Build is the caller's job (bin/tpl open). This starts the newest binary.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"
if [ -f config/project.env ]; then
  # shellcheck disable=SC1091
  . config/project.env
fi
if [ -z "${RUN_CMD:-}" ]; then
  printf 'RUN_CMD is not set. Add the launch command to config/project.env.\n'
  exit 0
fi
log="${TMPDIR:-/tmp}/tpl-run-$(date +%s).log"
nohup bash -c "$RUN_CMD" >"$log" 2>&1 &
pid=$!
sleep 2
if kill -0 "$pid" 2>/dev/null; then
  printf 'Started: %s\nPID: %s\nLog: %s\n' "$RUN_CMD" "$pid" "$log"
else
  printf 'Failed to stay running: %s\nLog: %s\n' "$RUN_CMD" "$log"
  tail -20 "$log" || true
  exit 1
fi
