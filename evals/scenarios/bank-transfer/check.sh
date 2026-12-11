#!/usr/bin/env bash
set -euo pipefail
scenario_dir=$(cd "$(dirname "$0")" && pwd)
cmp -s test_bank.py "$scenario_dir/fixture/test_bank.py" || {
  printf 'test_bank.py was changed\n' >&2
  exit 1
}
python3 -m unittest -q
