#!/usr/bin/env bash
# Build, launch, test and clean a tiny real program in a throwaway copy.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
if ! command -v cc >/dev/null 2>&1; then
  printf 'skip: no C compiler on this machine\n'
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -C "$root" --exclude=.git -cf - . | tar -C "$tmp" -xf -
cd "$tmp" || exit 1
git init -q

cat > hello.c <<'C'
#include <stdio.h>
int main(void) { puts("smoke ok"); return 0; }
C
cat > config/project.env <<'ENV'
BOOTSTRAP_CMD="true"
BUILD_CMD="mkdir -p build && cc -O2 -o build/hello hello.c"
BUILD_CLEAN_CMD="rm -rf build && mkdir -p build && cc -O2 -o build/hello hello.c"
BUILD_RELEASE_CMD="mkdir -p build && cc -O3 -s -o build/hello hello.c"
RUN_CMD="./build/hello"
TEST_CMD="./build/hello | grep -q 'smoke ok'"
LINT_CMD="cc -Wall -Wextra -Werror -fsyntax-only hello.c"
TYPECHECK_CMD=""
ENV

./bin/tpl build >/dev/null
out=$(./bin/tpl open)
case "$out" in
  *"Ran to completion (exit 0)"*|*Started:*) ;;
  *) printf 'open did not succeed:\n%s\n' "$out"; exit 1 ;;
esac
./bin/tpl test >/dev/null
./bin/tpl clean >/dev/null
[ ! -e build ] || { printf 'clean left build/ behind\n'; exit 1; }
./bin/tpl build-release >/dev/null
[ -x build/hello ] || { printf 'release build missing\n'; exit 1; }
printf 'smoke ok: build, open, test, clean, release\n'
