#!/usr/bin/env bash
# Show the active record at session start. Writes nothing.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
state=${TPL_STATE:-$root/docs/automation/state.md}
if [ -f "$state" ] && grep -q '^Mode: pilot' "$state"; then
  exec "$root/scripts/pilot.sh" resume
fi
if [ -f "$state" ]; then
  exec "$root/scripts/checkpoint.sh" check
fi
printf 'No checkpoint. Start with scripts/pilot.sh start or scripts/checkpoint.sh write.\n'
