#!/usr/bin/env bash
# Install the four essential skill-activation hooks. Merge, never replace,
# the harness's existing hooks (including Context Mode).
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1

usage() {
  cat <<'TXT'
usage: skill-hooks.sh [status|setup|remove] [--harness claude|codex|freebuff] [--apply]

  status   show the target config and the current hook count
  setup    add the four essential hooks; dry run unless --apply
  remove   remove only these hooks; dry run unless --apply

The merge keeps every unrelated hook, including Context Mode. Claude uses
.claude/settings.json, Codex uses .codex/hooks.json, and Freebuff uses
$HOME/.agents/hooks.json.
TXT
}

command=${1:-status}
[ $# -gt 0 ] && shift || true
harness=${AGENT_HARNESS:-}
apply=0
while [ $# -gt 0 ]; do
  case "$1" in
    --harness)
      [ $# -ge 2 ] || { printf 'skill-hooks: --harness needs a value\n' >&2; exit 2; }
      harness=$2
      shift 2
      ;;
    --apply) apply=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'skill-hooks: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done

case "$command" in
  status|setup|remove) ;;
  help|-h|--help) usage; exit 0 ;;
  *) printf 'skill-hooks: unknown command: %s\n' "$command" >&2; usage >&2; exit 2 ;;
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
  claude) config="$root/.claude/settings.json" ;;
  codex) config="$root/.codex/hooks.json" ;;
  freebuff) config="${HOME:?HOME is required for Freebuff}/.agents/hooks.json" ;;
  *) printf 'skill-hooks: unknown harness: %s\n' "$harness" >&2; exit 2 ;;
esac

for file in \
  .claude/hooks/skill-activation-prompt.sh \
  .claude/hooks/skill-verification-guard.sh \
  .claude/hooks/post-tool-use-tracker.sh \
  .claude/hooks/skill-activation-tracker.sh; do
  [ -f "$root/$file" ] || { printf 'skill-hooks: missing %s\n' "$file" >&2; exit 1; }
done

python3 - "$command" "$harness" "$root" "$config" "$apply" <<'PY'
import json
import os
import shlex
import shutil
import sys
import time

command, harness, root, config, apply_arg = sys.argv[1:6]
apply = apply_arg == "1"
markers = (
    "skill-activation-prompt.sh",
    "skill-verification-guard.sh",
    "post-tool-use-tracker.sh",
    "skill-activation-tracker.sh",
)

def fail(message):
    print(f"skill-hooks: {message}", file=sys.stderr)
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
        backup_dir = os.path.join(root, ".claude", "hooks", "state", "backups")
        os.makedirs(backup_dir, exist_ok=True)
        stamp = time.strftime("%Y%m%d-%H%M%S")
        backup = os.path.join(backup_dir, f"{os.path.basename(config)}.bak.{stamp}-{os.getpid()}")
        shutil.copy2(config, backup)
        print(f"backup: {backup}")
    temporary = f"{config}.tmp-{os.getpid()}"
    with open(temporary, "w", encoding="utf-8") as handle:
        handle.write(rendered)
    os.replace(temporary, config)

def command_for(name):
    if harness == "claude":
        return f"$CLAUDE_PROJECT_DIR/.claude/hooks/{name}"
    if harness == "codex":
        return f".codex/hooks/_codex-adapter.sh {name}"
    return "env CLAUDE_PROJECT_DIR={} {}".format(
        shlex.quote(root), shlex.quote(os.path.join(root, ".claude/hooks", name))
    )

def group(name, timeout, matcher=None):
    item = {
        "hooks": [
            {"type": "command", "command": command_for(name), "timeout": timeout}
        ]
    }
    if matcher:
        item["matcher"] = matcher
    return item

def is_ours(item):
    if not isinstance(item, dict):
        return False
    command = item.get("command")
    return isinstance(command, str) and any(marker in command for marker in markers)

def strip(groups):
    kept_groups = []
    for item in groups:
        if not isinstance(item, dict) or not isinstance(item.get("hooks"), list):
            kept_groups.append(item)
            continue
        kept_hooks = [hook for hook in item["hooks"] if not is_ours(hook)]
        if kept_hooks:
            copy = dict(item)
            copy["hooks"] = kept_hooks
            kept_groups.append(copy)
    return kept_groups

def counts(data):
    hooks = data.get("hooks", {})
    if not isinstance(hooks, dict):
        return 0, 0
    ours = other = 0
    for groups in hooks.values():
        if not isinstance(groups, list):
            continue
        for item in groups:
            if not isinstance(item, dict):
                continue
            item_hooks = item.get("hooks")
            if not isinstance(item_hooks, list):
                continue
            for hook in item_hooks:
                if is_ours(hook):
                    ours += 1
                else:
                    other += 1
    return ours, other

def canonical():
    edit_matcher = "Edit|MultiEdit|Write|apply_patch" if harness == "codex" else "Edit|MultiEdit|Write"
    return {
        "UserPromptSubmit": [group("skill-activation-prompt.sh", 15)],
        "PreToolUse": [group("skill-verification-guard.sh", 15, edit_matcher)],
        "PostToolUse": [
            group("post-tool-use-tracker.sh", 10, edit_matcher),
            group("skill-activation-tracker.sh", 10, "Skill"),
        ],
    }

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
    print(f"skill hooks: {ours}")
    print(f"other hooks: {other}")
    node = shutil.which("node")
    print(f"node: {'ready' if node else 'missing (install Node.js 18 or later)'}")
    tsx = os.path.join(root, ".claude", "hooks", "node_modules", ".bin", "tsx")
    print(f"runtime: {'ready' if os.access(tsx, os.X_OK) else 'missing (run npm install --prefix .claude/hooks)'}")
    raise SystemExit(0)

if command == "remove":
    if not exists:
        print(f"nothing to remove: {config} does not exist")
        raise SystemExit(0)
    for event in list(hooks):
        if isinstance(hooks[event], list):
            hooks[event] = strip(hooks[event])
            if not hooks[event]:
                del hooks[event]
    ours, other = counts(data)
    print(f"remove plan: skill hooks={ours}, other hooks={other}")
    if not apply:
        print("dry run: run again with --apply to write")
        raise SystemExit(0)
    write_config(data)
    print(f"removed: {config}")
    raise SystemExit(0)

for event, groups in canonical().items():
    current = hooks.get(event, [])
    if not isinstance(current, list):
        fail(f"{config} has a non-array {event} value")
    hooks[event] = strip(current) + groups

ours, other = counts(data)
print(f"setup plan: skill hooks={ours}, other hooks={other}")
if not apply:
    print("dry run: run again with --apply to write")
    raise SystemExit(0)
write_config(data)
print(f"configured: {config}")
PY
