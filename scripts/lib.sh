log() { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

render() {
  sed -e "s|@ROOT_PARTUUID@|$ROOT_PARTUUID|g" \
      -e "s|@DTB_NAME@|$DTB_NAME|g" \
      -e "s|@CMDLINE_EXTRA@|$CMDLINE_EXTRA|g" \
      "$1" > "$2"
}

cleanup() {
  set +e
  local m
  for m in "$ROOT/dev/pts" "$ROOT/dev" "$ROOT/proc" "$ROOT/sys" "$ROOT/run" "$ROOT/boot" "$ROOT" "$ROOT"; do
    mountpoint -q "$m" && umount -l "$m"
  done
  [ -n "$LOOP" ] && losetup -d "$LOOP"
}
