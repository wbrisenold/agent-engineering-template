#!/usr/bin/env bash
# RTK: check, install or ensure the official rtk-ai/rtk binary.
# The official installer verifies SHA-256 and archive paths before it runs.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
action=${1:-ensure}
install_dir=${RTK_INSTALL_DIR:-$HOME/.local/bin}
installer_url=${RTK_INSTALLER_URL:-https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh}

usable() {
  command -v rtk >/dev/null 2>&1 && rtk gain >/dev/null 2>&1
}

check() {
  if usable; then
    printf 'rtk usable: %s\n' "$(rtk --version 2>/dev/null | head -1)"
    return 0
  fi
  if command -v rtk >/dev/null 2>&1; then
    printf 'refusing: rtk on PATH is not rtk-ai/rtk (rtk gain failed); not replacing it\n' >&2
    return 3
  fi
  printf 'rtk not installed\n'
  return 2
}

install() {
  mkdir -p "$install_dir"
  if [ -n "${RTK_INSTALLER_URL:-}" ] || { ! command -v brew >/dev/null 2>&1 && ! command -v winget >/dev/null 2>&1; }; then
    command -v curl >/dev/null 2>&1 || { printf 'need curl to install rtk\n' >&2; return 1; }
    if [ -n "${RTK_VERSION:-}" ]; then
      curl -fsSL "$installer_url" | RTK_INSTALL_DIR="$install_dir" RTK_VERSION="$RTK_VERSION" sh
    else
      curl -fsSL "$installer_url" | RTK_INSTALL_DIR="$install_dir" sh
    fi
  elif command -v brew >/dev/null 2>&1; then
    brew install rtk
  else
    winget install --id rtk-ai.rtk -e --accept-source-agreements --accept-package-agreements
  fi
  PATH="$install_dir:$PATH"
  export PATH
  usable
}

case "$action" in
  check) check ;;
  install)
    check >/dev/null 2>&1 && { printf 'rtk already usable\n'; exit 0; }
    install
    check
    ;;
  ensure)
    status=0
    check || status=$?
    [ "$status" -eq 0 ] && exit 0
    [ "$status" -eq 3 ] && exit 1
    printf 'installing rtk into %s\n' "$install_dir"
    if install; then
      check
    else
      printf 'rtk install failed; run verification commands raw and say so once\n' >&2
      exit 1
    fi
    ;;
  *)
    printf 'usage: scripts/rtk.sh [check|install|ensure]\n' >&2
    exit 2
    ;;
esac
