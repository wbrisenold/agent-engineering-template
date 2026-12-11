#!/usr/bin/env bash
# Install, update or list the engineering skills. Pinned in skills-lock.json.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
argument=${1:-install}
# The upstream installer links skills into the generic .agents layout.
# Freebuff Desktop reads that layout; freebuff is not an installer target.
agent=${SKILLS_AGENT:-universal}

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
  install)
    if [ -f skills-lock.json ]; then
      "${runner[@]}" install --agent "$agent" --yes
    else
      "${runner[@]}" add mattpocock/skills --agent "$agent" --yes
    fi
    ;;
  add)     shift; "${runner[@]}" add "$@" ;;
  update)  "${runner[@]}" update --project --yes ;;
  list)    "${runner[@]}" list ;;
  *) printf 'usage: scripts/skills.sh [install|update|list|add <source> [--skill <name>]]\n' >&2; exit 2 ;;
esac
printf '\nReview skills-lock.json and commit it. Do not edit installed SKILL.md files.\n'
