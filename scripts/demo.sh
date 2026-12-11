#!/usr/bin/env bash
# Local trial: copy the template to a temp child, start the Pilot, run the child gate.
# No GitHub writes, no push. The demo folder is kept for inspection.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
project="$work/project"
mkdir -p "$project" "$work/bin"
if [ "${TPL_DEMO_CLEAN:-0}" = "1" ]; then
  trap 'rm -rf "$work"' EXIT
fi
printf '#!/bin/sh\nexit 1\n' > "$work/bin/gh"
chmod +x "$work/bin/gh"

(cd "$root" && tar --exclude=.git --exclude=docs/automation/state.md -cf - .) |
  (cd "$project" && tar -xf -)
cd "$project" || exit 1
git init -q
git config user.email demo@example.com
git config user.name Demo
git add -A
git commit -qm "demo baseline"
git remote add origin https://github.com/demo/agent-demo.git

export PATH="$work/bin:$PATH"
./scripts/pilot.sh start --title "Demo Project" --purpose "Try the template locally"
./bin/tpl check
printf '\nDemo project: %s\n' "$project"
printf 'The child gate passed; the Pilot record is ready. No GitHub writes; no push.\n'
