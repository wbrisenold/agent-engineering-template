#!/usr/bin/env bash
# Pinned last30days runner. Fetches the pinned engine on first use.
# No installer, no skill loading, no data sent except to the engine's sources.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
pin_file="$here/PIN"
cache=${LAST30DAYS_CACHE:-$here/.cache}
engine="$cache/scripts/last30days.py"
python_bin=${LAST30DAYS_PYTHON:-python3}

usage() {
  cat <<'TXT'
usage: last30days.sh --check
       last30days.sh --query TEXT [--mock]
       last30days.sh --fixture FILE

  --check        print the pin, Python and cache state; no network call
  --query TEXT   fetch the pinned engine if needed, then print its report
  --mock         use the engine's offline fixture data
  --fixture FILE print a prepared brief; no engine fetch
TXT
}

fail() { printf 'last30days: %s\n' "$*" >&2; exit 2; }

version=$(sed -n 's/^version: //p' "$pin_file" 2>/dev/null | tr -d '"' | head -1)
commit=$(sed -n 's/^commit: //p' "$pin_file" 2>/dev/null | head -1)
[ -n "$version" ] && [ -n "$commit" ] || fail "PIN is missing or unreadable at $pin_file"
command -v "$python_bin" >/dev/null 2>&1 ||
  fail "$python_bin is missing; install Python 3.12 or newer (see $here/README.md)"
if ! "$python_bin" - <<'PY'
import sys
if sys.version_info < (3, 12):
    sys.exit(f"Python 3.12+ is required; found {sys.version.split()[0]}")
PY
then
  fail "Python 3.12 or newer is required (see $here/README.md)"
fi

licence_ok() {
  [ -f "$1/LICENSE" ] && grep -q 'MIT License' "$1/LICENSE" &&
    grep -q 'Permission is hereby granted' "$1/LICENSE"
}

ensure_engine() {
  if [ -d "$cache" ]; then
    [ -f "$engine" ] ||
      fail "engine cache is incomplete at $cache; remove the folder and retry"
    local found
    found=$(git -C "$cache" rev-parse HEAD 2>/dev/null || true)
    [ "$found" = "$commit" ] ||
      fail "engine source moved: $cache is at ${found:-unknown}, pinned at $commit. Remove the folder and retry."
    licence_ok "$cache" || fail "engine licence check failed at $cache/LICENSE"
    return 0
  fi
  command -v git >/dev/null 2>&1 || fail "git is missing; install git to fetch the pinned engine"
  local parent tmp found
  parent=$(dirname "$cache")
  mkdir -p "$parent"
  tmp="$cache.tmp.$$"
  rm -rf "$tmp"
  mkdir -p "$tmp"
  local -a steps=(
    "git -C $tmp init -q"
    "git -C $tmp remote add origin https://github.com/mvanhorn/last30days-skill"
    "git -C $tmp fetch -q --depth 1 origin $commit"
    "git -C $tmp checkout -q --detach FETCH_HEAD"
  )
  local step
  for step in "${steps[@]}"; do
    if ! eval "$step" >/dev/null 2>&1; then
      rm -rf "$tmp"
      fail "engine fetch failed at: $step. Check the network and retry."
    fi
  done
  found=$(git -C "$tmp" rev-parse HEAD 2>/dev/null || true)
  if [ "$found" != "$commit" ]; then
    rm -rf "$tmp"
    fail "engine source moved: fetched ${found:-unknown}, pinned at $commit. No engine used."
  fi
  if ! licence_ok "$tmp"; then
    rm -rf "$tmp"
    fail "engine licence check failed: the fetched source is not MIT. No engine used."
  fi
  mv "$tmp" "$cache"
  printf '{"source": "https://github.com/mvanhorn/last30days-skill", "commit": "%s", "licence": "MIT"}\n' \
    "$commit" >"$cache/fetch.lock"
}

mode=run
fixture=""
mock=0
query=""
while [ $# -gt 0 ]; do
  case "$1" in
    --check) mode=check; shift ;;
    --fixture) [ $# -ge 2 ] || fail "--fixture needs a file"; fixture=$2; mode=fixture; shift 2 ;;
    --mock) mock=1; shift ;;
    --query) [ $# -ge 2 ] || fail "--query needs a value"; query=$2; shift 2 ;;
    --) shift; [ $# -gt 0 ] || break; query=$*; break ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown option: $1" ;;
  esac
done

if [ "$mode" = check ]; then
  state=missing
  [ -f "$engine" ] && state=cached
  printf 'last30days %s ready (pinned %s, python %s, engine %s)\n' \
    "$version" "$commit" "$("$python_bin" -c 'import sys; print(sys.version.split()[0])')" "$state"
  exit 0
fi

if [ "$mode" = fixture ]; then
  [ -f "$fixture" ] || fail "fixture is missing at $fixture"
  cat "$fixture"
  exit 0
fi

[ -n "$query" ] || fail "--query needs the product or market question"
ensure_engine

report=$(mktemp "${TMPDIR:-/tmp}/last30days-report.XXXXXX")
trap 'rm -f "$report"' EXIT
if [ "$mock" -eq 1 ]; then
  "$python_bin" "$engine" --mock --emit md --output "$report" "$query"
else
  "$python_bin" "$engine" --emit md --output "$report" "$query"
fi
[ -s "$report" ] || fail "the engine returned an empty report"
cat "$report"
