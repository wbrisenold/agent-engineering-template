#!/usr/bin/env bash
# Bounded autonomous loop. One ticket, one agent run, one commit per iteration.
# Never pushes, merges or resets. Progress: docs/automation/progress.md.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
iterations=1
max_minutes=60
agent_cmd=""
ticket=""
fails=0

while [ $# -gt 0 ]; do
  case "$1" in
    --iterations) iterations=${2:?}; shift 2 ;;
    --max-minutes) max_minutes=${2:?}; shift 2 ;;
    --agent) agent_cmd=${2:?}; shift 2 ;;
    --ticket) ticket=${2:?}; shift 2 ;;
    *) printf 'unknown option %s\n' "$1" >&2; exit 2 ;;
  esac
done
[ -n "$agent_cmd" ] || { printf 'usage: ralph.sh --agent "<command reading stdin>" [--iterations N] [--max-minutes M] [--ticket N]\n' >&2; exit 2; }

free_kb=$(df -Pk . | awk 'NR==2 {print $4}')
[ "$free_kb" -gt 2097152 ] || { printf 'refusing: less than 2 GB free\n' >&2; exit 1; }

start=$(date +%s)
progress="docs/automation/progress.md"
[ -f "$progress" ] || printf '# Progress\n\n' > "$progress"

prompt=$(mktemp)
trap 'rm -f "$prompt"' EXIT
for i in $(seq 1 "$iterations"); do
  now=$(date +%s)
  if [ $((now - start)) -gt $((max_minutes * 60)) ]; then
    printf 'stopping: time budget reached\n'; break
  fi
  {
    printf 'Read AGENTS.md and docs/engineering/workflow.md.\n'
    printf 'Pick exactly one actionable GitHub issue labelled ready-for-agent'
    [ -n "$ticket" ] && printf ' (prefer #%s)' "$ticket"
    printf ' whose blockers are closed.\n'
    printf 'Implement the smallest complete solution. Run ./bin/tpl check.\n'
    printf 'Commit the verified change. Do not push, merge, rebase or reset.\n'
    printf 'Append one line to %s: iteration, issue, commit, result.\n' "$progress"
  } > "$prompt"
  printf '== iteration %s\n' "$i"
  if ! bash -c "$agent_cmd" < "$prompt"; then
    fails=$((fails + 1))
    printf 'agent failed (%s consecutive)\n' "$fails"
    [ "$fails" -ge 3 ] && { printf 'stopping: three consecutive failures\n'; break; }
    continue
  fi
  if [ -z "$(git status --porcelain)" ]; then
    printf 'no changes; stopping\n'; break
  fi
  if ./bin/tpl check >/tmp/tpl-ralph-check.log 2>&1; then
    git add -A
    git commit -q -m "ralph: iteration $i"
    printf 'committed %s\n' "$(git rev-parse --short HEAD)"
    fails=0
  else
    fails=$((fails + 1))
    printf 'check failed; see /tmp/tpl-ralph-check.log\n'
    [ "$fails" -ge 3 ] && { printf 'stopping: three consecutive failures\n'; break; }
  fi
done
printf 'done after %s iteration(s)\n' "$i"
