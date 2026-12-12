#!/usr/bin/env bash
# Opt-in session-start hook. Merge, never replace, existing hooks.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1

usage() {
  cat <<'TXT'
usage: session-hook.sh [status|install|remove] [--harness claude|codex|freebuff] [--apply]

  status   show the target config and the current hook count
  install  add the bounded session-start hook; dry run unless --apply
  remove   remove only that hook; dry run unless --apply

The command is idempotent and preserves every foreign hook.
TXT
}

command=${1:-status}
[ $# -gt 0 ] && shift || true
harness=${AGENT_HARNESS:-}
apply=0
while [ $# -gt 0 ]; do
  case "$1" in
    --harness)
      [ $# -ge 2 ] || { printf 'session-hook: --harness needs a value\n' >&2; exit 2; }
      harness=$2
      shift 2
      ;;
    --apply) apply=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'session-hook: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done

case "$command" in
  status|install|remove) ;;
  help|-h|--help) usage; exit 0 ;;
  *) printf 'session-hook: unknown command: %s\n' "$command" >&2; usage >&2; exit 2 ;;
esac

if [ -z "$harness" ]; then
  case "${FREEBUFF_SESSION:-}${FREEBUFF_BUN:-}${CONTEXT_MODE_HARNESS:-}" in
    *freebuff*) harness=freebuff ;;
    *codex*) harness=codex ;;
    *claude*) harness=claude ;;
    *) harness=claude ;;
  esac
fi

case "$harness" in
  claude) config=${SESSION_HOOK_CONFIG:-"$root/.claude/settings.json"} ;;
  codex) config=${SESSION_HOOK_CONFIG:-"$root/.codex/hooks.json"} ;;
  freebuff) config=${SESSION_HOOK_CONFIG:-"${HOME:?HOME is required for Freebuff}/.agents/hooks.json"} ;;
  *) printf 'session-hook: unknown harness: %s\n' "$harness" >&2; exit 2 ;;
esac

python3 - "$command" "$harness" "$root" "$config" "$apply" <<'PY'
import json
import os
import sys
import tempfile

command, harness, root, config, apply_arg = sys.argv[1:6]
apply = apply_arg == "1"
marker = "session-hook-run.sh"


def fail(message):
    print(f"session-hook: {message}", file=sys.stderr)
    raise SystemExit(1)


def read_config():
    if not os.path.exists(config):
        return {}, False
    try:
        with open(config, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, json.JSONDecodeError) as error:
        fail(f"cannot read {config}: {error}")
    if not isinstance(data, dict):
        fail(f"{config} is not a JSON object")
    return data, True


def write_config(data):
    directory = os.path.dirname(config) or "."
    os.makedirs(directory, exist_ok=True)
    rendered = json.dumps(data, indent=2) + "\n"
    if os.path.exists(config):
        with open(config, encoding="utf-8") as handle:
            if handle.read() == rendered:
                print(f"unchanged: {config}")
                return
    fd, temporary = tempfile.mkstemp(dir=directory, prefix=".session-hook.")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(rendered)
        os.replace(temporary, config)
    except Exception:
        try:
            os.unlink(temporary)
        except OSError:
            pass
        raise


def is_ours(item):
    if not isinstance(item, dict):
        return False
    hook = item.get("command")
    return isinstance(hook, str) and marker in hook


def strip(groups):
    kept = []
    for group in groups:
        if not isinstance(group, dict) or not isinstance(group.get("hooks"), list):
            kept.append(group)
            continue
        hooks = [hook for hook in group["hooks"] if not is_ours(hook)]
        if hooks:
            copy = dict(group)
            copy["hooks"] = hooks
            kept.append(copy)
    return kept


def counts(data):
    hooks = data.get("hooks")
    if not isinstance(hooks, dict):
        return 0, 0
    groups = hooks.get("SessionStart", [])
    if not isinstance(groups, list):
        return 0, 0
    ours = other = 0
    for group in groups:
        if not isinstance(group, dict) or not isinstance(group.get("hooks"), list):
            continue
        for hook in group["hooks"]:
            if is_ours(hook):
                ours += 1
            else:
                other += 1
    return ours, other


data, exists = read_config()
hooks = data.get("hooks")
if hooks is None:
    hooks = {}
    data["hooks"] = hooks
if not isinstance(hooks, dict):
    fail(f"{config} has a non-object hooks value")

ours, other = counts(data)
if command == "status":
    print(f"harness: {harness}")
    print(f"config: {config}")
    print(f"config exists: {'yes' if exists else 'no'}")
    print(f"session hooks: {ours}")
    print(f"other hooks: {other}")
    raise SystemExit(0)

current = hooks.get("SessionStart", [])
if not isinstance(current, list):
    fail(f"{config} has a non-array SessionStart value")

if command == "remove":
    if not exists:
        print(f"nothing to remove: {config} does not exist")
        raise SystemExit(0)
    kept = strip(current)
    hooks["SessionStart"] = kept
    if not kept:
        del hooks["SessionStart"]
    ours, other = counts(data)
    print(f"remove plan: session hooks={ours}, other hooks={other}")
    if not apply:
        print("dry run: run again with --apply to write")
        raise SystemExit(0)
    write_config(data)
    print(f"removed: {config}")
    raise SystemExit(0)

command_text = "sh {} {} # pilot-session-start".format(
    os.path.join(root, "scripts", "session-hook-run.sh"), root
)
new_group = {
    "hooks": [
        {"type": "command", "command": command_text, "timeout": 5}
    ]
}
hooks["SessionStart"] = strip(current) + [new_group]
ours, other = counts(data)
print(f"install plan: session hooks={ours}, other hooks={other}")
print(f"command: {command_text}")
if not apply:
    print("dry run: run again with --apply to write")
    raise SystemExit(0)
write_config(data)
print(f"configured: {config}")
PY
