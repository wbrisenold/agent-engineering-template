#!/usr/bin/env bash
# Bounded autonomous loop. One ticket, one agent run, one commit per iteration.
# Never pushes, merges or resets. Progress: docs/automation/progress.md.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
iterations=1
iterations_given=0
max_minutes=60
agent_cmd=""
ticket_arg=""
branch_arg=""
all=0
exclude_csv=""
inline=0
inline_finish=0
fails=0
failed_any=0

while [ $# -gt 0 ]; do
  case "$1" in
    --iterations) iterations=${2:?}; iterations_given=1; shift 2 ;;
    --max-minutes) max_minutes=${2:?}; shift 2 ;;
    --agent) agent_cmd=${2:?}; shift 2 ;;
    --ticket) ticket_arg=${2:?}; shift 2 ;;
    --branch) branch_arg=${2:?}; shift 2 ;;
    --all) all=1; shift ;;
    --inline) inline=1; shift ;;
    --finish) inline_finish=1; shift ;;
    --exclude)
      [ "$#" -ge 2 ] || { printf 'refusing: --exclude needs a ticket number\n' >&2; exit 2; }
      case "$2" in ''|*[!0-9,]*) printf 'refusing: --exclude takes numbers, comma-separated\n' >&2; exit 2 ;; esac
      exclude_csv="${exclude_csv:+$exclude_csv,}$2"
      shift 2 ;;
    *) printf 'unknown option %s\n' "$1" >&2; exit 2 ;;
  esac
done
if [ "$inline" -eq 1 ] && [ "$inline_finish" -eq 1 ]; then
  printf 'refusing: --inline and --finish are separate steps\n' >&2
  exit 2
fi
if [ "$inline" -eq 1 ] && [ -n "$agent_cmd" ]; then
  printf 'refusing: --inline prepares the prompt; do not pass --agent\n' >&2
  exit 2
fi
if [ "$inline" -eq 0 ] && [ "$inline_finish" -eq 0 ] && [ -z "$agent_cmd" ]; then
  printf 'usage: ralph.sh --agent "<command reading stdin>" [--iterations N] [--max-minutes M] [--ticket N] [--branch NAME] [--all] [--exclude N[,N]]\n' >&2
  printf '       ralph.sh --inline [--ticket N]\n' >&2
  printf '       ralph.sh --finish\n' >&2
  exit 2
fi
case "$iterations" in ''|*[!0-9]*) printf 'refusing: --iterations must be a whole number\n' >&2; exit 2 ;; esac
case "$max_minutes" in ''|*[!0-9]*) printf 'refusing: --max-minutes must be a whole number\n' >&2; exit 2 ;; esac
[ "$iterations" -gt 0 ] || { printf 'done after 0 iterations\n'; exit 0; }
if [ "$all" -eq 1 ] && [ -n "$ticket_arg" ]; then
  printf 'refusing: --all and --ticket are mutually exclusive\n' >&2
  exit 2
fi
if [ "$inline" -eq 1 ] && [ "$all" -eq 1 ]; then
  printf 'refusing: --inline prepares one ticket; run it again after --finish\n' >&2
  exit 2
fi
if [ "$inline_finish" -eq 1 ] && [ -n "$agent_cmd" ]; then
  printf 'refusing: --finish does not run an agent\n' >&2
  exit 2
fi
if [ "$all" -eq 1 ] && [ "$iterations_given" -eq 0 ]; then
  iterations=100
fi

free_kb=$(df -Pk . | awk 'NR==2 {print $4}')
[ "$free_kb" -gt 2097152 ] || { printf 'refusing: less than 2 GB free\n' >&2; exit 1; }

# The external loop prepares from a clean tree. Inline finish consumes the
# changes the current agent made.
if [ "$inline_finish" -eq 0 ] && [ -n "$(git status --porcelain)" ]; then
  printf 'refusing: working tree is dirty; commit or stash first\n' >&2
  exit 1
fi

if [ "$inline" -eq 0 ] && [ "$inline_finish" -eq 0 ]; then
  if [ -z "$branch_arg" ]; then
    branch_arg="ralph/$(date +%Y%m%d-%H%M%S)-$$"
  fi
  if [ -n "$branch_arg" ]; then
    if ! git checkout -b "$branch_arg" >/dev/null 2>&1; then
      printf 'refusing: cannot create branch %s\n' "$branch_arg" >&2
      exit 1
    fi
    printf 'branch: %s\n' "$branch_arg"
  fi
fi

start=$(date +%s)
progress="docs/automation/progress.md"
tmpdir=$(mktemp -d)
prompt="$tmpdir/prompt"
log="$tmpdir/check.log"
inline_dir="$(git rev-parse --git-dir)/ralph-inline"
inline_ticket="$inline_dir/ticket"
inline_prompt="$inline_dir/prompt"
trap 'rm -rf "$tmpdir"' EXIT

if [ "$all" -eq 1 ]; then
  printf 'all tickets: draining the ready queue, up to %s iteration(s)\n' "$iterations"
fi

printf '== rtk\n'
rtk_note="unavailable; run verification commands raw"
if rtk_out=$(scripts/rtk.sh ensure 2>&1); then
  rtk_dir=$(printf '%s\n' "$rtk_out" | sed -n 's/^RTK_DIR=//p' | head -1)
  if [ -n "$rtk_dir" ]; then
    PATH="$rtk_dir:$PATH"
    export PATH
  fi
  rtk_note="available at $(command -v rtk); prefix noisy verification commands with rtk"
  printf 'rtk available at %s for this run\n' "$(command -v rtk)"
else
  printf '%s\n' "$rtk_out" > "$tmpdir/rtk.log"
  printf 'rtk install failed; continuing with raw output\n'
  tail -3 "$tmpdir/rtk.log" || true
fi

ctx_note="unavailable; keep raw output"
if ctx_json=$(scripts/context-mode.sh status --json 2>/dev/null); then
  if printf '%s' "$ctx_json" | grep -q '"readiness": "configured"'; then
    ctx_note="ready; route large logs, diffs and searches through ctx_execute or ctx_batch, then re-run raw after a failure"
  else
    ctx_note="present but not configured; keep raw output"
  fi
fi

next_ticket() {
  if ! command -v gh >/dev/null 2>&1; then
    printf 'queue error: gh is missing\n' >&2
    return 2
  fi
  if ! gh auth status >/dev/null 2>&1; then
    printf 'queue error: gh is not authenticated\n' >&2
    return 2
  fi
  local issues
  if ! issues=$(gh issue list --label ready-for-agent --state open --limit 100 \
    --json number,title,blockedBy 2>"$tmpdir/gh.log"); then
    printf 'queue error: gh issue list failed\n' >&2
    tail -3 "$tmpdir/gh.log" >&2 || true
    return 2
  fi
  printf '%s' "$issues" | python3 "$root/scripts/next-ticket.py" --exclude "$exclude_csv"
}

make_prompt() {
  local current_ticket=$1
  {
    printf 'Read AGENTS.md, docs/agents/audit.md, docs/agents/routing.md and docs/agents/context-management.md.\n'
    printf 'Default policy: read docs/engineering/agent-policy.md and follow .agents/skills/ponytail/SKILL.md and .agents/skills/caveman/SKILL.md.\n'
    printf 'Also read .agents/custom-skills/audit/SKILL.md, .agents/custom-skills/context-management/SKILL.md and .agents/custom-skills/codebase-discovery/SKILL.md.\n'
    printf 'RTK is %s. Use rtk bypass when compacted output is unclear; do not install a harness hook.\n' "$rtk_note"
    printf 'Context Mode is %s.\n' "$ctx_note"
    printf 'Implement GitHub issue #%s (labelled ready-for-agent; its blockers are closed).\n' "$current_ticket"
    printf 'Run the proportionate pre-execution audit; follow the routing table; keep a checkpoint with scripts/checkpoint.sh when work spans steps.\n'
    printf 'Implement the smallest complete solution. Run ./bin/tpl check.\n'
    printf 'Before finishing, run the post-execution audit against the issue requirements, scope, docs and secrets. Self-review is not independent review; say which one you did.\n'
    printf 'Do not commit: the loop runs the gate and commits. Do not push, merge, rebase or reset.\n'
    printf 'End with one short line: what changed and what you did not check.\n'
  } > "$prompt"
}

inline_prepare() {
  local current_ticket title
  current_ticket=$ticket_arg
  if [ -z "$current_ticket" ]; then
    local rc=0
    current_ticket=$(next_ticket) || rc=$?
    if [ "$rc" -eq 3 ]; then
      printf 'stopping: the ready queue is blocked; see the blockers above\n' >&2
      return 1
    fi
    if [ "$rc" -ne 0 ]; then
      printf 'stopping: the ticket queue could not be read\n' >&2
      return 1
    fi
    if [ -z "$current_ticket" ]; then
      printf 'no startable ready-for-agent ticket remains\n'
      return 0
    fi
  fi
  # An active Pilot owns its record. Do not replace it with a generic one.
  if [ -x scripts/checkpoint.sh ] && ! grep -qx 'Mode: pilot' "$root/docs/automation/state.md" 2>/dev/null; then
    scripts/checkpoint.sh write \
      --task "Ralph inline: issue #$current_ticket" \
      --issue "$current_ticket" \
      --requirements "Issue #$current_ticket requirements (tracker)" \
      --next "Implement issue #$current_ticket" \
      --validation "not run" \
      --notes "Ralph inline iteration" >/dev/null 2>&1 ||
      printf 'warning: checkpoint write failed\n'
  fi
  make_prompt "$current_ticket"
  mkdir -p "$inline_dir"
  printf '%s\n' "$current_ticket" > "$inline_ticket"
  cp "$prompt" "$inline_prompt"
  title=""
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    title=$(gh issue view "$current_ticket" --json title -q .title 2>/dev/null || true)
  fi
  printf 'inline ticket: #%s%s\n' "$current_ticket" "${title:+ $title}"
  printf 'prompt: %s\n' "$inline_prompt"
  printf 'Run the work in this session, then run: ./bin/tpl ralph --finish\n'
  cat "$inline_prompt"
}

inline_finish_mode() {
  local current_ticket title message sha
  [ -f "$inline_ticket" ] || { printf 'refusing: no inline ticket prepared; run --inline first\n' >&2; return 1; }
  current_ticket=$(cat "$inline_ticket")
  [ -n "$current_ticket" ] || { printf 'refusing: the inline ticket record is empty\n' >&2; return 1; }
  if [ -z "$(git status --porcelain)" ]; then
    printf 'refusing: no changes to finish for issue #%s\n' "$current_ticket" >&2
    return 1
  fi
  if ! ./bin/tpl check >"$log" 2>&1; then
    printf 'check failed; changes left in the tree\n' >&2
    tail -20 "$log" >&2 || true
    return 1
  fi
  mkdir -p "$(dirname "$progress")"
  [ -f "$progress" ] || printf '# Progress\n\n' > "$progress"
  printf -- '- inline, issue #%s, committed\n' "$current_ticket" >> "$progress"
  git add -A
  title=""
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    title=$(gh issue view "$current_ticket" --json title -q .title 2>/dev/null || true)
  fi
  message="ralph: #$current_ticket"
  [ -n "$title" ] && message="$message $title"
  git commit -q -m "$message"
  sha=$(git rev-parse --short HEAD)
  printf 'committed %s for issue #%s\n' "$sha" "$current_ticket"
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh issue close "$current_ticket" --comment "Done in $sha." >/dev/null 2>&1 || true
  fi
  rm -rf "$inline_dir"
}

if [ "$inline_finish" -eq 1 ]; then
  inline_finish_mode
  exit $?
fi

if [ "$inline" -eq 1 ]; then
  inline_prepare
  exit $?
fi

for i in $(seq 1 "$iterations"); do
  now=$(date +%s)
  if [ $((now - start)) -gt $((max_minutes * 60)) ]; then
    printf 'stopping: time budget reached\n'; break
  fi
  current_ticket=$ticket_arg
  if [ -z "$current_ticket" ]; then
    rc=0
    current_ticket=$(next_ticket) || rc=$?
    if [ "$rc" -eq 3 ]; then
      printf 'stopping: the ready queue is blocked; see the blockers above\n' >&2
      exit 1
    fi
    if [ "$rc" -ne 0 ]; then
      printf 'stopping: the ticket queue could not be read\n' >&2
      exit 1
    fi
    if [ -z "$current_ticket" ]; then
      printf 'no startable ready-for-agent ticket remains\n'
      break
    fi
  fi
  if [ -x scripts/checkpoint.sh ]; then
    scripts/checkpoint.sh write \
      --task "Ralph iteration $i: issue #$current_ticket" \
      --issue "$current_ticket" \
      --requirements "Issue #$current_ticket requirements (tracker)" \
      --next "Implement issue #$current_ticket" \
      --validation "not run" \
      --notes "Ralph iteration $i" >/dev/null 2>&1 ||
      printf 'warning: checkpoint write failed\n'
  fi
  make_prompt "$current_ticket"
  printf '== iteration %s\n' "$i"
  if ! bash -c "$agent_cmd" < "$prompt"; then
    fails=$((fails + 1))
    failed_any=1
    printf 'agent failed (%s consecutive)\n' "$fails"
    [ "$fails" -ge 3 ] && { printf 'stopping: three consecutive failures\n'; break; }
    continue
  fi
  if [ -z "$(git status --porcelain)" ]; then
    printf 'agent made no changes; stopping without closing #%s\n' "$current_ticket" >&2
    if [ "$all" -eq 1 ] || { [ -n "$ticket_arg" ] && [ "$ticket_arg" != 0 ]; }; then
      failed_any=1
    fi
    break
  fi
  mkdir -p "$(dirname "$progress")"
  [ -f "$progress" ] || printf '# Progress\n\n' > "$progress"
  if ./bin/tpl check >"$log" 2>&1; then
    printf -- '- iteration %s, issue #%s, committed\n' "$i" "$current_ticket" >> "$progress"
    git add -A
    title=""
    if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
      title=$(gh issue view "$current_ticket" --json title -q .title 2>/dev/null || true)
    fi
    message="ralph: #$current_ticket"
    [ -n "$title" ] && message="$message $title"
    git commit -q -m "$message"
    sha=$(git rev-parse --short HEAD)
    printf 'committed %s for issue #%s\n' "$sha" "$current_ticket"
    ticket_arg=""
    if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
      gh issue close "$current_ticket" --comment "Done in $sha." >/dev/null 2>&1 || true
    fi
    fails=0
  else
    fails=$((fails + 1))
    failed_any=1
    printf 'check failed; see log below\n'
    tail -20 "$log" || true
    printf 'agent changes left in the tree: commit or revert them before the next run\n' 
    [ "$fails" -ge 3 ] && { printf 'stopping: three consecutive failures\n'; break; }
  fi
done
printf 'done after %s iteration(s)\n' "$i"
if [ -n "$branch_arg" ]; then
  printf 'branch: %s (review and merge; no push)\n' "$branch_arg"
fi
if [ "$failed_any" -eq 1 ]; then
  printf 'result: at least one iteration failed\n' >&2
  exit 1
fi
