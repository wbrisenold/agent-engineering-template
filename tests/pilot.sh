#!/usr/bin/env bash
# Offline fixtures for scripts/pilot.sh. No network, no real HOME.
set -uo pipefail
export LAST30DAYS_ALLOW_FIXTURE=1
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

pilot="$root/scripts/pilot.sh"
[ -x "$pilot" ] || { printf 'FAIL scripts/pilot.sh is not executable\n'; exit 1; }
template_slug=$(sed -n 's/^old_slug=//p' "$root/scripts/init-repo.sh")
[ -n "$template_slug" ] || { printf 'FAIL cannot read the template slug\n'; exit 1; }

fake_home="$work/home"
fake_bin="$work/bin"
mkdir -p "$fake_home" "$fake_bin"
printf '#!/bin/sh\nexit 1\n' >"$fake_bin/gh"
chmod +x "$fake_bin/gh"

run() { HOME="$fake_home" PATH="$fake_bin:$PATH" "$@"; }
run_in() {
  local dir=$1
  shift
  (cd "$dir" && HOME="$fake_home" PATH="$fake_bin:$PATH" "$@")
}

copy_from() {
  local src=$1 dest=$2
  mkdir -p "$dest"
  (cd "$src" && tar --exclude=.git -cf - .) | tar -xf - -C "$dest"
  rm -f "$dest/docs/automation/state.md"
  git -C "$dest" init -q
  git -C "$dest" add -A
  git -C "$dest" -c user.name=test -c user.email=test@example.com commit -qm init
}
copy_repo() { copy_from "$root" "$1"; }

grill_summary() {
  cat <<'MD'
## Problem
Shift workers cannot see their schedule in one place.
## Objectives
Give one clear view of the next shift.
## Stories
As a shift worker, I want to see my next shift quickly.
## Requirements
A web app for shift workers with a local-first schedule view.
## Constraints
It works offline and stores no credentials.
## Acceptance criteria
A worker can open the app and see the next shift.
## Exclusions
No payroll and no messaging.
## Risks
Time zones can show the wrong day.
## Research brief
Source: https://example.com/research
Workers lose time when schedules are split across tools.
MD
}

positives=(
  "hello" "hi" "hey" "hiya" "howdy" "yo" "greetings" "good morning"
  "what's up" "hello there" "start" "begin" "initialize" "set up" "setup"
  "bootstrap" "new project" "start a project" "start this project"
  "let's go" "let's start" "get started" "I want to build a sleep tracker"
  "can we start?" "kick off" "initialize this repository"
)
negatives=(
  "fix the login bug" "add a button" "why does the build fail" "run the tests"
  "start the server" "start the app" "start the build" "start the dev server"
  "set up the database" "initialize the database" "bootstrap the app"
  "I want to start the server" "can we start the server" "kick off the build"
)

detect_ok=0
for message in "${positives[@]}"; do
  if ! run "$pilot" detect "$message" >/dev/null 2>&1; then
    detect_ok=1
    printf '     missed: %s\n' "$message"
  fi
done
if [ "$detect_ok" -eq 0 ]; then ok "start detection accepts ${#positives[@]} phrases"; else bad "start detection accepts phrases"; fi

detect_ok=0
for message in "${negatives[@]}"; do
  if run "$pilot" detect "$message" >/dev/null 2>&1; then
    detect_ok=1
    printf '     false positive: %s\n' "$message"
  fi
done
if [ "$detect_ok" -eq 0 ]; then ok "start detection rejects normal requests"; else bad "start detection rejects normal requests"; fi

repo="$work/child"
copy_repo "$repo"
git -C "$repo" remote add origin git@github.com:testuser/control-center.git
out=$(run_in "$repo" ./scripts/pilot.sh start --title "Control Center" --purpose "Operations" 2>&1)
rc=$?
state="$repo/docs/automation/state.md"
if [ "$rc" -eq 0 ] && [ "$(head -1 "$repo/README.md")" = "# Control Center" ] &&
  grep -q '^Harness: ' <<<"$out" &&
  grep -q '^Mode: pilot$' "$state" && grep -q '^Phase: setup$' "$state" &&
  grep -q '^Task: Pilot: Control Center$' "$state" &&
  grep -q '^Requirements: .*what kind of project this is' "$state" &&
  grep -q '^Requirements: .*grill-done' "$state" &&
  grep -q '^Next: .*setup-matt-pocock-skills' "$state"; then
  ok "fresh start runs the setup and writes the record"
else
  bad "fresh start runs the setup and writes the record"
  printf '%s\n' "$out"
fi

if grep -q 'Phase: setup' <<<"$out" &&
  grep -q 'GitHub steps are pending' <<<"$out" &&
  ! grep -q 'Next question' <<<"$out"; then
  ok "greeting shows the phase and pending steps, without a premature question"
else
  bad "greeting shows the phase and pending steps, without a premature question"
  printf '%s\n' "$out"
fi

adopt_repo="$work/adopt-child"
copy_repo "$adopt_repo"
before_readme=$(cksum <"$adopt_repo/README.md")
if out=$(run_in "$adopt_repo" ./scripts/pilot.sh adopt --task "Existing app" 2>&1) &&
  grep -q '^Mode: pilot$' "$adopt_repo/docs/automation/state.md" &&
  grep -q '^Phase: implement$' "$adopt_repo/docs/automation/state.md" &&
  grep -q '^Evidence: tracked files at HEAD ' "$adopt_repo/docs/automation/state.md" &&
  grep -q '^Next: ' "$adopt_repo/docs/automation/state.md" &&
  [ "$before_readme" = "$(cksum <"$adopt_repo/README.md")" ] &&
  run_in "$adopt_repo" ./scripts/pilot.sh status >/dev/null 2>&1 &&
  run_in "$adopt_repo" ./scripts/pilot.sh resume >/dev/null 2>&1; then
  ok "adopt records an existing clean repository without rewriting docs"
else
  bad "adopt records an existing clean repository without rewriting docs"
  printf '%s\n' "$out"
fi

dirty_repo="$work/adopt-dirty"
copy_repo "$dirty_repo"
printf '\nlocal work\n' >> "$dirty_repo/README.md"
before_dirty=$(cksum <"$dirty_repo/README.md")
if out=$(run_in "$dirty_repo" ./scripts/pilot.sh adopt --task "Dirty app" 2>&1) &&
  grep -q '^Phase: implement$' "$dirty_repo/docs/automation/state.md" &&
  [ "$before_dirty" = "$(cksum <"$dirty_repo/README.md")" ]; then
  ok "adopt works on a dirty repository without rewriting it"
else
  bad "adopt works on a dirty repository without rewriting it"
  printf '%s\n' "$out"
fi

copy_from "$repo" "$work/reused"
if [ ! -f "$work/reused/docs/automation/state.md" ]; then
  ok "a copied fixture drops the inherited record"
else
  bad "a copied fixture drops the inherited record"
fi

before=$(cksum <"$repo/README.md")
out=$(run_in "$repo" ./scripts/pilot.sh start 2>&1)
after=$(cksum <"$repo/README.md")
if [ "$before" = "$after" ] && grep -q 'Resuming the active Pilot' <<<"$out"; then
  ok "a second start resumes without rerunning setup"
else
  bad "a second start resumes without rerunning setup"
  printf '%s\n' "$out"
fi

if out=$(run_in "$repo" ./scripts/pilot.sh phase grill 2>&1) && grep -q '^Phase: grill$' "$state"; then
  ok "phase moves to grill"
else
  bad "phase moves to grill"
  printf '%s\n' "$out"
fi

out=$(run_in "$repo" ./scripts/pilot.sh status 2>&1)
if grep -q 'Phase: grill' <<<"$out" && grep -q 'Next: .*Grill With Docs' <<<"$out"; then
  ok "status shows the current phase and next action"
else
  bad "status shows the current phase and next action"
  printf '%s\n' "$out"
fi

out=$(run_in "$repo" ./scripts/pilot.sh status 2>&1)
if grep -q 'Next: .*Ask first what kind of project' <<<"$out" &&
  grep -q 'grill-done' <<<"$out" &&
  grep -q 'what the user wants to make' <<<"$out"; then
  ok "grill starts with the product questions and ends with grill-done"
else
  bad "grill starts with the product questions and ends with grill-done"
  printf '%s\n' "$out"
fi

conversation="$work/conversation.txt"
printf '%s\n' yes 'A local schedule viewer' 'Shift workers' 'See the next shift' >"$conversation"
out=$(run_in "$repo" ./scripts/pilot.sh grill --conversation "$conversation" 2>&1)
if grep -q '^1\. What kind of project is this?' <<<"$out" &&
  grep -q 'Recommended:' <<<"$out" &&
  grep -q 'A local-first software project.' "$repo/docs/automation/grill-round-1.md" &&
  grep -q '^Frontier: open$' "$state"; then
  ok "grill runs one numbered question round and accepts yes"
else
  bad "grill runs one numbered question round and accepts yes"
  printf '%s\n' "$out"
fi

if grep -q 'What kind of project is this?' "$root/AGENTS.md" &&
  grep -q 'What do you want to make?' "$root/AGENTS.md" &&
  grep -q 'Do not ask whether' "$root/AGENTS.md" &&
  grep -q 'pilot.sh research' "$root/AGENTS.md" &&
  grep -q 'grill-done' "$root/AGENTS.md" &&
  grep -q 'What kind of project is this?' "$root/docs/agents/pilot.md" &&
  grep -q 'What do you want to make?' "$root/docs/agents/pilot.md" &&
  grep -q 'pilot.sh research' "$root/docs/agents/pilot.md" &&
  grep -q 'grill-done' "$root/docs/agents/pilot.md" &&
  grep -q 'what kind of project this is' "$root/docs/engineering/workflow.md" &&
  grep -q 'grill-done' "$root/docs/engineering/workflow.md"; then
  ok "Pilot docs open Grill with the product questions and grill-done"
else
  bad "Pilot docs open Grill with the product questions and grill-done"
fi

research_fixture="$work/research-fixture.md"
cat >"$research_fixture" <<'MD'
# Research brief

Source: https://example.com/market
Shift workers want one view of the schedule.
MD

if out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --skip 2>&1); then
  bad "grill-done refuses without a recorded research brief"
else
  if grep -q 'recorded research brief' <<<"$out" &&
    grep -q '^Phase: grill$' "$state" &&
    [ ! -e "$repo/docs/automation/grill-summary.md" ]; then
    ok "grill-done refuses without a recorded research brief"
  else
    bad "grill-done refuses without a recorded research brief"
    printf '%s\n' "$out"
  fi
fi

out=$(run_in "$repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$research_fixture" 2>&1)
if grep -q '^ResearchStatus: recorded$' "$state" &&
  grep -q '^Research: research-brief.md$' "$state" &&
  grep -q '^ResearchTool: last30days@' "$state" &&
  grep -q '^# Research brief$' "$repo/docs/automation/research-brief.md" &&
  grep -q 'example.com/market' "$repo/docs/automation/research-brief.md" &&
  grep -q '^## Sources$' "$repo/docs/automation/research-brief.md" &&
  grep -q '^Phase: grill$' "$state"; then
  ok "research records a source-cited brief before grill-done"
else
  bad "research records a source-cited brief before grill-done"
  printf '%s\n' "$out"
fi

unblock_bin="$work/unblock-bin"
mkdir -p "$unblock_bin"
cat >"$unblock_bin/gh" <<'SH'
#!/bin/sh
case "$1 $2" in
  "auth status") exit 0 ;;
  "issue create") printf 'https://github.com/testuser/control-center/issues/77\n' ;;
  "issue view")
    case "$3" in
      12) printf 'I_parent_12\n' ;;
      77) printf 'I_child_77\n' ;;
      *) exit 1 ;;
    esac ;;
  "api graphql")
    case "$*" in
      *I_parent_12*I_child_77*|*I_child_77*I_parent_12*) exit 0 ;;
      *) exit 1 ;;
    esac ;;
  *) exit 1 ;;
esac
SH
chmod +x "$unblock_bin/gh"
run_unblock_in() {
  local dir=$1
  shift
  (cd "$dir" && HOME="$fake_home" PATH="$unblock_bin:$PATH" "$@")
}
if out=$(run_unblock_in "$repo" ./scripts/pilot.sh unblock --text "Does the supplier API accept offline keys?" --parent 12 2>&1) &&
  grep -q '^Unblock: #77$' "$state" &&
  grep -q '^UnblockParent: #12$' "$state" &&
  grep -q '^UnblockUrl: https://github.com/testuser/control-center/issues/77$' "$state" &&
  grep -q 'blocked until #77 closes' <<<"$out"; then
  ok "an unknown creates one linked unblock ticket"
else
  bad "an unknown creates one linked unblock ticket"
  printf '%s\n' "$out"
fi

if out=$(run_in "$repo" ./scripts/pilot.sh unblock --text "Does the supplier API accept offline keys?" --parent 12 2>&1); then
  bad "unblock asks the user when gh is not ready"
else
  if grep -q 'Ask the user' <<<"$out"; then
    ok "unblock asks the user when gh is not ready"
  else
    bad "unblock asks the user when gh is not ready"
    printf '%s\n' "$out"
  fi
fi

if out=$(run_in "$repo" ./scripts/pilot.sh role --name researcher --reason "The product facts need primary sources." 2>&1) &&
  grep -q '^Role: researcher$' "$state" &&
  grep -q '^Role reason: The product facts need primary sources.$' "$state" &&
  grep -q 'Role: researcher' <<<"$out"; then
  ok "the Pilot records the role and its reason"
else
  bad "the Pilot records the role and its reason"
  printf '%s\n' "$out"
fi

if out=$(run_in "$repo" ./scripts/pilot.sh status 2>&1) &&
  grep -q '^Role: researcher$' <<<"$out" &&
  grep -q '^Role reason: The product facts need primary sources.$' <<<"$out"; then
  ok "status shows the role and its reason"
else
  bad "status shows the role and its reason"
  printf '%s\n' "$out"
fi

if out=$(run_in "$repo" ./scripts/pilot.sh role --name researcher 2>&1); then
  bad "a role without a reason is refused"
else
  if grep -q 'needs --reason' <<<"$out" &&
    grep -q '^Role reason: The product facts need primary sources.$' "$state"; then
    ok "a role without a reason is refused"
  else
    bad "a role without a reason is refused"
    printf '%s\n' "$out"
  fi
fi

if out=$(run_in "$repo" ./scripts/pilot.sh role --name wizard --reason "It is not a role." 2>&1); then
  bad "an unknown role is refused"
else
  if grep -q 'unknown role: wizard' <<<"$out" && grep -q '^Role: researcher$' "$state"; then
    ok "an unknown role is refused"
  else
    bad "an unknown role is refused"
    printf '%s\n' "$out"
  fi
fi

linkfail_bin="$work/linkfail-bin"
mkdir -p "$linkfail_bin"
cat >"$linkfail_bin/gh" <<'SH'
#!/bin/sh
case "$1 $2" in
  "auth status") exit 0 ;;
  "issue create") printf 'https://github.com/testuser/control-center/issues/78\n' ;;
  "issue view") printf 'I_issue_%s\n' "$3" ;;
  "api graphql") exit 1 ;;
  *) exit 1 ;;
esac
SH
chmod +x "$linkfail_bin/gh"
if out=$(cd "$repo" && HOME="$fake_home" PATH="$linkfail_bin:$PATH" ./scripts/pilot.sh unblock --text "A second unknown?" --parent 12 2>&1); then
  bad "a failed unblock link is visible"
else
  if grep -q 'linking it to #12 failed' <<<"$out" &&
    grep -q '^UnblockUrl: https://github.com/testuser/control-center/issues/78$' "$state"; then
    ok "a failed unblock link is visible"
  else
    bad "a failed unblock link is visible"
    printf '%s\n' "$out"
  fi
fi

agency_source="$work/agency-source"
mkdir -p "$agency_source/engineering"
printf '%s\n' '{"divisions": {"engineering": {}}}' >"$agency_source/divisions.json"
printf 'MIT License\n\nPermission is hereby granted, free of charge.\n' >"$agency_source/LICENSE"
git -C "$agency_source" init -q
git -C "$agency_source" add -A
git -C "$agency_source" -c user.name=test -c user.email=test@example.com commit -qm fixture
cat >"$agency_source/engineering/engineering-frontend-developer.md" <<'MD'
---
name: Frontend Developer
description: Modern web UI, accessibility and performance.
---
# Frontend Developer
MD

if out=$(run_in "$repo" ./scripts/pilot.sh phase spec 2>&1); then
  bad "phase spec is refused until grill-done"
else
  if grep -q 'grill-done' <<<"$out" && grep -q '^Phase: grill$' "$state"; then
    ok "phase spec is refused until grill-done"
  else
    bad "phase spec is refused until grill-done"
    printf '%s\n' "$out"
  fi
fi

printf 'Agency: none\n' >>"$state"
if out=$(run_in "$repo" ./scripts/pilot.sh phase spec 2>&1); then
  bad "phase spec requires recorded Grill evidence"
else
  if grep -q 'recorded Grill summary is missing' <<<"$out" && grep -q '^Phase: grill$' "$state"; then
    ok "phase spec requires recorded Grill evidence"
  else
    bad "phase spec requires recorded Grill evidence"
    printf '%s\n' "$out"
  fi
fi
sed -i.bak '/^Agency: /d' "$state"

missing_section=$(grill_summary | sed '/^## Risks$/d')
if out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$missing_section" --source "$agency_source" 2>&1); then
  bad "grill-done refuses a missing spec section"
else
  if grep -q 'missing section(s): Risks' <<<"$out" &&
    grep -q '^Phase: grill$' "$state" && ! grep -q '^Grill:' "$state" &&
    [ ! -e "$repo/docs/automation/grill-summary.md" ]; then
    ok "grill-done refuses a missing spec section"
  else
    bad "grill-done refuses a missing spec section"
    printf '%s\n' "$out"
  fi
fi

missing_brief=$(grill_summary | sed '/^## Research brief$/,$d')
if out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$missing_brief" --source "$agency_source" 2>&1); then
  bad "grill-done refuses a missing research brief"
else
  if grep -q 'missing section(s): Research brief' <<<"$out" &&
    grep -q '^Phase: grill$' "$state" &&
    [ ! -e "$repo/docs/automation/grill-summary.md" ]; then
    ok "grill-done refuses a missing research brief"
  else
    bad "grill-done refuses a missing research brief"
    printf '%s\n' "$out"
  fi
fi

uncited_brief=$(grill_summary | sed 's#https://example.com/research#no source#')
if out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$uncited_brief" --source "$agency_source" 2>&1); then
  bad "grill-done refuses an uncited research brief"
else
  if grep -q 'Research brief needs at least one source URL' <<<"$out" &&
    grep -q '^Phase: grill$' "$state" &&
    [ ! -e "$repo/docs/automation/grill-summary.md" ]; then
    ok "grill-done refuses an uncited research brief"
  else
    bad "grill-done refuses an uncited research brief"
    printf '%s\n' "$out"
  fi
fi

if out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$work/missing" 2>&1); then
  bad "a missing finder source keeps phase grill"
else
  if grep -q '^Phase: grill$' "$state"; then
    ok "a missing finder source keeps phase grill"
  else
    bad "a missing finder source keeps phase grill"
    printf '%s\n' "$out"
  fi
fi

skip_repo="$work/skip-child"
copy_repo "$skip_repo"
git -C "$skip_repo" remote add origin git@github.com:testuser/skip-project.git
run_in "$skip_repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1
run_in "$skip_repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1
run_in "$skip_repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$research_fixture" >/dev/null 2>&1
if out=$(run_in "$skip_repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$work/missing" --skip 2>&1) &&
  grep -q '^Agency: skipped:finder-unavailable$' "$skip_repo/docs/automation/state.md" &&
  grep -q '^Phase: spec$' "$skip_repo/docs/automation/state.md"; then
  ok "an explicit skip records the finder result and advances"
else
  bad "an explicit skip records the finder result and advances"
  printf '%s\n' "$out"
fi

blocked_repo="$work/blocked-child"
copy_repo "$blocked_repo"
git -C "$blocked_repo" remote add origin git@github.com:testuser/blocked-project.git
cat >"$blocked_repo/tools/last30days/last30days.sh" <<'SH'
#!/bin/sh
printf 'last30days: pinned engine is missing (test fixture)\n' >&2
exit 2
SH
chmod +x "$blocked_repo/tools/last30days/last30days.sh"
run_in "$blocked_repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1
run_in "$blocked_repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1
if out=$(run_in "$blocked_repo" ./scripts/pilot.sh research --query "shift scheduling" 2>&1); then
  bad "a failed research tool is visible and records an unblock"
else
  if grep -q 'pinned engine is missing' <<<"$out" &&
    grep -q '^ResearchStatus: blocked$' "$blocked_repo/docs/automation/state.md" &&
    grep -q '^ResearchUnblock: research-unblock.md$' "$blocked_repo/docs/automation/state.md" &&
    grep -q 'Ask the user' <<<"$out" &&
    grep -q '^# Research unblock$' "$blocked_repo/docs/automation/research-unblock.md" &&
    grep -q '^Phase: grill$' "$blocked_repo/docs/automation/state.md"; then
    ok "a failed research tool is visible and records an unblock"
  else
    bad "a failed research tool is visible and records an unblock"
    printf '%s\n' "$out"
  fi
fi

if out=$(run_in "$blocked_repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$work/missing" --skip 2>&1); then
  bad "a blocked research state keeps grill-done closed"
else
  if grep -q 'Research is blocked' <<<"$out" &&
    grep -q '^Phase: grill$' "$blocked_repo/docs/automation/state.md"; then
    ok "a blocked research state keeps grill-done closed"
  else
    bad "a blocked research state keeps grill-done closed"
    printf '%s\n' "$out"
  fi
fi

domain_summary="$(grill_summary)
## Domain terms
- **Shift board**: The agreed view of upcoming shifts.
## Decisions
### Decision: Keep the schedule view local-first
### Context
Workers need the schedule without a network.
### Decision
Store the schedule view locally.
### Consequences
The first version works offline.
"
domain_repo="$work/domain-child"
copy_repo "$domain_repo"
git -C "$domain_repo" remote add origin git@github.com:testuser/domain-project.git
run_in "$domain_repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1
run_in "$domain_repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1
run_in "$domain_repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$research_fixture" >/dev/null 2>&1
if out=$(run_in "$domain_repo" ./scripts/pilot.sh grill-done --text "$domain_summary" --source "$work/missing" --skip 2>&1) &&
  grep -q 'Shift board' "$domain_repo/GLOSSARY.md" &&
  [ -f "$domain_repo/docs/adr/0009-keep-the-schedule-view-local-first.md" ] &&
  grep -q 'Store the schedule view locally.' "$domain_repo/docs/adr/0009-keep-the-schedule-view-local-first.md" &&
  grep -q '^Phase: spec$' "$domain_repo/docs/automation/state.md"; then
  ok "grill-done keeps glossary and records an ADR"
else
  bad "grill-done keeps glossary and records an ADR"
  printf '%s\n' "$out"
fi

prototype_repo="$work/prototype-child"
copy_repo "$prototype_repo"
git -C "$prototype_repo" remote add origin git@github.com:testuser/prototype-project.git
run_in "$prototype_repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1
run_in "$prototype_repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1
run_in "$prototype_repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$research_fixture" >/dev/null 2>&1
prototype_summary="$(grill_summary)
## Prototype detour
Does SQLite work offline?"
run_in "$prototype_repo" ./scripts/pilot.sh grill-done --text "$prototype_summary" --source "$work/missing" --skip >/dev/null 2>&1
git -C "$prototype_repo" add -A
git -C "$prototype_repo" -c user.name=test -c user.email=test@example.com commit -qm "grill before prototype"
prototype_state="$prototype_repo/docs/automation/state.md"
return_branch=$(git -C "$prototype_repo" branch --show-current)
if out=$(run_in "$prototype_repo" ./scripts/pilot.sh prototype --begin 2>&1) &&
  grep -q '^Prototype: active$' "$prototype_state" &&
  [[ "$(git -C "$prototype_repo" branch --show-current)" == prototype/* ]] &&
  grep -q '^PrototypeBranch: prototype/' "$prototype_state"; then
  ok "prototype begin creates its own branch"
else
  bad "prototype begin creates its own branch"
  printf '%s\n' "$out"
fi

printf 'SQLite prototype\n' >"$prototype_repo/prototype.txt"
if out=$(run_in "$prototype_repo" ./scripts/pilot.sh prototype --answer "SQLite works offline." 2>&1) &&
  grep -q '^Prototype: answered$' "$prototype_state" &&
  grep -q "^PrototypeAnswer: prototype-answer.md$" "$prototype_state" &&
  [ "$(git -C "$prototype_repo" branch --show-current)" = "$return_branch" ] &&
  grep -q 'SQLite works offline.' "$prototype_repo/docs/automation/prototype-answer.md" &&
  [ -n "$(git -C "$prototype_repo" branch --list 'prototype/*')" ] &&
  ! git -C "$prototype_repo" log --oneline | grep -q 'prototype: record the answer'; then
  ok "prototype answer returns to the original branch without a merge"
else
  bad "prototype answer returns to the original branch without a merge"
  printf '%s\n' "$out"
fi

if out=$(run_in "$prototype_repo" ./scripts/pilot.sh grill-done --text "$prototype_summary" --source "$work/missing" --skip 2>&1) &&
  grep -q '^Phase: spec$' "$prototype_state"; then
  ok "a recorded prototype answer lets Grill advance"
else
  bad "a recorded prototype answer lets Grill advance"
  printf '%s\n' "$out"
fi

spec_repo="$work/spec-child"
copy_repo "$spec_repo"
git -C "$spec_repo" remote add origin git@github.com:testuser/spec-project.git
run_in "$spec_repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1
run_in "$spec_repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1
run_in "$spec_repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$research_fixture" >/dev/null 2>&1
run_in "$spec_repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$work/missing" --skip >/dev/null 2>&1
run_in "$spec_repo" ./scripts/pilot.sh phase spec >/dev/null 2>&1
printf '| Shift board | The agreed view of upcoming shifts. |\n' >> "$spec_repo/GLOSSARY.md"
mkdir -p "$spec_repo/docs/adr"
printf '# Keep the schedule view local-first\n' > "$spec_repo/docs/adr/0009-keep-the-schedule-view-local-first.md"
spec_text="$(grill_summary | sed 's/schedule view/Shift board/')"
out=$(run_in "$spec_repo" ./scripts/pilot.sh spec --text "$spec_text" --title "Shift Board" 2>&1)
spec_state="$spec_repo/docs/automation/state.md"
if grep -q '^Spec: local$' "$spec_state" &&
  grep -q '^Phase: spec$' "$spec_state" &&
  grep -q '^## Domain references$' "$spec_repo/docs/automation/spec.md" &&
  grep -q '0009-keep-the-schedule-view-local-first.md' "$spec_repo/docs/automation/spec.md" &&
  grep -q 'gh issue create' <<<"$out"; then
  ok "spec writes locally with glossary and ADR links"
else
  bad "spec writes locally with glossary and ADR links"
  printf '%s\n' "$out"
fi

if out=$(run_in "$spec_repo" ./scripts/pilot.sh spec --approve 2>&1) &&
  grep -q '^SpecApproved: yes$' "$spec_state" &&
  grep -q '^Phase: tickets$' "$spec_state"; then
  ok "spec approval moves to tickets"
else
  bad "spec approval moves to tickets"
  printf '%s\n' "$out"
fi

cycle_plan="## 01 Build the first slice
### What to build
One complete path.
### Acceptance criteria
- The path works.
### Blocked by
- 02

## 02 Build the second slice
### What to build
One complete path.
### Acceptance criteria
- The path works.
### Blocked by
- 01
"
if out=$(run_in "$spec_repo" ./scripts/pilot.sh tickets --text "$cycle_plan" 2>&1); then
  bad "ticket plan rejects a cycle"
else
  if grep -q 'cycle detected' <<<"$out" && grep -q '^Phase: tickets$' "$spec_state"; then
    ok "ticket plan rejects a cycle"
  else
    bad "ticket plan rejects a cycle"
    printf '%s\n' "$out"
  fi
fi

ticket_plan="## 01 Build the shift list
### What to build
A worker can see the next shift.
### Acceptance criteria
- The next shift appears after start.
### Blocked by
- none

## 02 Add the date filter
### What to build
A worker can filter by date.
### Acceptance criteria
- A selected date changes the list.
### Blocked by
- 01

## 03 Add the team filter
### What to build
A worker can filter by team.
### Acceptance criteria
- A selected team changes the list.
### Blocked by
- 01

## 04 Keep the filters in the URL
### What to build
The selected filters survive a reload.
### Acceptance criteria
- A reload keeps both filters.
### Blocked by
- 02
"
out=$(run_in "$spec_repo" ./scripts/pilot.sh tickets --text "$ticket_plan" 2>&1)
if grep -q '^Tickets: docs/automation/tickets$' "$spec_state" &&
  grep -q '^TicketsApproved: no$' "$spec_state" &&
  grep -q '^Frontier: 01$' "$spec_state" &&
  [ -f "$spec_repo/docs/automation/tickets/01-build-the-shift-list.md" ] &&
  [ -f "$spec_repo/docs/automation/tickets/04-keep-the-filters-in-the-url.md" ] &&
  grep -q 'Ticket plan: 4 tickets; frontier: 01' <<<"$out"; then
  ok "ticket plan writes a chain and a parallel branch"
else
  bad "ticket plan writes a chain and a parallel branch"
  printf '%s\n' "$out"
fi

if out=$(run_in "$spec_repo" ./scripts/pilot.sh tickets --approve 2>&1) &&
  grep -q '^TicketsApproved: yes$' "$spec_state" &&
  grep -q '^Phase: implement$' "$spec_state"; then
  ok "ticket approval moves to implement"
else
  bad "ticket approval moves to implement"
  printf '%s\n' "$out"
fi

git -C "$spec_repo" add -A
git -C "$spec_repo" -c user.name=test -c user.email=test@example.com commit -qm "spec and tickets"
before_head=$(git -C "$spec_repo" rev-parse HEAD)
out=$(run_in "$spec_repo" ./scripts/pilot.sh implement 2>&1)
if grep -q 'inline ticket: #01' <<<"$out" &&
  [ "$(git -C "$spec_repo" rev-parse HEAD)" = "$before_head" ] &&
  grep -q '^Implement: inline-prepared$' "$spec_state" &&
  grep -q '^Phase: implement$' "$spec_state"; then
  ok "the first build prepares one inline Ralph iteration"
else
  bad "the first build prepares one inline Ralph iteration"
  printf '%s\n' "$out"
fi

printf '\nImplemented by the stub.\n' >> "$spec_repo/README.md"
printf '#!/bin/sh\nexit 0\n' > "$spec_repo/bin/tpl"
out=$(run_in "$spec_repo" ./scripts/pilot.sh implement --done 2>&1)
if grep -q 'committed .* for issue #01' <<<"$out" &&
  grep -q '^Implement: committed$' "$spec_state" &&
  grep -q '^Phase: review$' "$spec_state" &&
  [ "$(git -C "$spec_repo" rev-list --count "$before_head"..HEAD)" -eq 1 ]; then
  ok "implement --done commits and moves to review"
else
  bad "implement --done commits and moves to review"
  printf '%s\n' "$out"
fi

if out=$(run_in "$spec_repo" ./scripts/pilot.sh review --text "README.md:1 low: Add a note about the stub." --approve 2>&1) &&
  grep -q '^Review: self-review$' "$spec_state" &&
  grep -q '^ReviewFile: review.md$' "$spec_state" &&
  grep -q '^Phase: retro$' "$spec_state" &&
  [ -f "$spec_repo/docs/automation/review.md" ]; then
  ok "review records findings as self-review and moves to retro"
else
  bad "review records findings as self-review and moves to retro"
  printf '%s\n' "$out"
fi

if out=$(run_in "$spec_repo" ./scripts/pilot.sh retro --text "The stub hid a missing check; add a gate check." --done 2>&1) &&
  grep -q '^Retro: retro.md$' "$spec_state" &&
  grep -q '^Phase: done$' "$spec_state" &&
  grep -q '^Next: Done$' "$spec_state"; then
  ok "retro completes the Pilot and clears the next action"
else
  bad "retro completes the Pilot and clears the next action"
  printf '%s\n' "$out"
fi

publish_bin="$work/publish-bin"
mkdir -p "$publish_bin"
cat > "$publish_bin/gh" <<'SH'
#!/bin/sh
case "$1 $2" in
  "auth status") exit 0 ;;
  "issue create") printf 'https://github.com/testuser/spec-project/issues/42\n' ;;
  *) exit 1 ;;
esac
SH
chmod +x "$publish_bin/gh"
run_publish_in() {
  local dir=$1
  shift
  (cd "$dir" && HOME="$fake_home" PATH="$publish_bin:$PATH" "$@")
}
publish_repo="$work/publish-child"
copy_repo "$publish_repo"
git -C "$publish_repo" remote add origin git@github.com:testuser/publish-project.git
run_in "$publish_repo" ./scripts/pilot.sh start --quiet >/dev/null 2>&1
run_in "$publish_repo" ./scripts/pilot.sh phase grill >/dev/null 2>&1
run_in "$publish_repo" ./scripts/pilot.sh research --query "shift scheduling" --fixture "$research_fixture" >/dev/null 2>&1
run_in "$publish_repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$work/missing" --skip >/dev/null 2>&1
run_in "$publish_repo" ./scripts/pilot.sh phase spec >/dev/null 2>&1
printf '| Shift board | The agreed view of upcoming shifts. |\n' >> "$publish_repo/GLOSSARY.md"
out=$(run_publish_in "$publish_repo" ./scripts/pilot.sh spec --text "$spec_text" --title "Shift Board" --publish 2>&1)
if grep -q '^Spec: https://github.com/testuser/spec-project/issues/42$' "$publish_repo/docs/automation/state.md" &&
  grep -q 'Spec published' <<<"$out"; then
  ok "spec publishes with the ready-for-agent label"
else
  bad "spec publishes with the ready-for-agent label"
  printf '%s\n' "$out"
fi

out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$agency_source" 2>&1)
if grep -q 'frontend-developer' <<<"$out" &&
  grep -q '^Grill: grill-summary.md$' "$state" &&
  grep -q '^## Problem$' "$repo/docs/automation/grill-summary.md" &&
  grep -q 'No agents copied' <<<"$out" &&
  grep -q '^Phase: grill$' "$state" &&
  ! grep -q '^Agency:' "$state" &&
  [ ! -e "$repo/.agents/skills/agency-frontend-developer" ]; then
  ok "grill-done shows matches without copying"
else
  bad "grill-done shows matches without copying"
  printf '%s\n' "$out"
fi

out=$(run_in "$repo" ./scripts/pilot.sh grill-done --text "$(grill_summary)" --source "$agency_source" --yes 2>&1)
if grep -q '^Agency: installed:frontend-developer$' "$state" &&
  grep -q '^Phase: spec$' "$state" &&
  [ -f "$repo/.agents/skills/agency-frontend-developer/SKILL.md" ]; then
  ok "grill-done installs a confirmed match and advances"
else
  bad "grill-done installs a confirmed match and advances"
  printf '%s\n' "$out"
fi

printf '\n<!-- stale fixture -->\n' >>"$repo/AGENTS.md"
out=$(run_in "$repo" ./scripts/pilot.sh status 2>&1)
if grep -q 'Stale: AGENTS.md' <<<"$out"; then
  ok "status names a stale file"
else
  bad "status names a stale file"
  printf '%s\n' "$out"
fi

if out=$(run_in "$repo" ./scripts/pilot.sh resume 2>&1) && grep -q 'Resuming' <<<"$out" && grep -q 'Stale: AGENTS.md' <<<"$out"; then
  ok "resume shows the record and the stale file"
else
  bad "resume shows the record and the stale file"
  printf '%s\n' "$out"
fi

if out=$(run_in "$repo" ./bin/tpl concern "The login fails on Safari" 2>&1) &&
  grep -q '^Task: Concern: The login fails on Safari$' "$state" &&
  grep -q '^Phase: grill$' "$state" &&
  grep -q '^1\. Grill With Docs' <<<"$out" &&
  grep -q '^2\. To Spec' <<<"$out" &&
  grep -q '^3\. To Tickets' <<<"$out" &&
  grep -q '^4\. Implement one ticket' <<<"$out" &&
  grep -q '^5\. Retro' <<<"$out"; then
  ok "one concern command records the flow in order"
else
  bad "one concern command records the flow in order"
  printf '%s\n' "$out"
fi

before=$(cksum <"$state")
out=$(run_in "$repo" ./bin/tpl concern "" 2>&1)
rc=$?
after=$(cksum <"$state")
if [ "$rc" -eq 2 ] && [ "$before" = "$after" ] && grep -q 'needs the concern text' <<<"$out"; then
  ok "an empty concern is refused and leaves the record"
else
  bad "an empty concern is refused and leaves the record"
  printf '%s\n' "$out"
fi

fresh="$work/concern-fresh"
copy_repo "$fresh"
git -C "$fresh" remote add origin git@github.com:testuser/fresh-project.git
if out=$(run_in "$fresh" ./bin/tpl concern "Add dark mode" 2>&1) &&
  grep -q '^Phase: setup$' "$fresh/docs/automation/state.md" &&
  grep -q 'Step 0 (do first): finish setup' <<<"$out" &&
  ! grep -q 'Pilot started for' <<<"$out" &&
  [ "$(grep -n 'Step 0' <<<"$out" | cut -d: -f1)" -lt "$(grep -n '^1\. Grill' <<<"$out" | cut -d: -f1)" ] &&
  grep -q '^5\. Retro' <<<"$out"; then
  ok "a concern in a fresh project puts setup before the flow"
else
  bad "a concern in a fresh project finishes setup first"
  printf '%s\n' "$out"
fi

run_in "$repo" ./scripts/checkpoint.sh write --task "Normal task" --next "Do the task" >/dev/null 2>&1
if run_in "$repo" ./scripts/checkpoint.sh check >/dev/null 2>&1; then
  sed -i.bak '/^Mode: /d;/^Phase: /d' "$state"
  if run_in "$repo" ./scripts/checkpoint.sh check >/dev/null 2>&1; then
    ok "an old checkpoint without the new fields stays valid"
  else
    bad "an old checkpoint without the new fields stays valid"
  fi
else
  bad "an old checkpoint without the new fields stays valid"
fi

template_repo="$work/template"
copy_repo "$template_repo"
git -C "$template_repo" remote add origin "https://github.com/$template_slug.git"
out=$(run_in "$template_repo" ./scripts/pilot.sh start --title "Wrong" 2>&1)
rc=$?
if [ "$rc" -ne 0 ] && grep -q 'template repository' <<<"$out" &&
  [ ! -f "$template_repo/docs/automation/state.md" ]; then
  ok "the template repository is refused"
else
  bad "the template repository is refused"
  printf '%s\n' "$out"
fi

rm -f "$repo/docs/automation/state.md"
if out=$(run_in "$repo" ./scripts/pilot.sh start --title "Restart" 2>&1) &&
  grep -q '^Mode: pilot$' "$repo/docs/automation/state.md"; then
  ok "start recovers when the record is lost"
else
  bad "start recovers when the record is lost"
  printf '%s\n' "$out"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
