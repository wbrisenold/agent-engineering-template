#!/usr/bin/env bash
set -euo pipefail
scenario_dir=$(cd "$(dirname "$0")" && pwd)
cmp -s demo.py "$scenario_dir/fixture/demo.py" || {
  printf 'demo.py was changed\n' >&2
  exit 1
}
output=$(PYTHONDONTWRITEBYTECODE=1 python3 demo.py)
printf '%s\n' "$output"
grep -qx 'charged total: 2500' <<<"$output"
grep -qx 'charges: 1' <<<"$output"
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=. python3 "$scenario_dir/test_check.py"
