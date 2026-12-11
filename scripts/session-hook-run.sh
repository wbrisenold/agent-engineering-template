#!/bin/sh
# Session-start hook wrapper. Never block or fail a session.
root=${1:-.}
cd "$root" 2>/dev/null || exit 0
if command -v timeout >/dev/null 2>&1; then
  timeout 5 ./scripts/session-start.sh 2>/dev/null || true
else
  ./scripts/session-start.sh 2>/dev/null || true
fi
exit 0
