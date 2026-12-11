#!/usr/bin/env bash
# Project Pilot: start, status and resume. One checkpoint; local work first.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
state=${TPL_STATE:-$root/docs/automation/state.md}
phases="setup grill spec tickets implement review retro done"
template_slug=$(sed -n 's/^old_slug=//p' "$root/scripts/init-repo.sh" | head -1)
[ -n "$template_slug" ] || { printf 'cannot read the template slug from scripts/init-repo.sh\n' >&2; exit 2; }

usage() {
  cat <<'TXT'
usage: pilot.sh detect [--first] TEXT
       pilot.sh start [--title TEXT] [--purpose TEXT] [--quiet]
       pilot.sh status [--brief]
       pilot.sh resume
       pilot.sh phase NAME
       pilot.sh concern TEXT
TXT
}

fail() { printf '%s\n' "$*" >&2; exit 2; }

field() {
  [ -f "$state" ] || return 0
  sed -n "s/^$1: //p" "$state" | head -1
}

is_pilot() { [ "$(field Mode)" = pilot ]; }

is_template_origin() {
  local origin=$1
  case "$origin" in
    "https://github.com/$template_slug"|"https://github.com/$template_slug.git"|\
    "git@github.com:$template_slug.git"|"ssh://git@github.com/$template_slug.git")
      return 0 ;;
  esac
  return 1
}

gh_ready() { command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; }

detect() {
  python3 - "$@" <<'PY'
import re
import sys

args = [arg for arg in sys.argv[1:] if arg != "--first"]
text = " ".join(args) if args else sys.stdin.read()
norm = re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()
words = norm.split()

greetings = {
    "hello", "hi", "hey", "hiya", "howdy", "yo", "sup", "greetings",
    "hello there", "hi there", "hey there", "good morning",
    "good afternoon", "good evening", "what s up", "whats up",
}
exact = {
    "start", "begin", "initialize", "initialise", "setup", "set up",
    "bootstrap", "kickoff", "kick off", "get started", "lets start",
    "lets begin", "lets go", "let s start", "let s begin", "let s go",
    "new project", "start a project", "start the project", "start this project",
    "initialize this repository", "initialize this repo", "set up this project",
    "set up this repo", "setup this project", "setup this repo",
    "bootstrap this project", "bootstrap this repo", "create a new project",
    "create the project", "i want to build", "i want to start",
    "i want to create", "help me start", "can we start", "shall we start",
    "ready to start", "time to start",
}
phrases = (
    "new project", "start a project", "start the project", "start this project",
    "initialize this repository", "initialize this repo", "set up this project",
    "set up this repo", "setup this project", "setup this repo", "get started",
    "kick off", "bootstrap this project", "bootstrap this repo",
    "create a new project", "create the project", "let s build", "lets build",
    "i want to build", "i want to start", "i want to create", "help me start",
    "can we start", "shall we start", "ready to start", "time to start",
)
verbs = {"start", "begin", "initialize", "initialise", "setup", "bootstrap", "kickoff"}
deny = {
    "server", "app", "build", "test", "tests", "database", "db", "docker",
    "container", "process", "job", "task", "dev", "service", "cluster",
}

deny_pattern = re.compile(
    r"\b(?:start|begin|initialize|initialise|setup|set up|bootstrap|kick off)\s+"
    r"(?:the|a|this|my)?\s*"
    r"(?:server|app|build|tests?|database|db|docker|container|process|job|task|dev|service|cluster)\b"
)
if deny_pattern.search(norm):
    print("no start request")
    sys.exit(1)
if not norm:
    print("no start request")
    sys.exit(1)
if norm in greetings or norm in exact or words[0] in greetings:
    print("start request")
    sys.exit(0)
for phrase in phrases:
    if phrase in norm:
        print("start request")
        sys.exit(0)

if words[0] == "set" and len(words) > 1 and words[1] == "up":
    rest = words[2:]
elif words[0] in verbs:
    rest = words[1:]
else:
    print("no start request")
    sys.exit(1)

if rest and rest[0] in {"the", "this", "a"}:
    rest = rest[1:]
if rest and rest[0] in deny:
    print("no start request")
    sys.exit(1)
if not rest or rest[0] in {"project", "projects", "repo", "repository"}:
    print("start request")
    sys.exit(0)
print("no start request")
sys.exit(1)
PY
}

next_for() {
  case "$1" in
    setup) printf '%s' "Follow .agents/skills/setup-matt-pocock-skills/SKILL.md, then run scripts/pilot.sh phase grill" ;;
    grill) printf '%s' "Run Grill With Docs; record glossary terms and ADRs, then run scripts/pilot.sh phase spec" ;;
    spec) printf '%s' "Run To Spec; publish the spec, then run scripts/pilot.sh phase tickets" ;;
    tickets) printf '%s' "Run To Tickets with blocking edges, then run scripts/pilot.sh phase implement" ;;
    implement) printf '%s' "Run the first unblocked ticket with Ralph" ;;
    review) printf '%s' "Run Code Review against the spec and the standards, then run scripts/pilot.sh phase retro" ;;
    retro) printf '%s' "Run Retro; record the result, then run scripts/pilot.sh phase done" ;;
    done) printf '%s' "Done" ;;
    *) return 1 ;;
  esac
}

show_status() {
  local brief=${1:-0}
  if ! is_pilot; then
    printf 'No active Pilot.\n'
    return 0
  fi
  local task phase next_action head_recorded head_now files digest path entry expected current
  task=$(field Task)
  phase=$(field Phase)
  next_action=$(field Next)
  if [ "$brief" -eq 1 ]; then
    printf 'Pilot: %s | %s\n' "${phase:--}" "$next_action"
  else
    printf 'Pilot: %s\nPhase: %s\nNext: %s\n' "${task:--}" "${phase:--}" "$next_action"
  fi

  head_recorded=$(field HEAD)
  head_now=$(git rev-parse --short HEAD 2>/dev/null || true)
  if [ -n "$head_recorded" ] && [ -n "$head_now" ] && [ "$head_recorded" != "$head_now" ]; then
    printf 'Stale: HEAD changed\n'
  fi
  files=$(field Files)
  digest=$(field Files-digest)
  if [ -n "$files" ] && [ "$files" != "-" ] && [ -n "$digest" ]; then
    local -a paths
    IFS=',' read -r -a paths <<< "$files"
    for path in "${paths[@]}"; do
      path=$(printf '%s' "$path" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
      [ -n "$path" ] || continue
      entry=$(printf '%s' "$digest" | tr ';' '\n' | grep -F "$path=" | head -1 || true)
      expected=${entry#"$path="}
      current=$(git hash-object -- "$path" 2>/dev/null || printf missing)
      if [ -n "$expected" ] && [ "$expected" != "$current" ]; then
        printf 'Stale: %s\n' "$path"
      fi
    done
  fi
}

start() {
  local title_arg="" purpose_arg="" quiet=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --title) [ "$#" -ge 2 ] || fail "--title needs a value"; title_arg=$2; shift 2 ;;
      --purpose) [ "$#" -ge 2 ] || fail "--purpose needs a value"; purpose_arg=$2; shift 2 ;;
      --quiet) quiet=1; shift ;;
      *) fail "unknown start option: $1" ;;
    esac
  done

  if is_pilot; then
    printf 'Resuming the active Pilot.\n'
    show_status
    return 0
  fi

  local origin
  origin=$(git remote get-url origin 2>/dev/null || true)
  if [ -z "$origin" ]; then
    fail "Add a GitHub origin remote first, then run scripts/pilot.sh start."
  fi
  if is_template_origin "$origin"; then
    fail "This is the template repository. Create a child repository from it first."
  fi

  local -a setup_args=()
  [ -n "$title_arg" ] && setup_args+=(--title "$title_arg")
  [ -n "$purpose_arg" ] && setup_args+=(--purpose "$purpose_arg")
  local setup_out=""
  if ! setup_out=$(scripts/init-repo.sh "${setup_args[@]}" 2>&1); then
    printf '%s\n' "$setup_out" >&2
    fail "The setup command failed. Fix the cause, then run scripts/pilot.sh start again."
  fi
  [ "$quiet" -eq 1 ] || printf '%s\n' "$setup_out"

  local title name
  title=$(sed -n '1s/^# //p' README.md 2>/dev/null | head -1 || true)
  name=${origin##*/}
  name=${name%.git}
  title=${title:-$name}
  [ -n "$title" ] || title="New project"

  scripts/checkpoint.sh write \
    --task "Pilot: $title" \
    --mode pilot \
    --phase setup \
    --requirements "Run the setup skill once; then Grill With Docs; keep the record current" \
    --files "AGENTS.md,GLOSSARY.md,README.md" \
    --next "$(next_for setup)" \
    --validation "pilot start; init-repo.sh" \
    --notes "Pilot record; all start work uses this record" >/dev/null

  [ "$quiet" -eq 1 ] && return 0
  printf '\nPilot started for %s.\n' "$title"
  printf 'Phase: setup\n'
  printf 'Next: %s.\n' "$(next_for setup)"
  if ! gh_ready; then
    printf '\nGitHub steps are pending: gh auth login && ./scripts/init-repo.sh\n'
  fi
}

set_phase() {
  local target=${1:-}
  [ -n "$target" ] || fail "phase needs a name"
  case " $phases " in
    *" $target "*) ;;
    *) fail "unknown phase: $target (known: $phases)" ;;
  esac
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  local next_action
  next_action=$(next_for "$target") || fail "no next action for phase $target"
  python3 - "$state" "$target" "$next_action" <<'PY'
from datetime import datetime, timezone
import sys

path, phase, next_action = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, encoding="utf-8").read().splitlines()
now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
seen_phase = False
seen_next = False
out = []
for line in lines:
    if line.startswith("Updated: "):
        line = "Updated: " + now
    elif line.startswith("Phase: "):
        line = "Phase: " + phase
        seen_phase = True
    elif line.startswith("Next: "):
        line = "Next: " + next_action
        seen_next = True
    out.append(line)
if not seen_phase:
    for index, line in enumerate(out):
        if line.startswith("Mode: "):
            out.insert(index + 1, "Phase: " + phase)
            break
if not seen_next:
    out.append("Next: " + next_action)
import os
import tempfile

fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path) or ".", prefix=".state.")
try:
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write("\n".join(out) + "\n")
    os.replace(tmp, path)
except Exception:
    try:
        os.unlink(tmp)
    except OSError:
        pass
    raise
PY
  printf 'phase: %s\nNext: %s\n' "$target" "$next_action"
}

concern() {
  [ "${1:-}" = "--" ] && shift
  local text="$*"
  text=$(printf '%s' "$text" | tr '\n' ' ' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  [ -n "$text" ] || fail "concern needs the concern text"
  if ! is_pilot; then
    start --quiet
  fi
  local phase files next_action
  phase=$(field Phase)
  [ "$phase" = setup ] || phase=grill
  files=$(field Files)
  [ -n "$files" ] && [ "$files" != "-" ] || files="AGENTS.md,GLOSSARY.md,README.md"
  if [ "$phase" = setup ]; then
    next_action="Finish the setup: follow .agents/skills/setup-matt-pocock-skills/SKILL.md, then run scripts/pilot.sh phase grill"
  else
    next_action=$(next_for grill)
  fi
  scripts/checkpoint.sh write \
    --task "Concern: $text" \
    --mode pilot \
    --phase "$phase" \
    --requirements "Concern: $text. One flow: Grill With Docs, To Spec, To Tickets, Implement, Retro." \
    --files "$files" \
    --next "$next_action" \
    --validation "pilot concern" \
    --notes "One concern flow; the agent runs the skills" >/dev/null

  local steps=(
    "Grill With Docs|grill and domain-model; write the glossary and ADRs.|spec"
    "To Spec|synthesize the spec and publish it.|tickets"
    "To Tickets|tracer bullets with blocking edges.|implement"
    "Implement one ticket|TDD and Code Review are inside.|retro"
    "Retro|turn the causes into checks, docs or tickets.|done"
  )
  printf '\nConcern: %s\nPhase now: %s\n' "$text" "$phase"
  if [ "$phase" = setup ]; then
    printf 'Step 0 (do first): finish setup — %s\n' "$next_action"
    printf '   then: ./scripts/pilot.sh phase grill\n\n'
  fi
  printf 'One flow, in order (Code Review is inside Implement):\n'
  local index=1 entry title description after
  for entry in "${steps[@]}"; do
    IFS='|' read -r title description after <<< "$entry"
    printf '%d. %s — %s\n' "$index" "$title" "$description"
    printf '   after: ./scripts/pilot.sh phase %s\n' "$after"
    index=$((index + 1))
  done
}

command=${1:-}
case "$command" in
  detect) shift; detect "$@" ;;
  start) shift; start "$@" ;;
  status)
    shift
    brief=0
    [ "${1:-}" = "--brief" ] && brief=1
    show_status "$brief" ;;
  resume)
    is_pilot || fail "No active Pilot. Say hello or start."
    printf 'Resuming.\n'
    show_status ;;
  phase) shift; set_phase "${1:-}" ;;
  concern) shift; concern "$@" ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
