finish_image() {
  log "Finalising"
  rm -f "$ROOT/usr/bin/qemu-aarch64-static"
  rm -rf "$ROOT/var/cache/pacman/pkg"/* "$ROOT/var/lib/pacman/sync"/* 2>/dev/null || true
  sync
  local m
  for m in "$ROOT/dev/pts" "$ROOT/dev" "$ROOT/proc" "$ROOT/sys" "$ROOT/run" "$ROOT/boot" "$ROOT" "$ROOT"; do
    mountpoint -q "$m" && umount "$m"
  done
  e2fsck -fyD "${LOOP}p2" >/dev/null || true
  losetup -d "$LOOP"; LOOP=""
  log "Compressing"
  xz -T0 -6 -f -k "$IMG"
  rm -f "$IMG"
  ( cd "$OUT" && sha256sum bifrost.img.xz > bifrost.img.xz.sha256 )
  ls -lh "$OUT"
}
