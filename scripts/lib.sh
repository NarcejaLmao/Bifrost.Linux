log() { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

render() {
  sed -e "s|@ROOT_PARTUUID@|$ROOT_PARTUUID|g" \
      -e "s|@DTB_NAME@|$DTB_NAME|g" \
      -e "s|@CMDLINE_EXTRA@|$CMDLINE_EXTRA|g" \
      "$1" > "$2"
}

# Kill daemons (gpg-agent, dirmngr, ...) started inside the chroot; they keep
# /dev and friends busy and make umount fail.
kill_chroot_procs() {
  local r pid
  for r in /proc/[0-9]*/root; do
    pid="${r#/proc/}"; pid="${pid%/root}"
    [ "$(readlink "$r" 2>/dev/null)" = "$ROOT" ] && kill "$pid" 2>/dev/null
  done
  sleep 1
  for r in /proc/[0-9]*/root; do
    pid="${r#/proc/}"; pid="${pid%/root}"
    [ "$(readlink "$r" 2>/dev/null)" = "$ROOT" ] && kill -9 "$pid" 2>/dev/null
  done
  return 0
}

cleanup() {
  set +e
  local m
  for m in "$ROOT/dev/pts" "$ROOT/dev" "$ROOT/proc" "$ROOT/sys" "$ROOT/run" "$ROOT/boot" "$ROOT" "$ROOT"; do
    mountpoint -q "$m" && umount -l "$m"
  done
  [ -n "$LOOP" ] && losetup -d "$LOOP"
}
