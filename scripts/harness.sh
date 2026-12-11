#!/usr/bin/env bash
# Detect the harness and propose its hooks. Install only with --yes. Never restart.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1

usage() {
  cat <<'TXT'
usage: harness.sh detect [--harness freebuff|claude|codex|openinterpreter]
       harness.sh setup [--harness NAME] [--yes]

  detect  print the harness and how it was found
  setup   propose the matching hooks; install only with --yes

Precedence: --harness, then AGENT_HARNESS, then the documented environment
markers. A directory alone never selects a harness. If no marker exists, the
command asks and exits 3.
TXT
}

fail() { printf 'harness: %s\n' "$*" >&2; exit 2; }

valid() {
  case "$1" in
    freebuff|claude|codex|openinterpreter) return 0 ;;
  esac
  return 1
}

marker_for() {
  case "$1" in
    freebuff)
      if [ -n "${FREEBUFF_SESSION:-}" ]; then printf 'FREEBUFF_SESSION'; return 0; fi
      if [ -n "${FREEBUFF_BUN:-}" ]; then printf 'FREEBUFF_BUN'; return 0; fi
      ;;
    claude)
      if [ -n "${CLAUDECODE:-}" ]; then printf 'CLAUDECODE'; return 0; fi
      if [ -n "${CLAUDE_CODE:-}" ]; then printf 'CLAUDE_CODE'; return 0; fi
      ;;
    codex)
      if [ -n "${CODEX_THREAD_ID:-}" ]; then printf 'CODEX_THREAD_ID'; return 0; fi
      if [ -n "${CODEX_SANDBOX:-}" ]; then printf 'CODEX_SANDBOX'; return 0; fi
      ;;
    openinterpreter)
      if [ -n "${OPENINTERPRETER:-}" ]; then printf 'OPENINTERPRETER'; return 0; fi
      ;;
  esac
  return 1
}

detect() {
  local explicit=$1
  if [ -n "$explicit" ]; then
    valid "$explicit" || fail "unknown harness: $explicit (freebuff, claude, codex, openinterpreter)"
    printf '%s\texplicit flag\n' "$explicit"
    return 0
  fi
  if [ -n "${AGENT_HARNESS:-}" ]; then
    valid "$AGENT_HARNESS" || fail "unknown AGENT_HARNESS: $AGENT_HARNESS"
    printf '%s\tAGENT_HARNESS\n' "$AGENT_HARNESS"
    return 0
  fi
  local name marker
  for name in freebuff claude codex openinterpreter; do
    if marker=$(marker_for "$name"); then
      printf '%s\t%s\n' "$name" "$marker"
      return 0
    fi
  done
  return 3
}

command=${1:-detect}
[ $# -gt 0 ] && shift || true
harness=""
apply=0
while [ $# -gt 0 ]; do
  case "$1" in
    --harness)
      [ $# -ge 2 ] || fail "--harness needs a value"
      harness=$2
      shift 2
      ;;
    --yes) apply=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown option: $1" ;;
  esac
done

case "$command" in
  detect|setup) ;;
  help|-h|--help) usage; exit 0 ;;
  *) fail "unknown command: $command" ;;
esac

if ! found=$(detect "$harness"); then
  printf 'harness: ambiguous. No documented environment marker is set, and a directory alone does not select a harness.\n' >&2
  printf 'Ask the user: Freebuff, Claude Code, Codex, or OpenInterpreter?\n' >&2
  printf 'Then rerun with: harness.sh %s --harness <name>\n' "$command" >&2
  exit 3
fi
name=${found%%$'\t'*}
source=${found#*$'\t'}

if [ "$command" = detect ]; then
  printf 'harness: %s (%s)\n' "$name" "$source"
  exit 0
fi

case "$name" in
  freebuff)
    config="${HOME:?HOME is required for Freebuff}/.agents/hooks.json"
    adapter="freebuff ($config; Claude-compatible JSON hook entry)"
    ;;
  claude)
    config="${SESSION_HOOK_CONFIG:-$root/.claude/settings.json}"
    adapter="claude ($config; Claude hook format)"
    ;;
  codex)
    config="${SESSION_HOOK_CONFIG:-$root/.codex/hooks.json}"
    adapter="codex ($config; Codex adapter)"
    ;;
  openinterpreter)
    config=""
    adapter="openinterpreter (no hook installer; run scripts/session-start.sh)"
    ;;
esac

printf 'harness: %s (%s)\n' "$name" "$source"
printf 'adapter: %s\n' "$adapter"
if [ "$name" = openinterpreter ]; then
  printf 'OpenInterpreter is the optional fourth harness. It does not use the hook installer.\n'
  printf 'Manual step: run scripts/session-start.sh at the start of a session.\n'
  printf 'Restart step: restart OpenInterpreter.\n'
  exit 0
fi
if [ "$apply" -ne 1 ]; then
  printf 'proposed hook: session-start reminder in %s\n' "$config"
  printf 'proposed project setup: ./bin/tpl skill-hooks setup --harness %s --apply\n' "$name"
  printf 'No change written. Rerun with --yes to install the session-start hook.\n'
  exit 0
fi
scripts/session-hook.sh install --harness "$name" --apply >/dev/null
printf 'installed: session-start hook in %s\n' "$config"
printf 'next setup step: ./bin/tpl skill-hooks setup --harness %s --apply\n' "$name"
case "$name" in
  freebuff) printf 'Restart step: close and reopen Freebuff, then start a new chat.\n' ;;
  claude) printf 'Restart step: restart Claude Code, then start a new session.\n' ;;
  codex) printf 'Restart step: restart Codex and run /hooks to trust the project hooks.\n' ;;
esac
