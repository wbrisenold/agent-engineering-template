#!/usr/bin/env bash
# List, show or check the model-neutral role prompts in .agents/roles.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
roles="$root/.agents/roles"

usage() {
  cat <<'TXT'
usage: agent-role.sh list
       agent-role.sh show ROLE
       agent-role.sh check
TXT
}

[ -d "$roles" ] || { printf 'no role directory: %s\n' "$roles" >&2; exit 2; }

case "${1:-}" in
  list)
    printf '%-16s %s\n' "ROLE" "PURPOSE"
    for file in "$roles"/*.md; do
      [ -f "$file" ] || continue
      name=$(sed -n 's/^role: //p' "$file" | head -1)
      purpose=$(sed -n 's/^purpose: //p' "$file" | head -1)
      printf '%-16s %s\n' "$name" "$purpose"
    done
    ;;
  show)
    [ $# -eq 2 ] || { usage >&2; exit 2; }
    case "$2" in
      *[!a-z-]*|'') printf 'invalid role: %s\n' "$2" >&2; exit 2 ;;
    esac
    file="$roles/$2.md"
    [ -f "$file" ] || { printf 'unknown role: %s\n' "$2" >&2; exit 2; }
    cat "$file"
    ;;
  check)
    count=0
    problems=0
    for file in "$roles"/*.md; do
      [ -f "$file" ] || continue
      count=$((count + 1))
      name=$(sed -n 's/^role: //p' "$file" | head -1)
      expected=$(basename "$file" .md)
      [ "$name" = "$expected" ] || { printf 'role name mismatch: %s\n' "$file" >&2; problems=1; }
      for key in role purpose inputs outputs tools level; do
        grep -q "^$key:" "$file" || { printf '%s lacks %s\n' "$file" "$key" >&2; problems=1; }
      done
      if grep -qE '^(model|model_id|provider):' "$file"; then
        printf '%s hardcodes a provider or model\n' "$file" >&2
        problems=1
      fi
    done
    [ "$count" -ge 9 ] || { printf 'need at least 9 roles, found %s\n' "$count" >&2; problems=1; }
    [ "$problems" -eq 0 ] || exit 1
    printf 'role check: %s roles, no model binding\n' "$count"
    ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
