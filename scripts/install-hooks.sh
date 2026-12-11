#!/usr/bin/env bash
# Install the repository's local hooks. No network, no global config.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
git rev-parse --git-dir >/dev/null 2>&1 || {
  printf 'not a git repository: %s\n' "$root" >&2
  exit 1
}
[ -x .githooks/pre-push ] || {
  printf 'missing or not executable: .githooks/pre-push\n' >&2
  exit 1
}
current=$(git config --get core.hooksPath || true)
if [ -n "$current" ] && [ "$current" != ".githooks" ] && [ "${1:-}" != "--force" ]; then
  printf 'refusing: core.hooksPath is already %s\n' "$current" >&2
  printf 'merge your hooks first, or run with --force to replace the path.\n' >&2
  exit 1
fi
git config core.hooksPath .githooks
printf 'hooks installed: core.hooksPath=.githooks\n'
printf 'pushes now need TPL_ALLOW_PUSH=1 after review.\n'
