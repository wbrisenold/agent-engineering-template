#!/usr/bin/env bash
# Pinned last30days runner. Checks prerequisites, runs the vendored engine.
# No installer, no skill loading, no network setup.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
engine="$here/upstream/scripts/last30days.py"
pin_file="$here/PIN"
python_bin=${LAST30DAYS_PYTHON:-python3}

usage() {
  cat <<'TXT'
usage: last30days.sh --check
       last30days.sh --query TEXT [--mock]
       last30days.sh --fixture FILE

  --check        print the pinned version and the Python version
  --query TEXT   run the pinned engine and print its Markdown report
  --mock         use the engine's offline fixture data
  --fixture FILE print a prepared brief; still checks the pin and Python
TXT
}

fail() { printf 'last30days: %s\n' "$*" >&2; exit 2; }

version=$(sed -n 's/^version: //p' "$pin_file" 2>/dev/null | tr -d '"' | head -1)
commit=$(sed -n 's/^commit: //p' "$pin_file" 2>/dev/null | head -1)
[ -n "$version" ] && [ -n "$commit" ] || fail "PIN is missing or unreadable at $pin_file"
[ -f "$engine" ] || fail "pinned engine is missing at $engine; restore the copy in tools/last30days/upstream"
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
  printf 'last30days %s ready (pinned %s, python %s)\n' "$version" "$commit" "$("$python_bin" -c 'import sys; print(sys.version.split()[0])')"
  exit 0
fi

if [ "$mode" = fixture ]; then
  [ -f "$fixture" ] || fail "fixture is missing at $fixture"
  cat "$fixture"
  exit 0
fi

[ -n "$query" ] || fail "--query needs the product or market question"
[ -n "$query" ] || fail "--query needs a value"

report=$(mktemp "${TMPDIR:-/tmp}/last30days-report.XXXXXX")
trap 'rm -f "$report"' EXIT
if [ "$mock" -eq 1 ]; then
  "$python_bin" "$engine" --mock --emit md --output "$report" "$query"
else
  "$python_bin" "$engine" --emit md --output "$report" "$query"
fi
[ -s "$report" ] || fail "the engine returned an empty report"
cat "$report"
