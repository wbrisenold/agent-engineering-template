#!/usr/bin/env bash
# Offline checks for Pilot phase and start-doc drift.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

make_fixture() {
  local dir=$1
  rm -rf "$dir"
  mkdir -p "$dir/scripts" "$dir/docs/agents" "$dir/config"
  cp "$root/scripts/pilot.sh" "$root/scripts/pilot-commands.sh" \
    "$root/scripts/init-repo.sh" "$dir/scripts/"
  cp "$root/docs/agents/pilot.md" "$dir/docs/agents/"
  cp "$root/AGENTS.md" "$root/README.md" "$dir/"
  cp "$root/docs/getting-started.md" "$root/docs/beginner-guide.md" "$dir/docs/"
  cp "$root/config/project.env.example" "$dir/config/"
}

fixture="$work/repo"
make_fixture "$fixture"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  ok "a fresh tree with no record passes the drift check"
else
  bad "a fresh tree with no record passes the drift check"
fi

make_fixture "$fixture"
sed -i 's/setup → grill → spec → tickets → implement → review → retro → done/setup → grill → spec → tickets → implement → retro → done/' "$fixture/docs/agents/pilot.md"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  bad "a missing phase fails the drift check"
else
  ok "a missing phase fails the drift check"
fi

make_fixture "$fixture"
sed -i 's/setup → grill → spec → tickets → implement → review → retro → done/setup → grill → spec → tickets → implement → review → retro → done → prototype/' "$fixture/docs/agents/pilot.md"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  bad "an extra phase fails the drift check"
else
  ok "an extra phase fails the drift check"
fi

make_fixture "$fixture"
sed -i 's/Say "hello" or "start"/Say "start"/' "$fixture/AGENTS.md"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  bad "a missing trigger word fails the drift check"
else
  ok "a missing trigger word fails the drift check"
fi

make_fixture "$fixture"
sed -i 's/The Pilot owns the start/The agent owns the start/' "$fixture/AGENTS.md"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  bad "a missing Pilot entry point fails the drift check"
else
  ok "a missing Pilot entry point fails the drift check"
fi

make_fixture "$fixture"
sed -i '/docs\/agents\/pilot.md/d' "$fixture/README.md"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  bad "a start doc without the Pilot link fails the drift check"
else
  ok "a start doc without the Pilot link fails the drift check"
fi

make_fixture "$fixture"
sed -i '/Manual equivalent/,$d' "$fixture/docs/getting-started.md"
if (cd "$fixture" && ./scripts/pilot.sh check >/dev/null 2>&1); then
  bad "a missing manual setup path fails the drift check"
else
  ok "a missing manual setup path fails the drift check"
fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
