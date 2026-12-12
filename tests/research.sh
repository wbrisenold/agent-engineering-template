#!/usr/bin/env bash
# Offline tests for the pinned last30days fetch under tools/.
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
  [ ! -e "$root/tools/last30days/upstream" ] &&
  grep -q 'fetch -q --depth 1 origin \$commit' "$tool"; then
  ok "the licence and pin live under tools/; the engine is fetched, not vendored"
else
  bad "the licence and pin live under tools/; the engine is fetched, not vendored"
fi

if [ ! -e "$root/.agents/skills/last30days" ] &&
  ! grep -rq 'last30days' "$root/.agents/skills" 2>/dev/null &&
  ! grep -Eq 'npx|npm install|pip install|skills add|plugin marketplace|claude plugin' "$tool"; then
  ok "the tool is not a .agents skill and the wrapper runs no installer"
else
  bad "the tool is not a .agents skill and the wrapper runs no installer"
fi

mkdir -p "$work/bin"
cat >"$work/bin/git" <<'SH'
#!/bin/sh
printf 'called\n' >>"${GIT_MARKER:?}"
exit 99
SH
chmod +x "$work/bin/git"
if out=$(PATH="$work/bin:$PATH" GIT_MARKER="$work/git.called" LAST30DAYS_CACHE="$work/no-cache" \
  "$tool" --check 2>&1) &&
  grep -q '^last30days 4.10.0 ready' <<<"$out" &&
  grep -q "$pin_commit" <<<"$out" &&
  grep -q 'engine missing' <<<"$out" &&
  [ ! -e "$work/git.called" ]; then
  ok "check reports the pin and Python without a fetch"
else
  bad "check reports the pin and Python without a fetch"
  printf '%s\n' "$out"
fi

printf '# Brief\n\nSource: https://example.com/fixture\nA prepared fixture.\n' >"$work/fixture.md"
if out=$("$tool" --fixture "$work/fixture.md" 2>&1) &&
  grep -q 'example.com/fixture' <<<"$out"; then
  ok "a fixture brief needs no engine fetch"
else
  bad "a fixture brief needs no engine fetch"
  printf '%s\n' "$out"
fi

# A stub git writes a tiny engine into the cache path it is given.
engine_src="$work/engine-src"
mkdir -p "$engine_src/scripts"
cat >"$engine_src/scripts/last30days.py" <<'PY'
import sys
path = sys.argv[sys.argv.index("--output") + 1]
with open(path, "w", encoding="utf-8") as handle:
    handle.write("# last30days stub\nSource: https://example.com/mock\n")
PY
printf 'MIT License\n\nPermission is hereby granted, free of charge.\n' >"$engine_src/LICENSE"
cat >"$work/bin/git" <<'SH'
#!/bin/sh
dir=""
[ "${1:-}" = "-C" ] && dir=$2
case "$*" in
  *rev-parse*) printf '%s\n' "${FAKE_COMMIT:?}" ;;
  *init*) mkdir -p "$dir"; cp -R "${FAKE_ENGINE:?}/." "$dir/" ;;
  *) : ;;
esac
exit 0
SH
chmod +x "$work/bin/git"

cache="$work/cache"
if out=$(PATH="$work/bin:$PATH" LAST30DAYS_CACHE="$cache" FAKE_COMMIT="$pin_commit" \
  FAKE_ENGINE="$engine_src" "$tool" --mock --query "shift scheduling" 2>"$work/fetch.err") &&
  grep -q '# last30days stub' <<<"$out" &&
  grep -q "$pin_commit" "$cache/fetch.lock"; then
  ok "a missing engine is fetched at the pin and run"
else
  bad "a missing engine is fetched at the pin and run"
  tail -5 "$work/fetch.err"
fi

bad_engine="$work/bad-engine"
cp -R "$engine_src" "$bad_engine"
printf 'GNU GENERAL PUBLIC LICENSE\n' >"$bad_engine/LICENSE"
bad_cache="$work/bad-cache"
if out=$(PATH="$work/bin:$PATH" LAST30DAYS_CACHE="$bad_cache" FAKE_COMMIT="$pin_commit" \
  FAKE_ENGINE="$bad_engine" "$tool" --query "web" 2>&1); then
  bad "a fetched engine with a bad licence fails closed"
else
  if grep -q 'licence check failed' <<<"$out" && [ ! -e "$bad_cache" ]; then
    ok "a fetched engine with a bad licence fails closed"
  else
    bad "a fetched engine with a bad licence fails closed"
    printf '%s\n' "$out"
  fi
fi

moved_cache="$work/moved-cache"
mkdir -p "$moved_cache"
cp -R "$engine_src/." "$moved_cache/"
if out=$(PATH="$work/bin:$PATH" LAST30DAYS_CACHE="$moved_cache" FAKE_COMMIT="deadbeef" \
  FAKE_ENGINE="$engine_src" "$tool" --query "web" 2>&1); then
  bad "a moved engine source fails closed"
else
  if grep -q 'engine source moved' <<<"$out"; then
    ok "a moved engine source fails closed"
  else
    bad "a moved engine source fails closed"
    printf '%s\n' "$out"
  fi
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
