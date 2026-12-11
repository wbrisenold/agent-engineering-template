#!/usr/bin/env bash
# Offline tests for the pinned last30days copy under tools/.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tool="$root/tools/last30days/last30days.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

[ -x "$tool" ] || { printf 'FAIL tools/last30days/last30days.sh is not executable\n'; exit 1; }

pin_commit=$(sed -n 's/^commit: //p' "$root/tools/last30days/PIN" 2>/dev/null)
if [ -f "$root/tools/last30days/PIN" ] &&
  grep -qx 'source: https://github.com/mvanhorn/last30days-skill' "$root/tools/last30days/PIN" &&
  [[ "$pin_commit" =~ ^[0-9a-f]{40}$ ]] &&
  grep -q '^version: 4.10.0$' "$root/tools/last30days/PIN"; then
  ok "the pin names the upstream source, version and commit"
else
  bad "the pin names the upstream source, version and commit"
fi

if [ -s "$root/tools/last30days/LICENSE" ] && grep -qi 'MIT License' "$root/tools/last30days/LICENSE" &&
  grep -q 'Matt Van Horn' "$root/tools/last30days/LICENSE" &&
  [ -s "$root/tools/last30days/upstream/scripts/last30days.py" ] &&
  [ -d "$root/tools/last30days/upstream/scripts/lib" ] &&
  [ -s "$root/tools/last30days/upstream/SKILL.md" ]; then
  ok "the licence and the runtime copy live under tools/last30days"
else
  bad "the licence and the runtime copy live under tools/last30days"
fi

if [ ! -e "$root/.agents/skills/last30days" ] &&
  ! grep -rq 'last30days' "$root/.agents/skills" 2>/dev/null &&
  ! grep -Eq 'npx|npm install|pip install|skills add|plugin marketplace|claude plugin' "$tool"; then
  ok "the tool is not a .agents skill and the wrapper runs no installer"
else
  bad "the tool is not a .agents skill and the wrapper runs no installer"
fi

out=$("$tool" --check 2>&1)
if grep -q '^last30days 4.10.0 ready' <<<"$out" &&
  grep -q "$pin_commit" <<<"$out"; then
  ok "the wrapper checks the pinned version and Python"
else
  bad "the wrapper checks the pinned version and Python"
  printf '%s\n' "$out"
fi

printf '# Brief\n\nSource: https://example.com/fixture\nA prepared fixture.\n' >"$work/fixture.md"
if out=$("$tool" --fixture "$work/fixture.md" 2>&1) &&
  grep -q 'example.com/fixture' <<<"$out"; then
  ok "a fixture brief passes the prerequisite check"
else
  bad "a fixture brief passes the prerequisite check"
  printf '%s\n' "$out"
fi

mkdir -p "$work/missing"
cp -R "$root/tools/last30days/." "$work/missing/"
rm -f "$work/missing/upstream/scripts/last30days.py"
if out=$("$work/missing/last30days.sh" --check 2>&1); then
  bad "a missing engine fails visibly"
else
  if grep -q 'pinned engine is missing' <<<"$out"; then
    ok "a missing engine fails visibly"
  else
    bad "a missing engine fails visibly"
    printf '%s\n' "$out"
  fi
fi

mkdir -p "$work/home"
if out=$(HOME="$work/home" "$tool" --mock --query "shift scheduling" 2>"$work/mock.err") &&
  grep -q '^# last30days' <<<"$out" &&
  grep -Eq 'https?://' <<<"$out" &&
  ! grep -q 'Traceback' "$work/mock.err"; then
  ok "the pinned engine runs offline with mock data and cites sources"
else
  bad "the pinned engine runs offline with mock data and cites sources"
  tail -5 "$work/mock.err"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
