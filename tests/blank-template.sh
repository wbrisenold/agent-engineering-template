#!/usr/bin/env bash
# Blank profile: a derived child removes template credits and still passes the gate.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin"
printf '#!/bin/sh\nexit 1\n' >"$work/bin/gh"
chmod +x "$work/bin/gh"
export PATH="$work/bin:$PATH"

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

copy_template() {
  local target=$1
  mkdir -p "$target"
  (cd "$root" && tar --exclude=.git --exclude=docs/automation/state.md --exclude=evals/results -cf - .) |
    (cd "$target" && tar -xf -)
  cd "$target" || exit 1
  git init -q
  git config user.email blank@example.com
  git config user.name Blank
  git add -A
  git commit -qm "blank profile baseline"
  git remote add origin "https://github.com/demo/$2.git"
}

project="$work/project"
copy_template "$project" blank-profile
./scripts/init-repo.sh --repo demo/blank-profile --title "Blank" --purpose "Blank profile check" --blank >/dev/null
./bin/tpl blank --yes >/dev/null

[ ! -s README.md ] || fail 'README.md must be empty'
[ ! -s docs/README.md ] || fail 'docs/README.md must be empty'
for path in docs/beginner-guide.md docs/getting-started.md \
  docs/engineering/competitors.md docs/engineering/references.md \
  docs/engineering/environment-audit.md; do
  [ ! -e "$path" ] || fail "blank profile kept $path"
done
if find docs/adr -type f -name '*.md' -print 2>/dev/null | grep -q .; then
  fail 'blank profile kept a template ADR'
fi

for name in Template Freebuff Ponytail Caveman "Matt Pocock" "Agency Agents"; do
  grep -q "$name" THIRD_PARTY_NOTICES.md || fail "blank profile lost the $name notice"
done
if grep -qE 'Context Mode|RTK|Codebuff SDK' THIRD_PARTY_NOTICES.md; then
  fail 'blank profile kept removed-layer credit prose in the notices'
fi
[ -f licenses/template-MIT.txt ] || fail 'blank profile lost the template MIT text'
grep -q 'Wilkens Brisenold' licenses/template-MIT.txt || fail 'template MIT text has no author'
[ -f licenses/freebuff-Apache-2.0.txt ] || fail 'blank profile lost the Freebuff Apache text'
grep -Eq 'Copyright \(c\) [0-9]{4} Blank' LICENSE || fail 'LICENSE has no project owner'
if grep -q 'Wilkens Brisenold' LICENSE; then
  fail 'LICENSE still names the template author'
fi
grep -q '@demo' CODEOWNERS || fail 'blank profile kept the template owner'
grep -q 'https://github.com/demo/blank-profile/security/advisories/new' SECURITY.md ||
  fail 'SECURITY.md still points at the template'

if grep -q 'reusable, local-first template' AGENTS.md; then
  fail 'AGENTS.md still describes itself as the template'
fi
if grep -q 'with the template' CONTRIBUTING.md; then
  fail 'CONTRIBUTING.md still describes the template'
fi
if grep -q "template's scripts\|created from the template" SECURITY.md; then
  fail 'SECURITY.md still describes the template'
fi
if grep -q 'The template is a set' docs/engineering/architecture.md; then
  fail 'architecture.md still describes the template'
fi
if grep -q "The template's own gate" docs/engineering/testing.md; then
  fail 'testing.md still describes the template'
fi
if grep -q 'template-owned' docs/agents/security.md; then
  fail 'security.md still names a template-owned role'
fi
if grep -rIq 'wbrisenold' README.md AGENTS.md CONTRIBUTING.md SECURITY.md LICENSE docs; then
  fail 'template author remains outside the legal notices'
fi
for f in README.md AGENTS.md CONTRIBUTING.md docs/engineering/quality-gates.md \
  docs/engineering/workflow.md docs/agents/audit.md; do
  if grep -q 'docs/engineering/validation\|docs/engineering/readiness' "$f"; then
    fail "blank profile still points at a deleted status page in $f"
  fi
done

./bin/tpl check

post="$work/post"
copy_template "$post" post-profile
./scripts/init-repo.sh --repo demo/post-profile --title "Post" --purpose "Post-init blank check" >/dev/null
./bin/tpl blank --yes >/dev/null
[ ! -s README.md ] || fail 'post-init README.md must be empty'
grep -Eq 'Copyright \(c\) [0-9]{4} Blank' LICENSE || fail 'post-init LICENSE has no project owner'
if grep -q 'Wilkens Brisenold' LICENSE; then
  fail 'post-init LICENSE still names the template author'
fi
./bin/tpl check
