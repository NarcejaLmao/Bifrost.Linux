configure_rootfs() {
  log "Applying overlay and templates"
  cp -a "$SRC/overlay"/. "$ROOT"/
  chmod 755 "$ROOT/usr/local/sbin/bifrost-resize" "$ROOT/usr/local/sbin/bifrost-touch-map" "$ROOT/usr/local/sbin/bifrost-debug-display"
  render "$SRC/templates/fstab.in" "$ROOT/etc/fstab"
  echo "$DEVICE_HOSTNAME" > "$ROOT/etc/hostname"

  log "Running chroot setup (slow under qemu)"
  rm -rf "$ROOT/root/chroot"
  cp -a "$SRC/chroot" "$ROOT/root/chroot"
  chmod +x "$ROOT/root/chroot/setup.sh"
  chroot "$ROOT" /root/chroot/setup.sh
  rm -rf "$ROOT/root/chroot"
}
