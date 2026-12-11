#!/usr/bin/env bash
# Session start: Pilot record first, normal checkpoint second, empty last.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
mkdir -p "$sandbox/scripts" "$sandbox/docs/automation"
cp "$root/scripts/session-start.sh" "$sandbox/scripts/"
printf '#!/usr/bin/env bash\nprintf "pilot-resume\\n"\n' > "$sandbox/scripts/pilot.sh"
printf '#!/usr/bin/env bash\nprintf "checkpoint-check\\n"\n' > "$sandbox/scripts/checkpoint.sh"
chmod +x "$sandbox/scripts/session-start.sh" "$sandbox/scripts/pilot.sh" "$sandbox/scripts/checkpoint.sh"

printf 'Mode: pilot\nPhase: grill\n' > "$sandbox/docs/automation/state.md"
if [ "$("$sandbox/scripts/session-start.sh")" != "pilot-resume" ]; then
  printf 'Pilot record did not take priority\n' >&2
  exit 1
fi

printf 'Task: normal task\nNext: do it\n' > "$sandbox/docs/automation/state.md"
if [ "$("$sandbox/scripts/session-start.sh")" != "checkpoint-check" ]; then
  printf 'normal checkpoint did not reach checkpoint.sh\n' >&2
  exit 1
fi

rm -f "$sandbox/docs/automation/state.md"
if ! "$sandbox/scripts/session-start.sh" | grep -q 'No checkpoint'; then
  printf 'empty state did not report no checkpoint\n' >&2
  exit 1
fi
printf 'session-start tests passed\n'
