#!/bin/bash
# Shared preamble for the Node-based hooks.
# Usage: _run-node-hook.sh <script.ts>  (hook JSON arrives on stdin)
set -e

SCRIPT_NAME="$1"

# Read stdin first (before any sourcing that might consume it)
INPUT=$(cat)

# Skip silently if not running under Claude Code
if [ -z "$CLAUDE_PROJECT_DIR" ]; then
    exit 0
fi

HOOKS_DIR="$CLAUDE_PROJECT_DIR/.claude/hooks"

# Source .env for optional AI provider keys. Do not source ~/.bashrc here:
# these hooks run on every prompt and must not pick up unrelated shell output.
if [ -f "$HOOKS_DIR/.env" ]; then
    set -a
    source "$HOOKS_DIR/.env" >/dev/null 2>&1 || true
    set +a
fi

# Fail safe if dependencies are missing. Check Node itself first: a tsx shim
# without a node binary would otherwise exit 127 and block the prompt.
if ! command -v node >/dev/null 2>&1; then
    echo "skill hooks: node is not installed - install Node.js 18 or later" >&2
    exit 0
fi

# tsx is invoked directly rather than through npx, which adds package-resolution
# latency on every hook call.
TSX_BIN="$HOOKS_DIR/node_modules/.bin/tsx"
if [ ! -x "$TSX_BIN" ]; then
    echo "skill hooks: dependencies not installed - run: npm install --prefix .claude/hooks" >&2
    exit 0
fi

cd "$HOOKS_DIR"
echo "$INPUT" | "$TSX_BIN" "$SCRIPT_NAME"
