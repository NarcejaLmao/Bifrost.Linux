install_base() {
  log "Extracting Arch Linux ARM rootfs"
  local url ok=0
  for url in "$ALARM_URL" $ALARM_FALLBACK_URLS; do
    log "Downloading $url"
    if curl -fL --retry 3 --connect-timeout 30 -o "$WORK/alarm.tar.gz" "$url"; then ok=1; break; fi
    warn "download failed: $url"
  done
  [ "$ok" = 1 ] || die "could not download the Arch Linux ARM rootfs from any mirror"
  bsdtar -tzf "$WORK/alarm.tar.gz" >/dev/null || die "downloaded rootfs is not a valid tarball"
  bsdtar -xpf "$WORK/alarm.tar.gz" -C "$ROOT"
  rm -f "$WORK/alarm.tar.gz"
  # tarball root entry can carry a foreign uid; systemd-tmpfiles rejects it
  chown root:root "$ROOT"; chmod 755 "$ROOT"
  rm -f "$ROOT/etc/resolv.conf"
  echo "nameserver 1.1.1.1" > "$ROOT/etc/resolv.conf"
  [ -x /usr/bin/qemu-aarch64-static ] && cp /usr/bin/qemu-aarch64-static "$ROOT/usr/bin/" || true
  mount -t proc proc "$ROOT/proc"
  mount -t sysfs sys "$ROOT/sys"
  mount --bind /dev "$ROOT/dev"
  mount --bind /dev/pts "$ROOT/dev/pts"
  mount -t tmpfs tmpfs "$ROOT/run"
}
