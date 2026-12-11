#!/usr/bin/env bash
# Safe cleanup: report first, delete only on request. Warm caches are protected.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
artifacts=(target dist build out .sccache .ccache)
protected=(AGENTS.md GLOSSARY.md docs/adr docs/automation/progress.md .agents skills-lock.json node_modules .venv)

report() {
  printf 'Protected (never removed here):\n'
  for p in "${protected[@]}"; do [ -e "$p" ] && printf '  %s\n' "$p"; done
  printf '\nArtifacts:\n'
  local total=0
  for p in "${artifacts[@]}"; do
    [ -e "$p" ] || continue
    size=$(du -sk "$p" | awk '{print $1}')
    total=$((total + size))
    printf '  %-12s %s\n' "$p" "$(du -sh "$p" | awk '{print $1}')"
  done
  printf '\nReclaimable now: %s MB\n' "$((total / 1024))"
  printf '\nContext Mode evidence (optional, outside this repository):\n'
  printf '  kept on purpose; clear one project with ctx_purge, never with this script\n'
  printf 'Nothing was deleted.\n'
}

clean_artifacts() {
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    printf 'not a Git checkout: keeping artifacts (cannot confirm they are ignored)\n' >&2
    exit 1
  fi
  local freed=0
  for p in "${artifacts[@]}"; do
    [ -e "$p" ] || continue
    if git check-ignore -q "$p"; then
      size=$(du -sk "$p" | awk '{print $1}')
      rm -rf -- "$p"
      freed=$((freed + size))
      printf 'removed %s\n' "$p"
    else
      printf 'kept %s: not ignored by Git\n' "$p"
    fi
  done
  printf 'Reclaimed %s MB\n' "$((freed / 1024))"
}

case "${1:-}" in
  --report) report ;;
  --clean-artifacts) clean_artifacts ;;
  --apply)
    path=${2:-}
    [ -n "$path" ] || { printf 'usage: cleanup.sh --apply <path>\n' >&2; exit 2; }
    resolved=$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$path")
    case "$resolved" in
      "$root"/*) ;;
      *) printf 'refusing: %s is outside the repository\n' "$resolved" >&2; exit 1 ;;
    esac
    relative=${resolved#"$root"/}
    allowed=0
    for a in "${artifacts[@]}"; do
      case "$relative" in
        "$a"|"$a"/*) allowed=1 ;;
      esac
    done
    case "$relative" in
      .env|.env.*|config/project.env|*.lock|*lock.json|AGENTS.md|GLOSSARY.md|README.md|LICENSE|.agents|.agents/*|docs|docs/*|scripts|scripts/*|bin|bin/*|src|src/*|tests|tests/*)
        printf 'refusing: %s is protected\n' "$relative" >&2
        exit 1
        ;;
    esac
    if [ "$allowed" -ne 1 ]; then
      printf 'refusing: %s is not a build artefact (%s)\n' "$relative" "${artifacts[*]}" >&2
      exit 1
    fi
    if git check-ignore -q "$resolved" && [ -e "$resolved" ]; then
      printf 'removing %s\n' "$resolved"
      rm -rf -- "$resolved"
    else
      printf 'refusing: %s is missing or tracked by Git\n' "$resolved" >&2
      exit 1
    fi
    ;;
  *) printf 'usage: cleanup.sh [--report|--clean-artifacts|--apply <path>]\n' >&2; exit 2 ;;
esac
