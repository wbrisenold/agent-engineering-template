#!/usr/bin/env bash
# The README seven-phase path runs, in order, on a fresh child repository.
set -uo pipefail
export LAST30DAYS_ALLOW_FIXTURE=1
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

fake_home="$work/home"
fake_bin="$work/bin"
mkdir -p "$fake_home" "$fake_bin"
printf '#!/bin/sh\nexit 1\n' >"$fake_bin/gh"
chmod +x "$fake_bin/gh"
run_in() {
  local dir=$1
  shift
  (cd "$dir" && HOME="$fake_home" PATH="$fake_bin:$PATH" "$@")
}

repo="$work/child"
mkdir -p "$repo"
(cd "$root" && tar --exclude=.git -cf - .) | tar -xf - -C "$repo"
rm -f "$repo/docs/automation/state.md"
git -C "$repo" init -q
git -C "$repo" add -A
git -C "$repo" -c user.name=test -c user.email=test@example.com commit -qm init
git -C "$repo" remote add origin git@github.com:testuser/path-project.git
state="$repo/docs/automation/state.md"

steps=0
run_in "$repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1 && steps=$((steps + 1))
run_in "$repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1 && steps=$((steps + 1))

printf '# Brief\n\nSource: https://example.com/market\nOne view of the schedule.\n' >"$work/fixture.md"
run_in "$repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$work/fixture.md" >/dev/null 2>&1 && steps=$((steps + 1))

cat >"$repo/docs/automation/grill-summary.md" <<'MD'
## Problem
Shift workers cannot see their schedule in one place.
## Objectives
Give one clear view of the next shift.
## Stories
As a shift worker, I want to see my next shift quickly.
## Requirements
A web app with a local-first schedule view.
## Constraints
It works offline and stores no credentials.
## Acceptance criteria
A worker can open the app and see the next shift.
## Exclusions
No payroll and no messaging.
## Risks
Time zones can show the wrong day.
## Research brief
Source: https://example.com/market
Workers lose time when schedules are split across tools.
MD
run_in "$repo" ./scripts/pilot.sh grill-done --text "$(cat "$repo/docs/automation/grill-summary.md")" --source "$work/missing" --skip >/dev/null 2>&1 &&
  steps=$((steps + 1))
run_in "$repo" ./scripts/pilot.sh phase spec >/dev/null 2>&1 && steps=$((steps + 1))

printf '| Shift board | The agreed view of upcoming shifts. |\n' >>"$repo/GLOSSARY.md"
cat >"$repo/docs/automation/spec.md" <<'MD'
## Problem
Shift workers cannot see their schedule in one place.
## Objectives
Give one clear view of the next shift.
## Stories
As a shift worker, I want to see my next shift quickly.
## Requirements
A web app with a local-first Shift board.
## Constraints
It works offline and stores no credentials.
## Acceptance criteria
A worker can open the app and see the next shift.
## Exclusions
No payroll and no messaging.
## Risks
Time zones can show the wrong day.
MD
run_in "$repo" ./scripts/pilot.sh spec --text "$(cat "$repo/docs/automation/spec.md")" >/dev/null 2>&1 &&
  steps=$((steps + 1))
run_in "$repo" ./scripts/pilot.sh spec --approve >/dev/null 2>&1 && steps=$((steps + 1))

cat >"$work/tickets.md" <<'MD'
## 01 Build the shift list
### What to build
A worker can see the next shift.
### Acceptance criteria
- The next shift appears.
### Blocked by
- none

## 02 Add the date filter
### What to build
A worker can filter by date.
### Acceptance criteria
- A selected date changes the list.
### Blocked by
- 01
MD
run_in "$repo" ./scripts/pilot.sh tickets --text "$(cat "$work/tickets.md")" >/dev/null 2>&1 &&
  steps=$((steps + 1))
run_in "$repo" ./scripts/pilot.sh tickets --approve >/dev/null 2>&1 && steps=$((steps + 1))

git -C "$repo" add -A
git -C "$repo" -c user.name=test -c user.email=test@example.com commit -qm "spec and tickets"
run_in "$repo" ./scripts/pilot.sh implement >/dev/null 2>&1 && steps=$((steps + 1))
printf '\nImplemented by the path test.\n' >>"$repo/README.md"
printf '#!/bin/sh\nexit 0\n' >"$repo/bin/tpl"
run_in "$repo" ./scripts/pilot.sh implement --done >/dev/null 2>&1 && steps=$((steps + 1))
run_in "$repo" ./scripts/pilot.sh review --text "README.md:1 low: Add the path test note." --approve >/dev/null 2>&1 &&
  steps=$((steps + 1))
run_in "$repo" ./scripts/pilot.sh retro --text "The path drifted; the path test is now a gate check that runs every command." --done >/dev/null 2>&1 &&
  steps=$((steps + 1))

readme_path=$(sed -n '/A new project runs all seven phases in order:/,/^```$/p' "$root/README.md" |
  sed -n 's/.*pilot\.sh \([a-z-]*\).*/\1/p' | paste -sd' ' -)
executed_path='start phase research grill-done phase spec spec tickets tickets implement review retro'
if [ "$steps" -eq 13 ] && [ "$readme_path" = "$executed_path" ] &&
  [ "$(sed -n 's/^Phase: //p' "$state")" = done ]; then
  ok "the documented seven-phase path runs in order"
else
  bad "the documented seven-phase path runs in order"
  printf 'steps=%s/13\nreadme=%s\nexecuted=%s\n' "$steps" "$readme_path" "$executed_path"
  sed -n '1,12p' "$state" 2>/dev/null
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
