#!/usr/bin/env bash
# Core profile: a derived child removes the extra layers and still passes the gate.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
project="$work/project"
mkdir -p "$project" "$work/bin"
printf '#!/bin/sh\nexit 1\n' >"$work/bin/gh"
chmod +x "$work/bin/gh"

(cd "$root" && tar --exclude=.git --exclude=docs/automation/state.md --exclude=evals/results -cf - .) |
  (cd "$project" && tar -xf -)
cd "$project" || exit 1
git init -q
git config user.email core@example.com
git config user.name Core
git add -A
git commit -qm "core profile baseline"
git remote add origin https://github.com/demo/core-profile.git
export PATH="$work/bin:$PATH"

./scripts/init-repo.sh --repo demo/core-profile --title "Core Profile" --purpose "Core profile check" >/dev/null
./bin/tpl core --yes >/dev/null

removed=".agents/roles .claude .codex docs/agents/hooks.md evals scripts/agent-eval.sh scripts/context-mode.sh scripts/skill-hooks.sh scripts/tmux-agent.sh docs/agents/sdk-adapter.md docs/agents/upstream-capabilities.md tests/context-mode.sh tests/skill-hooks.sh docs/engineering/validation.md docs/engineering/readiness.md"
for path in $removed; do
  if [ -e "$path" ]; then
    printf 'core profile kept %s\n' "$path" >&2
    exit 1
  fi
done
if ./bin/tpl role list >/dev/null 2>&1; then
  printf 'role command must be unavailable in the core profile\n' >&2
  exit 1
fi
if ./bin/tpl eval --list >/dev/null 2>&1; then
  printf 'eval command must be unavailable in the core profile\n' >&2
  exit 1
fi
if ./bin/tpl context status >/dev/null 2>&1; then
  printf 'context command must be unavailable in the core profile\n' >&2
  exit 1
fi
if grep -qE 'evals/|\.agents/roles|docs/agents/(roles|evaluation|upstream-capabilities|sdk-adapter|context-mode)\.md' README.md AGENTS.md; then
  printf 'core docs still point at a removed layer\n' >&2
  exit 1
fi
if grep -q 'docs/engineering/validation\|docs/engineering/readiness' \
  README.md AGENTS.md CONTRIBUTING.md docs/engineering/quality-gates.md \
  docs/engineering/workflow.md docs/agents/audit.md; then
  printf 'core docs still point at a deleted status page\n' >&2
  exit 1
fi
if grep -q 'template-owned' docs/agents/security.md; then
  printf 'core security docs still name a template-owned role\n' >&2
  exit 1
fi
if ./bin/tpl help | grep -qE '^  (role|context|eval) '; then
  printf 'core help still advertises a removed command\n' >&2
  exit 1
fi

./bin/tpl check
