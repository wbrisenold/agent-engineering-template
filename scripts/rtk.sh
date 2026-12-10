#!/usr/bin/env bash
# RTK: check whether rtk-ai/rtk is usable, or install it when missing.
# The official installer verifies the SHA-256 checksum and archive paths.
set -euo pipefail
action=${1:-ensure}
install_dir=${RTK_INSTALL_DIR:-$HOME/.local/bin}
installer_url=${RTK_INSTALLER_URL:-https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh}
caller_path=$PATH

usable() {
  command -v rtk >/dev/null 2>&1 && rtk gain >/dev/null 2>&1
}

report() {
  local bin dir
  bin=$(command -v rtk)
  dir=$(dirname "$bin")
  printf 'rtk usable: %s\n' "$(rtk --version 2>/dev/null | head -1)"
  printf 'rtk path: %s\n' "$bin"
  printf 'RTK_DIR=%s\n' "$dir"
  case ":$caller_path:" in
    *":$dir:"*) ;;
    *) printf 'rtk is not on PATH; add this directory to PATH: %s\n' "$dir" ;;
  esac
}

check() {
  if usable; then
    report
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
  if command -v brew >/dev/null 2>&1 && [ -z "${RTK_INSTALLER_URL:-}" ]; then
    brew install rtk
  elif command -v winget >/dev/null 2>&1 && [ -z "${RTK_INSTALLER_URL:-}" ]; then
    winget install --id rtk-ai.rtk -e --accept-source-agreements --accept-package-agreements
  else
    command -v curl >/dev/null 2>&1 || { printf 'need curl to install rtk\n' >&2; return 1; }
    mkdir -p "$install_dir"
    if [ -n "${RTK_VERSION:-}" ]; then
      curl --max-time 120 --connect-timeout 15 -fsSL "$installer_url" \
        | RTK_INSTALL_DIR="$install_dir" RTK_VERSION="$RTK_VERSION" sh
    else
      curl --max-time 120 --connect-timeout 15 -fsSL "$installer_url" \
        | RTK_INSTALL_DIR="$install_dir" sh
    fi
  fi
  PATH="$install_dir:$PATH"
  export PATH
  usable
}

case "$action" in
  check) check ;;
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
    printf 'usage: scripts/rtk.sh [check|ensure]\n' >&2
    exit 2
    ;;
esac
