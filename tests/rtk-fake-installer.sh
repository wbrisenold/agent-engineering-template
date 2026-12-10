#!/bin/sh
# Fixture: stands in for the RTK installer in C23. Writes a fake rtk binary.
set -eu
dir=${RTK_INSTALL_DIR:?RTK_INSTALL_DIR required}
mkdir -p "$dir"
cat > "$dir/rtk" <<'RTK'
#!/bin/sh
case "${1:-}" in
  gain) echo "rtk gain (fixture)"; exit 0 ;;
  --version) echo "rtk 0.0.0-fixture" ;;
  init) printf '%s\n' "$*" >> "${RTK_HOOK_LOG:-/dev/null}" ;;
  *) exit 0 ;;
esac
RTK
chmod +x "$dir/rtk"
