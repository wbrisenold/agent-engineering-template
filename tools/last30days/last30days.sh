#!/usr/bin/env bash
# Pinned last30days runner. Fetches the pinned engine on first use.
# No installer, no skill loading, no data sent except to the engine's sources.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
pin_file="$here/PIN"
cache=${LAST30DAYS_CACHE:-$here/.cache}
engine_rel="skills/last30days/scripts/last30days.py"
engine="$cache/$engine_rel"
python_bin=${LAST30DAYS_PYTHON:-python3}
source_url="https://github.com/mvanhorn/last30days-skill"

usage() {
  cat <<'TXT'
usage: last30days.sh --check
       last30days.sh --query TEXT [--mock]
       last30days.sh --fixture FILE   (tests only)

  --check        print the pin, Python and cache state; no network call
  --query TEXT   fetch the pinned engine if needed, then print its report
  --mock         use the engine's offline fixture data
  --fixture FILE print a prepared brief; needs LAST30DAYS_ALLOW_FIXTURE=1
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

cache_commit() {
  git -C "$cache" rev-parse HEAD 2>/dev/null || true
}

cache_dirty() {
  [ -n "$(git -C "$cache" status --porcelain --untracked-files=no 2>/dev/null)" ]
}

ensure_engine() {
  if [ -d "$cache" ]; then
    [ -f "$engine" ] ||
      fail "engine cache is incomplete at $cache (missing $engine_rel); remove the folder and retry"
    local found
    found=$(cache_commit)
    [ "$found" = "$commit" ] ||
      fail "engine source moved: $cache is at ${found:-unknown}, pinned at $commit. Remove the folder and retry."
    cache_dirty &&
      fail "engine cache has local changes at $cache; remove the folder and retry"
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
  if ! git -C "$tmp" init -q; then
    rm -rf "$tmp"
    fail "engine fetch failed: cannot initialize git in $tmp"
  fi
  if ! git -C "$tmp" remote add origin "$source_url"; then
    rm -rf "$tmp"
    fail "engine fetch failed: cannot add the source remote"
  fi
  git -C "$tmp" sparse-checkout init --cone >/dev/null 2>&1 || true
  git -C "$tmp" sparse-checkout set skills/last30days >/dev/null 2>&1 || true
  if ! git -C "$tmp" fetch -q --depth 1 --filter=blob:none origin "$commit" 2>/dev/null; then
    if ! git -C "$tmp" fetch -q --depth 1 origin "$commit"; then
      rm -rf "$tmp"
      fail "engine fetch failed at the pinned commit. Check the network and retry."
    fi
  fi
  if ! git -C "$tmp" checkout -q --detach FETCH_HEAD; then
    rm -rf "$tmp"
    fail "engine fetch failed: cannot check out the pinned commit"
  fi
  found=$(git -C "$tmp" rev-parse HEAD 2>/dev/null || true)
  if [ "$found" != "$commit" ]; then
    rm -rf "$tmp"
    fail "engine source moved: fetched ${found:-unknown}, pinned at $commit. No engine used."
  fi
  if [ ! -f "$tmp/$engine_rel" ]; then
    rm -rf "$tmp"
    fail "engine fetch failed: $engine_rel is missing at the pinned commit. No engine used."
  fi
  if ! licence_ok "$tmp"; then
    rm -rf "$tmp"
    fail "engine licence check failed: the fetched source is not MIT. No engine used."
  fi
  mv "$tmp" "$cache"
  printf '{"source": "%s", "commit": "%s", "licence": "MIT"}\n' \
    "$source_url" "$commit" >"$cache/fetch.lock"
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
  if [ -f "$engine" ]; then
    if [ "$(cache_commit)" = "$commit" ] && ! cache_dirty; then
      state=cached
    else
      state=stale
    fi
  fi
  printf 'last30days %s ready (pinned %s, python %s, engine %s)\n' \
    "$version" "$commit" "$("$python_bin" -c 'import sys; print(sys.version.split()[0])')" "$state"
  exit 0
fi

if [ "$mode" = fixture ]; then
  [ "${LAST30DAYS_ALLOW_FIXTURE:-0}" = "1" ] ||
    fail "--fixture is a test seam; set LAST30DAYS_ALLOW_FIXTURE=1 to use it"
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
