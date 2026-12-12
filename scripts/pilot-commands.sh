#!/usr/bin/env bash
# Pilot commands that are not phase steps: research, role and unblock.
# Sourced by scripts/pilot.sh after the shared state helpers.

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
      printf '   `gh issue create --title "Research unblock: %s" --body-file %s --label ready-for-agent`\n\n' "$query" "${unblock#"$root"/}"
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
