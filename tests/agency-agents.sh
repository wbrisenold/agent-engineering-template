#!/usr/bin/env bash
# Agency agents: convert Markdown locally, without running the source installer.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
source_dir="$work/agency"
dest="$work/skills"
mkdir -p "$source_dir/engineering" "$source_dir/design" "$source_dir/scripts"
cat >"$source_dir/divisions.json" <<'JSON'
{"divisions": {"engineering": {}, "design": {}}}
JSON
cat >"$source_dir/scripts/install.sh" <<'SH'
#!/usr/bin/env bash
printf 'the source installer must not run\n' >&2
exit 99
SH
chmod +x "$source_dir/scripts/install.sh"
cat >"$source_dir/engineering/engineering-frontend-developer.md" <<'MD'
---
name: Frontend Developer
description: Modern web UI, accessibility and performance.
color: cyan
---
# Frontend Developer
You build accessible interfaces.
MD
cat >"$source_dir/design/design-ui-designer.md" <<'MD'
---
name: UI Designer
description: Visual design systems and interaction patterns.
---
# UI Designer
You design the interface.
MD
cat >"$source_dir/engineering/engineering-backend-developer.md" <<'MD'
---
name: Backend Developer
description: APIs, databases and payments.
---
# Backend Developer
You build server systems.
MD
git -C "$source_dir" init -q
git -C "$source_dir" config user.email agency@example.com
git -C "$source_dir" config user.name Agency
git -C "$source_dir" add -A
git -C "$source_dir" commit -qm fixture
commit=$(git -C "$source_dir" rev-parse HEAD)
cd "$root"

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

if ./bin/tpl agency --source "$source_dir" --dest "$dest" --yes >/dev/null 2>&1; then
  fail 'agency adapter accepted an empty selection'
fi
if ./bin/tpl agency --source "$source_dir" --dest "$dest" --agent frontend-developer >/dev/null 2>&1; then
  fail 'agency adapter accepted a copy without --yes'
fi
./bin/tpl agency --source "$source_dir" --dest "$dest" --agent frontend-developer --dry-run >/dev/null
[ ! -e "$dest/agency-frontend-developer" ] || fail 'dry run wrote a skill'
AGENCY_AGENTS_SOURCE="$source_dir" ./bin/tpl agency --dest "$dest" --agent frontend-developer --dry-run >/dev/null

if ./bin/tpl agency find --source "$source_dir" --text "" >/dev/null 2>&1; then
  fail 'agency finder accepted an empty Grill summary'
fi
if ./bin/tpl agency find --source "$work/missing" --text "web" >/dev/null 2>&1; then
  fail 'agency finder accepted a missing source'
fi

human=$(./bin/tpl agency find --source "$source_dir" --text "accessible web interface" --limit 1)
grep -q 'Review the matches' <<<"$human" || fail 'finder does not ask for review'
if grep -q '^  ./bin/tpl agency.*--yes' <<<"$human"; then
  fail 'finder pre-fills consent with --yes'
fi

./bin/tpl agency find --source "$source_dir" --text "accessible web interface" \
  --limit 1 --json >"$work/find-web.json"
python3 - "$work/find-web.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["matches"][0]["slug"] == "frontend-developer", data
assert data["install"] == ["frontend-developer"], data
PY

./bin/tpl agency find --source "$source_dir" --text "visual design system" \
  --limit 1 --json >"$work/find-design.json"
python3 - "$work/find-design.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["matches"][0]["slug"] == "ui-designer", data
PY

./bin/tpl agency find --source "$source_dir" --text "web accessibility" \
  --division design --json >"$work/find-filtered.json"
python3 - "$work/find-filtered.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["matches"] == [], data
PY

./bin/tpl agency find --source "$source_dir" --text "a sleep tracker for shift workers" \
  --json >"$work/find-fallback.json"
python3 - "$work/find-fallback.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["fallback"] is True, data
assert data["matches"], data
PY

[ -z "$(find "$dest" -mindepth 1 -print -quit 2>/dev/null)" ] ||
  fail 'the finder wrote a skill'

./bin/tpl agency --source "$source_dir" --dest "$dest" --agent frontend-developer --yes >/dev/null
[ -f "$dest/agency-frontend-developer/SKILL.md" ] || fail 'agent skill was not created'
grep -q "name: agency-frontend-developer" "$dest/agency-frontend-developer/SKILL.md" ||
  fail 'skill has no Freebuff name'
grep -q "Source: msitarzewski/agency-agents/engineering/engineering-frontend-developer.md" \
  "$dest/agency-frontend-developer/SKILL.md" || fail 'skill has no source'
grep -q "\"commit\": \"$commit\"" "$dest/agency-agents.lock" ||
  fail 'lock has no source commit'
[ ! -e "$dest/.claude/agents" ] || fail 'adapter created .claude/agents'

./bin/tpl agency --source "$source_dir" --dest "$dest" --division design --yes >/dev/null
[ -f "$dest/agency-ui-designer/SKILL.md" ] || fail 'division skill was not created'
grep -q 'agency-ui-designer' "$dest/agency-agents.lock" ||
  fail 'lock did not record the division skill'

if ./bin/tpl agency --source "$source_dir" --dest "$dest" --all --yes >/dev/null 2>&1; then
  fail 'adapter replaced an existing skill without --force'
fi
./bin/tpl agency --source "$source_dir" --dest "$dest" --all --force --yes >/dev/null
[ -f "$dest/agency-frontend-developer/SKILL.md" ] &&
  [ -f "$dest/agency-ui-designer/SKILL.md" ] || fail 'all did not keep both skills'
