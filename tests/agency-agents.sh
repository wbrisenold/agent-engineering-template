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
cat >"$source_dir/LICENSE" <<'MD'
MIT License

Copyright (c) 2025 AgentLand Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy.
MD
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

plain_source="$work/plain-source"
cp -R "$source_dir" "$plain_source"
rm -rf "$plain_source/.git"
if out=$(./bin/tpl agency find --source "$plain_source" --text "web" 2>&1); then
  fail 'agency finder accepted a source with no verifiable commit'
else
  grep -q 'commit cannot be verified' <<<"$out" || fail 'unverified commit did not fail closed'
fi

bad_source="$work/bad-licence"
cp -R "$source_dir" "$bad_source"
printf 'GNU GENERAL PUBLIC LICENSE\n' >"$bad_source/LICENSE"
if out=$(./bin/tpl agency find --source "$bad_source" --text "web" 2>&1); then
  fail 'agency finder accepted a non-MIT licence'
else
  grep -q 'not the MIT licence' <<<"$out" || fail 'bad licence did not fail closed'
fi

moved_cache="$work/moved-cache"
cp -R "$source_dir" "$moved_cache"
rm -rf "$moved_cache/.git"
git -C "$moved_cache" init -q
git -C "$moved_cache" add -A
git -C "$moved_cache" -c user.email=agency@example.com -c user.name=Agency commit -qm moved
if out=$(AGENCY_AGENTS_CACHE="$moved_cache" ./bin/tpl agency find --text "web" 2>&1); then
  fail 'agency finder accepted a moved roster source'
else
  grep -q 'Roster source moved' <<<"$out" || fail 'moved source did not fail closed'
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

fetch_bin="$work/fetch-bin"
mkdir -p "$fetch_bin"
cat >"$fetch_bin/git" <<'SH'
#!/bin/sh
case "$*" in
  *rev-parse*) printf '%s\n' "${FAKE_COMMIT:?}" ;;
  *init*) mkdir -p "${FAKE_CACHE:?}"; cp -R "${FAKE_SOURCE:?}/." "$FAKE_CACHE/" ;;
  *) : ;;
esac
exit 0
SH
chmod +x "$fetch_bin/git"
fetch_cache="$work/fetch-cache"
out=$(PATH="$fetch_bin:$PATH" AGENCY_AGENTS_CACHE="$fetch_cache" \
  FAKE_COMMIT="dca2ec4dfad654e7e0b355786aa79566ecdeb7d1" \
  FAKE_CACHE="$fetch_cache" FAKE_SOURCE="$source_dir" \
  ./bin/tpl agency find --text "accessible web interface" --limit 1 2>&1) ||
  fail 'a missing checkout did not fetch the pinned roster'
grep -q 'frontend-developer' <<<"$out" || fail 'fetched roster returned no match'
grep -q '"commit": "dca2ec4dfad654e7e0b355786aa79566ecdeb7d1"' "$fetch_cache/agency-fetch.lock" ||
  fail 'the fetch did not record its commit in the lock'

bad_fetch="$work/bad-fetch-cache"
if out=$(PATH="$fetch_bin:$PATH" AGENCY_AGENTS_CACHE="$bad_fetch" \
  FAKE_COMMIT="dca2ec4dfad654e7e0b355786aa79566ecdeb7d1" \
  FAKE_CACHE="$bad_fetch" FAKE_SOURCE="$bad_source" \
  ./bin/tpl agency find --text "web" 2>&1); then
  fail 'a fetched roster with a bad licence was accepted'
else
  grep -q 'not MIT licensed' <<<"$out" || fail 'bad fetched licence did not fail closed'
fi
[ ! -e "$bad_fetch" ] || fail 'a bad fetched roster was left in place'
