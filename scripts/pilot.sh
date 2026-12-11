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
       pilot.sh adopt [--task TEXT] [--phase NAME]
       pilot.sh status [--brief]
       pilot.sh resume
       pilot.sh phase NAME
       pilot.sh grill [--conversation PATH]
       pilot.sh research --query TEXT [--fixture PATH] [--mock]
       pilot.sh role --name ROLE --reason TEXT
       pilot.sh unblock --text TEXT --parent N
       pilot.sh grill-done --text TEXT [--source PATH] [--limit N] [--yes|--skip]
       pilot.sh prototype --begin | --answer TEXT
       pilot.sh spec --text TEXT [--title TEXT] [--publish]
       pilot.sh spec --approve
       pilot.sh tickets --text TEXT [--publish]
       pilot.sh tickets --approve
       pilot.sh implement [--done] [--agent COMMAND]
       pilot.sh review --text TEXT [--independent] [--approve]
       pilot.sh retro --text TEXT [--done]
       pilot.sh check
       pilot.sh concern TEXT

TEXT must contain the eight spec sections and a source-cited Research brief.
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
    grill) printf '%s' "Run scripts/pilot.sh research --query '<the product question>' for a source-cited brief. Then run Grill With Docs. Ask first what kind of project this is and what the user wants to make; do not ask about keeping the template or whether setup is enough. Cover Problem, Objectives, Stories, Requirements, Constraints, Acceptance criteria, Exclusions and Risks, and cite the research brief. Then run scripts/pilot.sh grill-done --text '<the full summary>'; review the matches, then rerun with --yes to install or --skip" ;;
    spec) printf '%s' "Write the spec with scripts/pilot.sh spec --text '<the eight-section spec>' [--publish]; review it, then run scripts/pilot.sh spec --approve" ;;
    tickets) printf '%s' "Run scripts/pilot.sh tickets --text '<the ticket plan>' [--publish]; review it, then run scripts/pilot.sh tickets --approve" ;;
    implement) printf '%s' "Prepare the frontier ticket with scripts/pilot.sh implement; after the work and inline finish, run scripts/pilot.sh implement --done" ;;
    review) printf '%s' "Review the slice against the spec and standards; record findings with scripts/pilot.sh review --text '<findings>' --approve" ;;
    retro) printf '%s' "Run Retro; record the causes and a conversion with scripts/pilot.sh retro --text '<retro>' --done" ;;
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
  local task phase next_action agency head_recorded head_now files digest path entry expected current
  task=$(field Task)
  phase=$(field Phase)
  next_action=$(field Next)
  local role reason
  role=$(field Role)
  reason=$(field "Role reason")
  if [ "$brief" -eq 1 ]; then
    printf 'Pilot: %s | %s\n' "${phase:--}" "$next_action"
  else
    printf 'Pilot: %s\nPhase: %s\nNext: %s\n' "${task:--}" "${phase:--}" "$next_action"
    agency=$(field Agency)
    [ -z "$agency" ] || printf 'Agency: %s\n' "$agency"
    [ -z "$(field Evidence)" ] || printf 'Evidence: %s\n' "$(field Evidence)"
  fi
  if [ -n "$role" ]; then
    printf 'Role: %s\n' "$role"
    [ -z "$reason" ] || printf 'Role reason: %s\n' "$reason"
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

adopt() {
  local task="" phase=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --task) [ "$#" -ge 2 ] || fail "--task needs a value"; task=$2; shift 2 ;;
      --phase) [ "$#" -ge 2 ] || fail "--phase needs a value"; phase=$2; shift 2 ;;
      *) fail "unknown adopt option: $1" ;;
    esac
  done
  if [ -f "$state" ] && grep -q '^Mode: pilot' "$state"; then
    fail "A Pilot record already exists; use scripts/pilot.sh status."
  fi
  local evidence=""
  if [ -n "$phase" ]; then
    case " $phases " in *" $phase "*) ;; *) fail "unknown phase: $phase" ;; esac
    evidence="explicit --phase"
  elif [ -f "$(dirname "$state")/retro.md" ]; then
    phase=retro; evidence="docs/automation/retro.md"
  elif [ -f "$(dirname "$state")/review.md" ]; then
    phase=review; evidence="docs/automation/review.md"
  elif [ -f "$(dirname "$state")/spec.md" ]; then
    phase=spec; evidence="docs/automation/spec.md"
  elif [ -d "$(dirname "$state")/tickets" ]; then
    phase=tickets; evidence="docs/automation/tickets"
  elif git rev-parse --verify HEAD >/dev/null 2>&1 && [ -n "$(git ls-files | head -1)" ]; then
    phase=implement; evidence="tracked files at HEAD $(git rev-parse --short HEAD)"
  else
    phase=setup; evidence="no tracked files and no Pilot artefacts"
  fi
  [ -n "$task" ] || task=$(sed -n '1s/^# //p' README.md 2>/dev/null | head -1 || true)
  [ -n "$task" ] || task=$(basename "$root")
  local files="README.md,AGENTS.md"
  [ -f GLOSSARY.md ] && files="$files,GLOSSARY.md"
  scripts/checkpoint.sh write \
    --task "Pilot: $task" \
    --mode pilot \
    --phase "$phase" \
    --requirements "Adopt the existing project without rewriting source or docs; keep the phase evidence and record current" \
    --files "$files" \
    --next "$(next_for "$phase")" \
    --validation "pilot adopt" \
    --notes "Adopted from $evidence" >/dev/null
  record_field Evidence "$evidence"
  printf 'Pilot adopted for %s.\nPhase: %s\nEvidence: %s\nNext: %s\n' "$task" "$phase" "$evidence" "$(next_for "$phase")"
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
    --requirements "Run the setup skill once; then Grill With Docs by asking what kind of project this is and what the user wants to make; finish the grill with grill-done; keep the record current" \
    --files "AGENTS.md,GLOSSARY.md,README.md" \
    --next "$(next_for setup)" \
    --validation "pilot start; init-repo.sh" \
    --notes "Pilot record; all start work uses this record" >/dev/null

  [ "$quiet" -eq 1 ] && return 0
  if [ -x scripts/harness.sh ]; then
    local harness_line
    if harness_line=$(scripts/harness.sh detect 2>/dev/null); then
      printf 'Harness: %s\n' "$harness_line"
    else
      printf 'Harness: ambiguous; ask the user to pick Freebuff, Claude Code or Codex, then run ./bin/tpl harness setup.\n'
    fi
  fi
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
  if [ "$target" = tickets ]; then
    [ "$(field SpecApproved)" = yes ] || fail "Approve the spec with scripts/pilot.sh spec --approve before phase tickets."
    [ -n "$(field Spec)" ] || fail "Write the spec with scripts/pilot.sh spec --text '<the eight-section spec>' before phase tickets."
  fi
  if [ "$target" = implement ]; then
    [ "$(field TicketsApproved)" = yes ] || fail "Approve the ticket plan with scripts/pilot.sh tickets --approve before phase implement."
    [ -n "$(field Tickets)" ] || fail "Write the ticket plan with scripts/pilot.sh tickets --text '<the ticket plan>' before phase implement."
    [ -n "$(field Frontier)" ] && [ "$(field Frontier)" != empty ] || fail "The ticket plan has no unblocked frontier ticket."
  fi
  if [ "$target" = done ]; then
    [ -n "$(field Retro)" ] || fail "Record the Retro with scripts/pilot.sh retro --text '<retro>' before phase done."
  fi
  if [ "$target" = spec ]; then
    local current agency grill
    current=$(field Phase)
    case "$current" in
      setup) fail "Finish setup and grill before phase spec." ;;
      grill)
        agency=$(field Agency)
        case "$agency" in
          installed|installed:*|none|skipped|skipped:*) ;;
          *) fail "Run scripts/pilot.sh grill-done --text '<full eight-section summary with a cited research brief>' before phase spec." ;;
        esac
        grill=$(field Grill)
        [ "$grill" = "grill-summary.md" ] && [ -s "$(dirname "$state")/grill-summary.md" ] ||
          fail "The recorded Grill summary is missing. Run scripts/pilot.sh grill-done --text '<full eight-section summary with a cited research brief>' before phase spec."
        [ "$(field ResearchStatus)" = recorded ] && [ -s "$(dirname "$state")/research-brief.md" ] ||
          fail "The recorded research brief is missing. Run scripts/pilot.sh research --query '<the product question>' before phase spec."
        ;;
    esac
  fi
  local next_action
  next_action=$(next_for "$target") || fail "no next action for phase $target"
  python3 - "$state" "$target" "$next_action" <<'PY'
from datetime import datetime, timezone
import sys

path, phase, next_action = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, encoding="utf-8").read().splitlines()
if phase == "grill":
    lines = [line for line in lines if not line.startswith("Agency: ")]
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

record_field() {
  local name=$1 value=$2
  python3 - "$state" "$name" "$value" <<'PY'
import os
import sys
import tempfile

path, name, value = sys.argv[1:4]
lines = open(path, encoding="utf-8").read().splitlines()
seen = False
out = []
for line in lines:
    if line.startswith(name + ": "):
        out.append(name + ": " + value)
        seen = True
    else:
        out.append(line)
if not seen:
    for index, line in enumerate(out):
        if line.startswith("Phase: "):
            out.insert(index + 1, name + ": " + value)
            break
    else:
        out.append(name + ": " + value)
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
}

record_agency() { record_field Agency "$1"; }

record_grill() {
  local summary_file
  summary_file="$(dirname "$state")/grill-summary.md"
  mkdir -p "$(dirname "$summary_file")"
  printf '%s\n' "$1" >"$summary_file"
  record_field Grill "grill-summary.md"
}

grill() {
  local conversation="" answer round_file
  while [ $# -gt 0 ]; do
    case "$1" in
      --conversation) [ $# -ge 2 ] || fail "--conversation needs a path"; conversation=$2; shift 2 ;;
      *) fail "unknown grill option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = grill ] || fail "grill runs in phase grill; current phase: $(field Phase)"
  [ -z "$conversation" ] || [ -f "$conversation" ] || fail "conversation not found: $conversation"
  round_file="$(dirname "$state")/grill-round-1.md"
  python3 - "$conversation" "$round_file" <<'PY'
import sys
from pathlib import Path

conversation = Path(sys.argv[1]) if sys.argv[1] else None
questions = [
    ("What kind of project is this?", "A local-first software project."),
    ("What do you want to make?", "One small useful vertical slice."),
    ("Who is the target user?", "The person with the problem described."),
    ("What is the first useful outcome?", "A user can complete the smallest valuable task."),
]
provided = [line.strip() for line in conversation.read_text(encoding="utf-8").splitlines() if line.strip()] if conversation else []
answers = []
for index, (question, recommendation) in enumerate(questions):
    print(f"{index + 1}. {question}")
    print(f"   Recommended: {recommendation}")
    answer = provided[index] if index < len(provided) else input("   Answer (yes accepts recommendation): ").strip()
    answer = recommendation if answer.lower() == "yes" else answer
    if not answer:
        raise SystemExit("answer cannot be empty")
    answers.append((question, recommendation, answer))
out = ["# Grill round 1", "", "Settled answers:", ""]
for index, (question, recommendation, answer) in enumerate(answers, 1):
    out += [f"{index}. {question}", f"   Recommended: {recommendation}", f"   Answer: {answer}", ""]
Path(sys.argv[2]).write_text("\n".join(out), encoding="utf-8")
PY
  record_field GrillRound "grill-round-1.md"
  record_field Frontier "open"
  printf 'Grill round 1 recorded: %s\n' "$round_file"
}

record_domain_docs() {
  local summary=$1
  python3 - "$summary" "$root/GLOSSARY.md" "$root/docs/adr" <<'PY'
import re
import sys
from pathlib import Path

summary = Path(sys.argv[1]).read_text(encoding="utf-8")
glossary = Path(sys.argv[2])
adr_dir = Path(sys.argv[3])

def section(name):
    match = re.search(rf"(?ms)^##[ \t]+{re.escape(name)}[ \t]*$\n(.*?)(?=^##[ \t]+|\Z)", summary)
    return match.group(1).strip() if match else ""

terms = re.findall(r"(?m)^[-*][ \t]+\*\*(.+?)\*\*:[ \t]*(.+)$", section("Domain terms"))
if terms:
    current = glossary.read_text(encoding="utf-8") if glossary.exists() else "# Glossary\n\n| Term | Meaning |\n| --- | --- |\n"
    rows = []
    for term, meaning in terms:
        if re.search(rf"(?m)^\|[ \t]*{re.escape(term)}[ \t]*\|", current):
            continue
        rows.append(f"| {term.strip()} | {meaning.strip()} |")
    if rows:
        glossary.write_text(current.rstrip() + "\n" + "\n".join(rows) + "\n", encoding="utf-8")

decisions = section("Decisions")
if decisions:
    adr_dir.mkdir(parents=True, exist_ok=True)
    existing = []
    for path in adr_dir.glob("[0-9][0-9][0-9][0-9]-*.md"):
        match = re.match(r"(\d{4})-", path.name)
        if match:
            existing.append(int(match.group(1)))
    number = max(existing, default=0)
    for block in re.split(r"(?m)^###[ \t]+Decision:[ \t]*", decisions)[1:]:
        title, _, body = block.partition("\n")
        if not title.strip():
            continue
        number += 1
        slug = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-") or "decision"
        target = adr_dir / f"{number:04d}-{slug}.md"
        target.write_text(f"# {title.strip()}\n\n{body.strip()}\n", encoding="utf-8")
        print(f"ADR recorded: {target}")
PY
}

# Create one unblock ticket. Print its URL. Return 3 when the ticket exists
# but the parent link failed, 1 when creation failed.
create_unblock_ticket() {
  local title=$1 body=$2 parent=${3:-} url parent_id child_id
  url=$(gh issue create --title "$title" --body-file "$body" --label ready-for-agent 2>&1) || {
    printf '%s\n' "$url" >&2
    return 1
  }
  url=$(printf '%s\n' "$url" | tail -1)
  case "${url##*/}" in
    ''|*[!0-9]*) printf 'unblock: ticket URL has no number: %s\n' "$url" >&2; return 1 ;;
  esac
  printf '%s\n' "$url"
  [ -n "$parent" ] || return 0
  parent_id=$(gh issue view "$parent" --json id -q .id 2>/dev/null) || {
    printf 'unblock: ticket %s created, but parent #%s was not readable.\n' "$url" "$parent" >&2
    return 3
  }
  child_id=$(gh issue view "${url##*/}" --json id -q .id 2>/dev/null) || {
    printf 'unblock: ticket %s created, but its ID was not readable.\n' "$url" >&2
    return 3
  }
  if ! gh api graphql \
    -f query='mutation($issue:ID!,$blocking:ID!){addBlockedBy(input:{issueId:$issue,blockingIssueId:$blocking}){issue{number}}}' \
    -F issue="$parent_id" -F blocking="$child_id" >/dev/null 2>&1; then
    printf 'unblock: ticket %s created, but linking it to #%s failed.\n' "$url" "$parent" >&2
    return 3
  fi
  return 0
}

research_command() {
  local query="" fixture="" mock=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --query) [ "$#" -ge 2 ] || fail "--query needs a value"; query=$2; shift 2 ;;
      --fixture) [ "$#" -ge 2 ] || fail "--fixture needs a value"; fixture=$2; shift 2 ;;
      --mock) mock=1; shift ;;
      *) fail "unknown research option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = grill ] || fail "research runs in phase grill; current phase: $(field Phase)"
  [ -n "$query" ] || fail "research needs --query with the product or market question"
  local dir brief unblock tool version commit work err reason
  dir=$(dirname "$state")
  brief="$dir/research-brief.md"
  unblock="$dir/research-unblock.md"
  tool="$root/tools/last30days/last30days.sh"
  work=$(mktemp -d)
  err="$work/err"

  research_blocked() {
    reason=$(printf '%s' "$1" | tr '\n' ' ' | tr -s ' ' | cut -c1-300)
    {
      printf '# Research unblock\n\n'
      printf -- '- Query: %s\n' "$query"
      printf -- '- Tool: last30days %s (pinned %s)\n' "$version" "$commit"
      printf -- '- Failed: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      printf -- '- Reason: %s\n\n' "$reason"
      printf '## Do not skip\n\n'
      printf 'Research is blocked. Do not write the spec from a guess.\n\n'
      printf '## Options\n\n'
      printf '1. Fix the prerequisites in `tools/last30days/README.md`, then rerun `./scripts/pilot.sh research --query %s`.\n' "$(printf '%q' "$query")"
      printf '2. Open the research unblock ticket:\n\n'
      printf '   `gh issue create --title "Research unblock: %s" --body-file %s`\n\n' "$query" "${unblock#"$root"/}"
      printf '3. Ask the user which path to take.\n'
    } >"$unblock"
    record_field Research ""
    record_field ResearchStatus blocked
    record_field ResearchTool "last30days@$commit"
    record_field ResearchUnblock "$(basename "$unblock")"
    printf 'Research failed: %s\n' "$reason" >&2
    printf 'Unblock record: %s\n' "${unblock#"$root"/}" >&2
    if gh_ready; then
      local url rc=0
      url=$(create_unblock_ticket "Research unblock: $query" "$unblock") || rc=$?
      if [ -n "$url" ]; then
        record_field ResearchUnblock "$url"
        printf 'Research unblock ticket: %s\n' "$url" >&2
      fi
      if [ "$rc" -ne 0 ]; then
        printf 'The research unblock ticket is incomplete. Ask the user, or fix gh.\n' >&2
      fi
    else
      printf 'gh is not ready. Ask the user, or run the printed gh command.\n' >&2
    fi
    rm -rf "$work"
    fail "Research is blocked; phase stays grill. Resolve the research unblock ticket, fix the tool, or ask the user. Do not skip to the spec."
  }

  [ -x "$tool" ] || { version=missing; commit=missing; research_blocked "the runner is missing at tools/last30days/last30days.sh"; }
  version=$(sed -n 's/^version: //p' "$root/tools/last30days/PIN" 2>/dev/null | tr -d '"' | head -1)
  commit=$(sed -n 's/^commit: //p' "$root/tools/last30days/PIN" 2>/dev/null | head -1)
  [ -n "$version" ] && [ -n "$commit" ] || research_blocked "the PIN is missing or unreadable at tools/last30days/PIN"

  local -a args=(--query "$query")
  [ -n "$fixture" ] && args+=(--fixture "$fixture")
  [ "$mock" -eq 1 ] && args+=(--mock)
  if ! "$tool" "${args[@]}" >"$work/report" 2>"$err"; then
    research_blocked "$(cat "$err" 2>/dev/null || printf 'the tool exited with an error')"
  fi
  if ! python3 - "$query" "$version" "$commit" "$work/report" "$brief" <<'PY'
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

query, version, commit, report_path, brief_path = sys.argv[1:6]
raw = Path(report_path).read_text(encoding="utf-8", errors="replace").strip()
urls = []
for match in re.finditer(r"https?://[^\s)\]>]+", raw):
    url = match.group(0).rstrip(".,;:")
    if url not in urls:
        urls.append(url)
if not urls:
    print("the report has no source URLs")
    sys.exit(3)
lines = [
    "# Research brief",
    "",
    f"- Query: {query}",
    f"- Tool: last30days {version} (pinned {commit})",
    f"- Captured: {datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}",
    "",
    "## Sources",
    "",
]
lines.extend(f"- {url}" for url in urls)
lines.extend(["", "## Findings", "", raw, ""])
Path(brief_path).write_text("\n".join(lines), encoding="utf-8")
PY
  then
    research_blocked "the tool output has no source URLs; a brief without sources is a guess"
  fi
  rm -rf "$work"
  record_field Research "research-brief.md"
  record_field ResearchStatus recorded
  record_field ResearchTool "last30days@$commit"
  record_field ResearchUnblock ""
  printf 'Research brief recorded: %s\n' "${brief#"$root"/}"
  printf 'Next: run Grill With Docs with this brief, then scripts/pilot.sh grill-done --text ...\n'
}

role_command() {
  local name="" reason=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --name) [ "$#" -ge 2 ] || fail "--name needs a value"; name=$2; shift 2 ;;
      --reason) [ "$#" -ge 2 ] || fail "--reason needs a value"; reason=$2; shift 2 ;;
      *) fail "unknown role option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  case "$name" in ''|*[!a-z-]*) fail "role needs --name with a lowercase role name" ;; esac
  [ -f "$root/.agents/roles/$name.md" ] || fail "unknown role: $name (see ./bin/tpl role list)"
  reason=$(printf '%s' "$reason" | tr '\n' ' ' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  [ -n "$reason" ] || fail "role needs --reason with why this role fits the work"
  record_field Role "$name"
  record_field "Role reason" "$reason"
  printf 'Role: %s\nRole reason: %s\n' "$name" "$reason"
}

unblock_command() {
  local text="" parent=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --text) [ "$#" -ge 2 ] || fail "--text needs a value"; text=$2; shift 2 ;;
      --parent) [ "$#" -ge 2 ] || fail "--parent needs a value"; parent=$2; shift 2 ;;
      *) fail "unknown unblock option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  text=$(printf '%s' "$text" | tr '\n' ' ' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  [ -n "$text" ] || fail "unblock needs --text with the one unknown fact"
  case "$parent" in ''|*[!0-9]*) fail "unblock needs --parent with the GitHub issue number that waits on this answer" ;; esac
  gh_ready || fail "unblock needs gh to create the linked ticket. Ask the user, finish gh auth, then retry."

  local body url number rc=0
  body=$(mktemp "${TMPDIR:-/tmp}/unblock.XXXXXX")
  {
    printf '## One unknown\n\n%s\n\n' "$text"
    printf 'Parent: #%s\n\n' "$parent"
    printf 'Do not guess the answer. Resolve this one unknown, record the evidence, then close this ticket. The parent becomes ready only when this ticket closes.\n'
  } >"$body"
  url=$(create_unblock_ticket "Unblock: $text" "$body" "$parent") || rc=$?
  rm -f "$body"
  [ -n "$url" ] || fail "The unblock ticket was not created. Ask the user, or fix gh and retry."
  number=${url##*/}
  record_field Unblock "#$number"
  record_field UnblockParent "#$parent"
  record_field UnblockUrl "$url"
  if [ "$rc" -eq 3 ]; then
    fail "Unblock ticket created at $url, but linking it to #$parent failed. Fix the link before work starts."
  fi
  printf 'Unblock ticket: %s\n' "$url"
  printf 'Parent #%s is blocked until #%s closes. Ralph drains the unblock ticket first.\n' "$parent" "$number"
}

grill_done() {
  local text="" source_arg="" limit=5 confirm=0 skip=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --text) [ $# -ge 2 ] || fail "--text needs a value"; text=$2; shift 2 ;;
      --source) [ $# -ge 2 ] || fail "--source needs a value"; source_arg=$2; shift 2 ;;
      --limit) [ $# -ge 2 ] || fail "--limit needs a value"; limit=$2; shift 2 ;;
      --yes) confirm=1; shift ;;
      --skip) skip=1; shift ;;
      *) fail "unknown grill-done option: $1" ;;
    esac
  done
  [ -n "$text" ] || fail "grill-done needs --text with the Grill summary"
  [ "$confirm" -eq 1 ] && [ "$skip" -eq 1 ] && fail "use --yes or --skip, not both"
  case "$limit" in ''|*[!0-9]*) fail "--limit needs a positive number" ;; esac
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = grill ] || fail "grill-done runs in phase grill; current phase: $(field Phase)"

  local research_status research_file
  research_status=$(field ResearchStatus)
  research_file="$(dirname "$state")/research-brief.md"
  if [ "$research_status" = blocked ]; then
    fail "Research is blocked. Fix tools/last30days, resolve $(field ResearchUnblock), or ask the user; then rerun scripts/pilot.sh research. Phase stays grill."
  fi
  if [ "$research_status" != recorded ] || [ ! -s "$research_file" ] ||
    ! grep -Eq 'https?://' "$research_file"; then
    fail "grill-done needs a recorded research brief. Run scripts/pilot.sh research --query '<the product question>' first. Phase stays grill."
  fi

  local grill_error
  if ! grill_error=$(python3 - "$text" <<'PY'
import re
import sys

text = sys.argv[1]
required = [
    "Problem", "Objectives", "Stories", "Requirements", "Constraints",
    "Acceptance criteria", "Exclusions", "Risks",
]
research = "Research brief"
blocks = {}
for match in re.finditer(r"(?m)^##[ \t]+(.+?)[ \t]*$", text):
    name = match.group(1).strip().lower()
    start = match.end()
    next_heading = re.search(r"(?m)^##[ \t]+", text[start:])
    body = text[start:start + next_heading.start()] if next_heading else text[start:]
    blocks[name] = body.strip()
missing = [name for name in required if not blocks.get(name.lower())]
if missing:
    print("missing section(s): " + ", ".join(missing))
    sys.exit(1)
brief = blocks.get(research.lower(), "")
if not brief:
    print("missing section(s): " + research)
    sys.exit(1)
if not re.search(r"https?://\S+", brief):
    print("Research brief needs at least one source URL")
    sys.exit(1)
PY
  ); then
    fail "grill-done refused: $grill_error. Phase stays grill."
  fi
  record_grill "$text"
  record_domain_docs "$(dirname "$state")/grill-summary.md"

  local prototype=""
  prototype=$(python3 - "$(dirname "$state")/grill-summary.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
match = re.search(r"(?ms)^##[ \t]+Prototype detour[ \t]*$\n(.*?)(?=^##[ \t]+|\Z)", text)
print(match.group(1).strip() if match else "")
PY
  )
  if [ -n "$prototype" ] && [ "$(field Prototype)" != answered ]; then
    record_field Prototype pending
    record_field Frontier prototype
  fi

  local -a find_args=(--text "$text" --limit "$limit")
  [ -n "$source_arg" ] && find_args+=(--source "$source_arg")
  local human json source slugs count fallback
  if ! human=$(./bin/tpl agency find "${find_args[@]}" 2>&1); then
    printf '%s\n' "$human" >&2
    if [ "$skip" -eq 1 ]; then
      record_agency "skipped:finder-unavailable"
      printf 'Finder unavailable; recorded an explicit skip.\n'
      if [ "$(field Prototype)" = pending ]; then
        printf 'Prototype detour required; phase stays grill.\n'
        return 0
      fi
      set_phase spec
      return 0
    fi
    fail "The agency finder did not run. Fix the source, then retry. Phase stays grill."
  fi
  printf '%s\n' "$human"
  if ! json=$(./bin/tpl agency find "${find_args[@]}" --json 2>&1); then
    printf '%s\n' "$json" >&2
    fail "The agency finder JSON did not run. Phase stays grill."
  fi
  source=$(printf '%s' "$json" | python3 -c 'import json,sys; print(json.load(sys.stdin)["source"])') ||
    fail "The agency finder returned no source. Phase stays grill."
  slugs=$(printf '%s' "$json" | python3 -c 'import json,sys; print(",".join(json.load(sys.stdin)["install"]))') ||
    fail "The agency finder returned no selection. Phase stays grill."
  count=$(printf '%s' "$json" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["install"]))') ||
    fail "The agency finder returned no count. Phase stays grill."
  fallback=$(printf '%s' "$json" | python3 -c 'import json,sys; print(str(json.load(sys.stdin).get("fallback", False)).lower())') || true

  if [ "$skip" -eq 1 ]; then
    record_agency "skipped"
    printf 'Agency finder recorded: skipped.\n'
    if [ "$(field Prototype)" = pending ]; then
      printf 'Prototype detour required; phase stays grill.\n'
      return 0
    fi
    record_field Frontier empty
    set_phase spec
    return 0
  fi
  if [ "$confirm" -ne 1 ]; then
    printf '\nNo agents copied. Rerun with --yes to install these matches, or --skip to record no agents.\n'
    return 0
  fi
  if [ "$count" -eq 0 ]; then
    record_agency "none"
    printf 'Agency finder recorded: no matches.\n'
  else
    [ "$fallback" = true ] && printf 'Installing the reviewed fallback starter roles.\n'
    ./bin/tpl agency --source "$source" --agent "$slugs" --yes ||
      fail "The agency install failed. Phase stays grill."
    record_agency "installed:$slugs"
    printf 'Agency finder recorded: installed %s.\n' "$slugs"
  fi
  if [ "$(field Prototype)" = pending ]; then
    printf 'Prototype detour required; phase stays grill.\n'
    return 0
  fi
  record_field Frontier empty
  set_phase spec
}

check_command() {
  python3 - "$root" "$phases" <<'PY'
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
expected = sys.argv[2].split()
pilot = root / "docs/agents/pilot.md"
agents = root / "AGENTS.md"
start_docs = [root / "README.md", root / "docs/getting-started.md", root / "docs/beginner-guide.md"]
text = pilot.read_text(encoding="utf-8")
match = re.search(r"(?m)^([a-z]+(?:\s*→\s*[a-z]+)+)$", text)
if not match:
    print("pilot.md has no phase line with arrows")
    sys.exit(1)
actual = [part.strip() for part in match.group(1).split("→")]
if actual != expected:
    print(f"phase drift: pilot.md={actual} command={expected}")
    sys.exit(1)
agents_text = agents.read_text(encoding="utf-8")
if "The Pilot owns the start" not in agents_text or "scripts/pilot.sh start" not in agents_text:
    print("AGENTS.md does not name the Pilot start entry point")
    sys.exit(1)
if not all(word in agents_text.lower() for word in ("hello", "start")):
    print("AGENTS.md is missing a start trigger")
    sys.exit(1)
for path in start_docs:
    if "pilot.md" not in path.read_text(encoding="utf-8"):
        print(f"{path.relative_to(root)} does not point to docs/agents/pilot.md")
        sys.exit(1)
guide = (root / "docs/getting-started.md").read_text(encoding="utf-8")
if "Manual equivalent" not in guide or "config/project.env.example" not in guide:
    print("docs/getting-started.md lost the manual setup path")
    sys.exit(1)
print("Pilot phase and start docs agree")
PY
}

review_command() {
  local text="" independent=0 approve=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --text) [ "$#" -ge 2 ] || fail "--text needs a value"; text=$2; shift 2 ;;
      --independent) independent=1; shift ;;
      --approve) approve=1; shift ;;
      *) fail "unknown review option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = review ] || fail "review runs in phase review; current phase: $(field Phase)"
  [ -n "$text" ] || fail "review needs --text with findings that name a file and severity"
  if ! python3 - "$text" <<'PY'
import re, sys
text = sys.argv[1]
lines = [line.strip() for line in text.splitlines() if line.strip()]
if not lines:
    print("review has no findings")
    sys.exit(1)
bad = [line for line in lines if not re.search(r"[A-Za-z0-9_./-]+:\d+\s+(critical|high|medium|low)\b", line, re.I)]
if bad:
    print("each finding needs path:line and a severity (critical, high, medium, low)")
    sys.exit(1)
PY
  then
    fail "review refused: name every finding as path:line severity: text."
  fi
  record_field ReviewFile "review.md"
  printf '%s\n' "$text" >"$(dirname "$state")/review.md"
  if [ "$independent" -eq 1 ]; then
    record_field Review independent
    printf 'Review recorded as independent.\n'
  else
    record_field Review self-review
    printf 'Review recorded as self-review.\n'
  fi
  if [ "$approve" -eq 1 ]; then
    set_phase retro
  else
    printf 'Review the findings, then run: ./scripts/pilot.sh review --text "$(cat %s/review.md)" --approve\n' "$(dirname "$state")"
  fi
}

retro_command() {
  local text="" done=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --text) [ "$#" -ge 2 ] || fail "--text needs a value"; text=$2; shift 2 ;;
      --done) done=1; shift ;;
      *) fail "unknown retro option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = retro ] || fail "retro runs in phase retro; current phase: $(field Phase)"
  [ -n "$text" ] || fail "retro needs --text with the causes and the conversion"
  if ! printf '%s' "$text" | grep -qiE 'check|doc|ticket'; then
    fail "retro must turn a cause into a check, doc or ticket"
  fi
  printf '%s\n' "$text" >"$(dirname "$state")/retro.md"
  record_field Retro retro.md
  printf 'Retro recorded: %s/retro.md\n' "$(dirname "$state")"
  if [ "$done" -eq 1 ]; then
    set_phase done
  else
    printf 'Finish with: ./scripts/pilot.sh retro --text "$(cat %s/retro.md)" --done\n' "$(dirname "$state")"
  fi
}

implement_command() {
  local done=0 agent=${RALPH_AGENT_CMD:-}
  while [ $# -gt 0 ]; do
    case "$1" in
      --done) done=1; shift ;;
      --agent) [ "$#" -ge 2 ] || fail "--agent needs a command"; agent=$2; shift 2 ;;
      *) fail "unknown implement option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = implement ] || fail "implement runs in phase implement; current phase: $(field Phase)"
  [ "$(field TicketsApproved)" = yes ] || fail "Approve the ticket plan before implement."
  local frontier
  frontier=$(field Frontier)
  [ -n "$frontier" ] && [ "$frontier" != empty ] || fail "The ticket plan has no frontier ticket."

  if [ "$done" -eq 1 ]; then
    [ -x scripts/ralph.sh ] || fail "scripts/ralph.sh is missing."
    [ -f "$(git rev-parse --git-dir)/ralph-inline/ticket" ] ||
      fail "No inline ticket is prepared; run scripts/pilot.sh implement first."
    scripts/ralph.sh --finish
    record_field Implement committed
    set_phase review
    return 0
  fi

  [ -z "$(git status --porcelain)" ] || fail "Commit or stash the current work before the first Ralph run."
  local ticket_file
  ticket_file=$(find "$(dirname "$state")/tickets" -maxdepth 1 -type f -name "$frontier-*.md" | sort | head -1)
  [ -n "$ticket_file" ] || fail "No ticket file for frontier $frontier."
  if [ -n "$agent" ]; then
    scripts/ralph.sh --all --agent "$agent" --iterations 1 --ticket "$frontier"
    record_field Implement committed
    set_phase review
    return 0
  fi
  scripts/ralph.sh --inline --ticket "$frontier"
  record_field Implement inline-prepared
  printf 'Implement the ticket now. When it passes, run: ./scripts/pilot.sh implement --done\n'
}

tickets_command() {
  local text="" file_arg="" publish=0 approve=0 tickets_dir
  while [ $# -gt 0 ]; do
    case "$1" in
      --text) [ "$#" -ge 2 ] || fail "--text needs a value"; text=$2; shift 2 ;;
      --file) [ "$#" -ge 2 ] || fail "--file needs a value"; file_arg=$2; shift 2 ;;
      --publish) publish=1; shift ;;
      --approve) approve=1; shift ;;
      *) fail "unknown tickets option: $1" ;;
    esac
  done
  [ -n "$text" ] && [ -n "$file_arg" ] && fail "use --text or --file, not both"
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  tickets_dir="$(dirname "$state")/tickets"

  if [ "$approve" -eq 1 ]; then
    [ "$(field Phase)" = tickets ] || fail "tickets --approve runs in phase tickets; current phase: $(field Phase)"
    [ -s "$tickets_dir/plan.json" ] || fail "No ticket plan found; run scripts/pilot.sh tickets --text '<the ticket plan>' first."
    local frontier
    frontier=$(python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); print(p["frontier"][0] if p["frontier"] else "")' "$tickets_dir/plan.json") || fail "Cannot read the ticket plan."
    [ -n "$frontier" ] || fail "The ticket plan has no unblocked frontier ticket."
    record_field Tickets "docs/automation/tickets"
    record_field TicketsApproved yes
    record_field Frontier "$frontier"
    set_phase implement
    return 0
  fi

  [ "$(field Phase)" = tickets ] || fail "tickets runs in phase tickets; current phase: $(field Phase)"
  [ -n "$text" ] || [ -n "$file_arg" ] || fail "tickets needs --text or --file with the ticket plan"
  local -a plan_args=(--out "$tickets_dir")
  if [ -n "$file_arg" ]; then plan_args+=(--file "$file_arg"); else plan_args+=(--text "$text"); fi
  if ! scripts/ticket-plan.py "${plan_args[@]}" >/tmp/pilot-tickets-plan.$$ 2>/tmp/pilot-tickets-error.$$; then
    local error
    error=$(cat /tmp/pilot-tickets-error.$$ 2>/dev/null || true)
    rm -f /tmp/pilot-tickets-plan.$$ /tmp/pilot-tickets-error.$$
    fail "ticket plan refused: ${error:-invalid plan}"
  fi
  rm -f /tmp/pilot-tickets-error.$$ /tmp/pilot-tickets-plan.$$
  local frontier count
  frontier=$(python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); print(p["frontier"][0] if p["frontier"] else "")' "$tickets_dir/plan.json") || fail "Cannot read the ticket plan."
  count=$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["tickets"]))' "$tickets_dir/plan.json") || fail "Cannot read the ticket plan."
  [ -n "$frontier" ] || fail "The ticket plan has no unblocked frontier ticket."
  record_field Tickets "docs/automation/tickets"
  record_field TicketsApproved no
  record_field Frontier "$frontier"
  printf 'Ticket plan: %s tickets; frontier: %s.\n' "$count" "$frontier"

  if [ "$publish" -eq 1 ] && gh_ready; then
    local id file title url number blocker child_issue blocker_issue
    while IFS=$'\t' read -r id file title; do
      [ -n "$id" ] || continue
      if ! url=$(gh issue create --title "$title" --body-file "$file" --label ready-for-agent 2>&1); then
        printf '%s\n' "$url" >&2
        fail "Ticket publication failed for $id. The local plan is kept."
      fi
      number=${url##*/}
      case "$number" in ''|*[!0-9]*) fail "gh returned no issue number for $id: $url" ;; esac
      python3 - "$tickets_dir/plan.json" "$id" "$number" <<'PY'
import json, sys
path, ticket_id, number = sys.argv[1], sys.argv[2], int(sys.argv[3])
plan = json.load(open(path, encoding="utf-8"))
for ticket in plan["tickets"]:
    if ticket["id"] == ticket_id:
        ticket["issue"] = str(number)
json.dump(plan, open(path, "w", encoding="utf-8"), indent=2)
open(path, "a", encoding="utf-8").write("\n")
PY
      printf 'Published %s: #%s\n' "$id" "$number"
    done < <(python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); [print(t["id"], t["file"], t["title"], sep="\t") for t in p["tickets"]]' "$tickets_dir/plan.json")
    while IFS=$'\t' read -r id child_issue blockers; do
      [ -n "$child_issue" ] || continue
      for blocker in ${blockers//,/ }; do
        blocker_issue=$(python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); print(next((t["issue"] for t in p["tickets"] if t["id"]==sys.argv[2]), ""))' "$tickets_dir/plan.json" "$blocker")
        [ -n "$blocker_issue" ] || continue
        if ! gh issue edit "$child_issue" --add-blocked-by "$blocker_issue" >/dev/null 2>&1; then
          printf 'warning: native blocker #%s -> #%s not set; the ticket text is the fallback.\n' "$blocker_issue" "$child_issue" >&2
        fi
      done
    done < <(python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); [print(t["id"], t["issue"], ",".join(t["blocked_by"]), sep="\t") for t in p["tickets"] if t["issue"]]' "$tickets_dir/plan.json")
  elif [ "$publish" -eq 1 ]; then
    printf 'Ticket plan written locally; publish when gh is ready:\n'
    while IFS=$'\t' read -r id file title; do
      printf '  gh issue create --title "%s" --body-file %s --label ready-for-agent\n' "$title" "$file"
    done < <(python3 -c 'import json,sys; p=json.load(open(sys.argv[1])); [print(t["id"], t["file"], t["title"], sep="\t") for t in p["tickets"]]' "$tickets_dir/plan.json")
  else
    printf 'Publish with --publish when gh is ready.\n'
  fi
  printf 'Review the plan, then run: ./scripts/pilot.sh tickets --approve\n'
}

prototype_command() {
  local begin=0 answer="" return_branch branch
  while [ $# -gt 0 ]; do
    case "$1" in
      --begin) begin=1; shift ;;
      --answer) [ "$#" -ge 2 ] || fail "--answer needs a value"; answer=$2; shift 2 ;;
      *) fail "unknown prototype option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  [ "$(field Phase)" = grill ] || fail "prototype runs in phase grill; current phase: $(field Phase)"

  if [ "$begin" -eq 1 ]; then
    [ "$(field Prototype)" = pending ] || fail "No pending prototype question in the Grill."
    [ -z "$(git status --porcelain)" ] || fail "Commit or stash the current work before the prototype branch."
    return_branch=$(git branch --show-current)
    [ -n "$return_branch" ] || fail "The prototype needs a named branch to return to."
    branch="prototype/$(date +%Y%m%d-%H%M%S)-$$"
    git switch -c "$branch" >/dev/null
    record_field Prototype active
    record_field PrototypeBranch "$branch"
    record_field PrototypeReturn "$return_branch"
    printf '%s\n' "# Prototype question" >"$(dirname "$state")/prototype-brief.md"
    printf 'Prototype branch: %s\nAsk the runnable question, then run: ./scripts/pilot.sh prototype --answer "<answer>"\n' "$branch"
    return 0
  fi

  [ -n "$answer" ] || fail "prototype needs --begin or --answer TEXT"
  [ "$(field Prototype)" = active ] || fail "No active prototype; run prototype --begin first."
  return_branch=$(field PrototypeReturn)
  branch=$(field PrototypeBranch)
  [ -n "$return_branch" ] && [ -n "$branch" ] || fail "The prototype branch record is incomplete."
  [ "$(git branch --show-current)" = "$branch" ] || fail "Switch back to the prototype branch $branch first."
  printf '%s\n' "$answer" >"$(dirname "$state")/prototype-answer.md"
  git add -A
  git commit -q -m "prototype: record the answer"
  printf '%s\n' "$answer" >"$(dirname "$state")/prototype-answer.md"
  git switch "$return_branch" >/dev/null
  printf '%s\n' "$answer" >"$(dirname "$state")/prototype-answer.md"
  record_field Prototype answered
  record_field PrototypeAnswer prototype-answer.md
  record_field Frontier ""
  printf 'Prototype answer recorded on %s; branch %s stays unmerged.\n' "$return_branch" "$branch"
  printf 'Rerun grill-done to advance to spec with the answer.\n'
}

spec_command() {
  local text="" title="" publish=0 approve=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --text) [ "$#" -ge 2 ] || fail "--text needs a value"; text=$2; shift 2 ;;
      --title) [ "$#" -ge 2 ] || fail "--title needs a value"; title=$2; shift 2 ;;
      --publish) publish=1; shift ;;
      --approve) approve=1; shift ;;
      *) fail "unknown spec option: $1" ;;
    esac
  done
  is_pilot || fail "no active Pilot record; run scripts/pilot.sh start first"
  local spec_file spec_rel="docs/automation/spec.md"
  spec_file="$(dirname "$state")/spec.md"

  if [ "$approve" -eq 1 ]; then
    [ "$(field Phase)" = spec ] || fail "spec --approve runs in phase spec; current phase: $(field Phase)"
    [ -n "$(field Spec)" ] && [ -s "$spec_file" ] ||
      fail "No recorded spec; run scripts/pilot.sh spec --text '<the eight-section spec>' first."
    record_field SpecApproved yes
    set_phase tickets
    return 0
  fi

  [ "$(field Phase)" = spec ] || fail "spec runs in phase spec; current phase: $(field Phase)"
  [ -n "$text" ] || fail "spec needs --text with the eight-section spec"
  if ! python3 - "$text" "$root/GLOSSARY.md" <<'PY'
import re
import sys
from pathlib import Path

text = sys.argv[1]
required = [
    "Problem", "Objectives", "Stories", "Requirements", "Constraints",
    "Acceptance criteria", "Exclusions", "Risks",
]
blocks = {}
for match in re.finditer(r"(?m)^##[ \t]+(.+?)[ \t]*$", text):
    name = match.group(1).strip().lower()
    start = match.end()
    next_heading = re.search(r"(?m)^##[ \t]+", text[start:])
    body = text[start:start + next_heading.start()] if next_heading else text[start:]
    blocks[name] = body.strip()
missing = [name for name in required if not blocks.get(name.lower())]
if missing:
    print("missing section(s): " + ", ".join(missing))
    sys.exit(1)
glossary = Path(sys.argv[2])
if glossary.exists():
    rows = re.findall(r"(?m)^\|[ \t]*([^|]+?)[ \t]*\|", glossary.read_text(encoding="utf-8"))
    terms = [row for row in rows if row.lower() not in {"term", "---"}]
    if terms and not any(term in text for term in terms):
        print("spec uses none of the glossary terms")
        sys.exit(1)
PY
  then
    fail "spec refused: add every required section and use the glossary vocabulary."
  fi

  mkdir -p "$(dirname "$spec_file")"
  printf '%s\n' "$text" > "$spec_file"
  python3 - "$spec_file" "$root/GLOSSARY.md" "$root/docs/adr" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
glossary = Path(sys.argv[2])
adr_dir = Path(sys.argv[3])
text = path.read_text(encoding="utf-8").rstrip()
if not re.search(r"(?m)^##[ \t]+Domain references[ \t]*$", text):
    refs = ["", "## Domain references", ""]
    if glossary.exists():
        refs.append("- [Glossary](../../GLOSSARY.md)")
    for adr in sorted(adr_dir.glob("*.md")) if adr_dir.exists() else []:
        refs.append(f"- [ADR {adr.stem.split('-', 1)[0]}: {adr.stem.split('-', 1)[1].replace('-', ' ')}](../adr/{adr.name})")
    path.write_text(text + "\n" + "\n".join(refs) + "\n", encoding="utf-8")
PY

  title=${title:-$(field Task)}
  [ -n "$title" ] || title="Project spec"
  record_field Spec local
  record_field SpecTitle "$title"
  record_field SpecFile "$spec_rel"
  if [ "$publish" -eq 1 ]; then
    if gh_ready; then
      if url=$(gh issue create --title "Spec: $title" --body-file "$spec_file" --label ready-for-agent 2>&1); then
        record_field Spec "$url"
        printf 'Spec published: %s\n' "$url"
      else
        printf '%s\n' "$url" >&2
        fail "The spec was written locally but publication failed. Fix gh, then retry."
      fi
    else
      printf 'Spec written locally: %s\n' "$spec_rel"
      printf 'Publish when gh is ready:\n  gh issue create --title "Spec: %s" --body-file %s --label ready-for-agent\n' "$title" "$spec_rel"
    fi
  else
    printf 'Spec written locally: %s\n' "$spec_rel"
    printf 'Publish with:\n  gh issue create --title "Spec: %s" --body-file %s --label ready-for-agent\n' "$title" "$spec_rel"
  fi
  printf 'Review the spec, then run: ./scripts/pilot.sh spec --approve\n'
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
    --requirements "Concern: $text. One flow: Grill With Docs (end with grill-done), To Spec, To Tickets, Implement, Retro." \
    --files "$files" \
    --next "$next_action" \
    --validation "pilot concern" \
    --notes "One concern flow; the agent runs the skills" >/dev/null

  local steps=(
    "Grill With Docs|grill and domain-model; finish with grill-done; write the glossary and ADRs.|spec"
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
  adopt) shift; adopt "$@" ;;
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
  grill) shift; grill "$@" ;;
  research) shift; research_command "$@" ;;
  role) shift; role_command "$@" ;;
  unblock) shift; unblock_command "$@" ;;
  grill-done) shift; grill_done "$@" ;;
  prototype) shift; prototype_command "$@" ;;
  spec) shift; spec_command "$@" ;;
  tickets) shift; tickets_command "$@" ;;
  implement) shift; implement_command "$@" ;;
  review) shift; review_command "$@" ;;
  retro) shift; retro_command "$@" ;;
  check) shift; check_command "$@" ;;
  concern) shift; concern "$@" ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
