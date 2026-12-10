#!/usr/bin/env bash
# Install, update or list the engineering skills. Pinned in skills-lock.json.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
argument=${1:-install}
agent=${SKILLS_AGENT:-codex}

runner=()
if command -v npx >/dev/null 2>&1; then
  runner=(npx -y skills@latest)
elif [ -n "${FREEBUFF_BUN:-}" ] && [ -x "$FREEBUFF_BUN" ]; then
  runner=("$FREEBUFF_BUN" x --yes skills@latest)
elif command -v bun >/dev/null 2>&1; then
  runner=(bun x --yes skills@latest)
else
  printf 'Need npx or bun to run the official installer.\n' >&2
  exit 1
fi

case "$argument" in
  install) "${runner[@]}" add mattpocock/skills --agent "$agent" --yes ;;
  update)  "${runner[@]}" update --project --yes ;;
  list)    "${runner[@]}" list ;;
  *) printf 'usage: scripts/skills.sh [install|update|list]\n' >&2; exit 2 ;;
esac
printf '\nReview skills-lock.json and commit it. Do not edit installed SKILL.md files.\n'
