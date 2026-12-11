#!/usr/bin/env bash
# Role contract: valid pack passes; bad heading, binding and missing field fail.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
python3 "$root/scripts/check-roles.py" "$root/.agents/roles" >/dev/null

sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
cp -R "$root/.agents/roles/." "$sandbox/"
python3 - "$sandbox" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
reviewer = root / "reviewer.md"
reviewer.write_text(
    reviewer.read_text(encoding="utf-8").split("## Safety", 1)[0].rstrip() + "\n",
    encoding="utf-8",
)
thinker = root / "thinker.md"
lines = []
for line in thinker.read_text(encoding="utf-8").splitlines():
    lines.append(line)
    if line == "level: all":
        lines.append("  provider: forbidden")
thinker.write_text("\n".join(lines) + "\n", encoding="utf-8")
executor = root / "executor.md"
lines = [
    line
    for line in executor.read_text(encoding="utf-8").splitlines()
    if not line.startswith("purpose:")
]
executor.write_text("\n".join(lines) + "\n", encoding="utf-8")
PY
if python3 "$root/scripts/check-roles.py" "$sandbox" >"$sandbox/log" 2>&1; then
  printf 'invalid role pack passed validation\n' >&2
  exit 1
fi
grep -q 'missing ## Safety' "$sandbox/log"
grep -q 'forbidden model/provider binding' "$sandbox/log"
grep -q 'missing or empty purpose' "$sandbox/log"
printf 'agent role tests passed\n'
