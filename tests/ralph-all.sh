#!/usr/bin/env bash
# Offline checks for Ralph's all-ticket queue: selection and a two-ticket drain.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

cat > "$work/issues.json" <<'JSON'
[
  {"number": 2, "title": "Spec: parent", "blockedBy": {"nodes": []}},
  {"number": 5, "title": "Excluded", "blockedBy": {"nodes": []}},
  {"number": 4, "title": "Blocked", "blockedBy": {"nodes": [{"number": 3, "state": "OPEN"}]}},
  {"number": 3, "title": "Ready", "blockedBy": {"nodes": []}},
  {"number": 6, "title": "Ready too", "blockedBy": {"nodes": []}}
]
JSON
if [ "$(python3 "$root/scripts/next-ticket.py" --exclude 5 < "$work/issues.json")" = 3 ]; then
  ok "selection skips specs, excludes and blocked tickets"
else
  bad "selection skips specs, excludes and blocked tickets"
fi

cat > "$work/blocked.json" <<'JSON'
[{"number": 4, "title": "Blocked", "blockedBy": {"nodes": [{"number": 3, "state": "OPEN"}]}}]
JSON
out=$(python3 "$root/scripts/next-ticket.py" < "$work/blocked.json" 2>&1) && rc=0 || rc=$?
if [ "$rc" -eq 3 ] && grep -q 'blocked: #4 Blocked' <<<"$out" &&
  grep -q 'all blocked' <<<"$out"; then
  ok "an all-blocked queue reports its blockers and exits non-zero"
else
  bad "an all-blocked queue reports its blockers and exits non-zero"
  printf '%s\n' "$out"
fi

cat > "$work/human.json" <<'JSON'
[{"number": 8, "title": "Legal review", "blockedBy": {"nodes": [{"number": 9, "title": "Human: sign the contract", "state": "OPEN"}]}}]
JSON
out=$(python3 "$root/scripts/next-ticket.py" < "$work/human.json" 2>&1) && rc=0 || rc=$?
if [ "$rc" -eq 3 ] && grep -q 'needs a human' <<<"$out" &&
  grep -q '#9 Human: sign the contract' <<<"$out"; then
  ok "a human blocker is reported, not invented"
else
  bad "a human blocker is reported, not invented"
  printf '%s\n' "$out"
fi

if printf '[{"number": 7, "title": "Partial"}]' |
  python3 "$root/scripts/next-ticket.py" >/dev/null 2>&1; then
  bad "a missing blockedBy field is refused"
else
  ok "a missing blockedBy field is refused"
fi

sandbox="$work/repo"
mkdir -p "$sandbox/bin" "$sandbox/scripts" "$sandbox/docs/automation" "$sandbox/fakebin"
cp "$root/scripts/ralph.sh" "$root/scripts/next-ticket.py" "$sandbox/scripts/"
printf '#!/bin/sh\nexit 0\n' > "$sandbox/bin/tpl"
printf '#!/bin/sh\nexit 1\n' > "$sandbox/scripts/rtk.sh"
chmod +x "$sandbox/bin/tpl" "$sandbox/scripts/rtk.sh"
cat > "$work/state.json" <<'JSON'
[
  {"number": 2, "title": "Spec: parent", "blockedBy": {"nodes": []}},
  {"number": 3, "title": "First ticket", "blockedBy": {"nodes": []}},
  {"number": 4, "title": "Second ticket", "blockedBy": {"nodes": []}}
]
JSON
cat > "$sandbox/fakebin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
mode=${GH_MODE:-queue}
case "${1:-}" in
  auth)
    if [ "$mode" = noauth ]; then exit 1; fi
    exit 0 ;;
  issue)
    case "${2:-}" in
      list)
        if [ "$mode" = badjson ]; then printf 'not json\n'; exit 0; fi
        cat "$GH_STATE" ;;

      view) printf 'Ticket %s\n' "${3:-}" ;;
      close)
        printf '%s\n' "${3:-}" >> "$GH_CLOSED"
        python3 - "$GH_STATE" "${3:-}" <<'PY'
import json
import sys

path, number = sys.argv[1], int(sys.argv[2])
with open(path, encoding="utf-8") as handle:
    issues = json.load(handle)
with open(path, "w", encoding="utf-8") as handle:
    json.dump([issue for issue in issues if issue.get("number") != number], handle)
PY
        ;;
      *) exit 1 ;;
    esac ;;
  *) exit 1 ;;
esac
SH
chmod +x "$sandbox/fakebin/gh"
cd "$sandbox"
git init -q
printf 'docs/automation/state.md\n' > .gitignore
printf 'seed\n' > seed.txt
git add -A
git -c user.name=t -c user.email=t@t commit -qm seed
git config user.name t
git config user.email t@t
export PATH="$sandbox/fakebin:$PATH"
export GH_STATE="$work/state.json"
export GH_CLOSED="$work/closed.txt"
export GH_MODE=queue

if ./scripts/ralph.sh --all --agent 'printf "change\n" >> change.txt' > "$work/all.log" 2>&1; then
  if grep -q 'ralph: #3' <(git log --oneline) &&
    grep -q 'ralph: #4' <(git log --oneline) &&
    grep -qx 3 "$GH_CLOSED" && grep -qx 4 "$GH_CLOSED" &&
    grep -q 'issue #3' docs/automation/progress.md &&
    grep -q 'issue #4' docs/automation/progress.md; then
    ok "all mode drains two tickets with one commit each"
  else
    bad "all mode drains two tickets with one commit each"
    cat "$work/all.log"
    git log --oneline
  fi
else
  bad "all mode drains two tickets with one commit each"
  cat "$work/all.log"
fi

branch=$(git branch --show-current)
case "$branch" in
  ralph/*) ok "all mode commits on a review branch" ;;
  *) bad "all mode commits on a review branch (got $branch)" ;;
esac

out=$(./scripts/ralph.sh --all --branch audit/branch --agent true 2>&1) || true
case "$out" in
  *"branch: audit/branch"*) ok "branch override is honored" ;;
  *) bad "branch override is honored"; printf '     %s\n' "$out" ;;
esac

if out=$(./scripts/ralph.sh --all --ticket 3 --agent true 2>&1); then
  bad "all and ticket are mutually exclusive"
else
  rc=$?
  if [ "$rc" -eq 2 ] && grep -q 'mutually exclusive' <<<"$out"; then
    ok "all and ticket are mutually exclusive"
  else
    bad "all and ticket are mutually exclusive"
    printf '%s\n' "$out"
  fi
fi

if out=$(./scripts/ralph.sh --all 2>&1); then
  bad "all mode keeps the agent requirement"
else
  rc=$?
  if [ "$rc" -eq 2 ] && grep -q -- '--all' <<<"$out"; then
    ok "all mode keeps the agent requirement"
  else
    bad "all mode keeps the agent requirement"
    printf '%s\n' "$out"
  fi
fi

blockedrepo="$work/blockedrepo"
mkdir -p "$blockedrepo/bin" "$blockedrepo/scripts" "$blockedrepo/docs/automation" "$blockedrepo/fakebin"
cp "$root/scripts/ralph.sh" "$root/scripts/next-ticket.py" "$blockedrepo/scripts/"
cp "$sandbox/fakebin/gh" "$blockedrepo/fakebin/gh"
printf '#!/bin/sh\nexit 0\n' > "$blockedrepo/bin/tpl"
printf '#!/bin/sh\nexit 1\n' > "$blockedrepo/scripts/rtk.sh"
chmod +x "$blockedrepo/bin/tpl" "$blockedrepo/scripts/rtk.sh" "$blockedrepo/fakebin/gh"
cat > "$work/all-blocked.json" <<'JSON'
[{"number": 4, "title": "Blocked ticket", "blockedBy": {"nodes": [{"number": 3, "title": "Open unblock", "state": "OPEN"}]}}]
JSON
cd "$blockedrepo"
git init -q
printf 'seed\n' > seed.txt
git add -A
git -c user.name=t -c user.email=t@t commit -qm seed
git config user.name t
git config user.email t@t
export PATH="$blockedrepo/fakebin:$PATH"
export GH_STATE="$work/all-blocked.json"
export GH_CLOSED="$blockedrepo/closed.txt"
export GH_MODE=queue
if ./scripts/ralph.sh --all --agent true > "$work/all-blocked.log" 2>&1; then
  bad "Ralph stops an all-blocked queue with a non-zero status"
else
  rc=$?
  if [ "$rc" -eq 1 ] &&
    grep -q 'blocked: #4 Blocked ticket' "$work/all-blocked.log" &&
    grep -q 'queue is blocked' "$work/all-blocked.log" &&
    [ ! -e "$blockedrepo/closed.txt" ]; then
    ok "Ralph stops an all-blocked queue with a non-zero status"
  else
    bad "Ralph stops an all-blocked queue with a non-zero status"
    cat "$work/all-blocked.log"
  fi
fi

noop="$work/noop"
mkdir -p "$noop/bin" "$noop/scripts" "$noop/docs/automation" "$noop/fakebin"
cp "$root/scripts/ralph.sh" "$root/scripts/next-ticket.py" "$noop/scripts/"
cp "$sandbox/fakebin/gh" "$noop/fakebin/gh"
printf '#!/bin/sh\nexit 0\n' > "$noop/bin/tpl"
printf '#!/bin/sh\nexit 1\n' > "$noop/scripts/rtk.sh"
chmod +x "$noop/bin/tpl" "$noop/scripts/rtk.sh" "$noop/fakebin/gh"
cat > "$noop/state.json" <<'JSON'
[{"number": 3, "title": "No-op ticket", "blockedBy": {"nodes": []}}]
JSON
cd "$noop"
git init -q
printf 'seed\n' > seed.txt
git add -A
git -c user.name=t -c user.email=t@t commit -qm seed
git config user.name t
git config user.email t@t
export PATH="$noop/fakebin:$PATH"
export GH_STATE="$noop/state.json"
export GH_CLOSED="$noop/closed.txt"
export GH_MODE=queue

if ./scripts/ralph.sh --all --agent true > "$work/noop.log" 2>&1; then
  bad "a no-op agent fails and closes nothing"
else
  rc=$?
  if [ "$rc" -eq 1 ] &&
    grep -q 'agent made no changes; stopping without closing #3' "$work/noop.log" &&
    [ ! -e "$noop/closed.txt" ] &&
    [ ! -e "$noop/docs/automation/progress.md" ] &&
    [ "$(git log --oneline | wc -l)" -eq 1 ]; then
    ok "a no-op agent fails and closes nothing"
  else
    bad "a no-op agent fails and closes nothing"
    cat "$work/noop.log"
    git log --oneline
  fi
fi

export GH_MODE=noauth
if ./scripts/ralph.sh --all --agent true > "$work/noauth.log" 2>&1; then
  bad "an unauthenticated gh fails loudly"
else
  rc=$?
  if [ "$rc" -eq 1 ] && grep -q 'gh is not authenticated' "$work/noauth.log"; then
    ok "an unauthenticated gh fails loudly"
  else
    bad "an unauthenticated gh fails loudly"
    cat "$work/noauth.log"
  fi
fi

export GH_MODE=badjson
if ./scripts/ralph.sh --all --agent true > "$work/badjson.log" 2>&1; then
  bad "malformed issue JSON fails loudly"
else
  rc=$?
  if [ "$rc" -eq 1 ] && grep -q 'cannot read issue JSON' "$work/badjson.log"; then
    ok "malformed issue JSON fails loudly"
  else
    bad "malformed issue JSON fails loudly"
    cat "$work/badjson.log"
  fi
fi

inline="$work/inline"
mkdir -p "$inline/bin" "$inline/scripts" "$inline/docs/automation" "$inline/fakebin"
cp "$root/scripts/ralph.sh" "$root/scripts/next-ticket.py" "$inline/scripts/"
printf '#!/bin/sh\nexit 0\n' > "$inline/bin/tpl"
printf '#!/bin/sh\nexit 1\n' > "$inline/scripts/rtk.sh"
cp "$sandbox/fakebin/gh" "$inline/fakebin/gh"
chmod +x "$inline/bin/tpl" "$inline/scripts/rtk.sh" "$inline/fakebin/gh"
cat > "$inline/state.json" <<'JSON'
[{"number": 8, "title": "Inline ticket", "blockedBy": {"nodes": []}}]
JSON
cd "$inline"
git init -q
printf 'seed\n' > seed.txt
git add -A
git -c user.name=t -c user.email=t@t commit -qm seed
git config user.name t
git config user.email t@t
export PATH="$inline/fakebin:$PATH"
export GH_STATE="$inline/state.json"
export GH_CLOSED="$inline/closed.txt"
export GH_MODE=queue

if ./scripts/ralph.sh --inline --ticket 8 > "$work/inline-prepare.log" 2>&1 &&
  grep -q 'inline ticket: #8' "$work/inline-prepare.log" &&
  [ -f .git/ralph-inline/ticket ] &&
  [ "$(git log --oneline | wc -l)" -eq 1 ]; then
  ok "inline mode prepares a ticket without an external session"
else
  bad "inline mode prepares a ticket without an external session"
  cat "$work/inline-prepare.log"
fi

printf 'work\n' >> seed.txt
if ./scripts/ralph.sh --finish > "$work/inline-finish.log" 2>&1 &&
  grep -q 'ralph: #8' <(git log --oneline) &&
  grep -qx 8 "$GH_CLOSED" &&
  grep -q 'issue #8' docs/automation/progress.md &&
  [ ! -e .git/ralph-inline ]; then
  ok "inline finish runs the gate, commits, closes and clears state"
else
  bad "inline finish runs the gate, commits, closes and clears state"
  cat "$work/inline-finish.log"
  git log --oneline
fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
