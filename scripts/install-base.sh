install_base() {
  log "Extracting Arch Linux ARM rootfs"
  curl -fL --retry 3 -o "$WORK/alarm.tar.gz" "$ALARM_URL"
  bsdtar -xpf "$WORK/alarm.tar.gz" -C "$ROOT"
  rm -f "$WORK/alarm.tar.gz"
  rm -f "$ROOT/etc/resolv.conf"
  echo "nameserver 1.1.1.1" > "$ROOT/etc/resolv.conf"
  [ -x /usr/bin/qemu-aarch64-static ] && cp /usr/bin/qemu-aarch64-static "$ROOT/usr/bin/" || true
  mount --bind "$ROOT" "$ROOT"
  mount -t proc proc "$ROOT/proc"
  mount -t sysfs sys "$ROOT/sys"
  mount --bind /dev "$ROOT/dev"
  mount --bind /dev/pts "$ROOT/dev/pts"
  mount -t tmpfs tmpfs "$ROOT/run"
}
