finish_image() {
  log "Finalising"
  rm -f "$ROOT/usr/bin/qemu-aarch64-static"
  rm -rf "$ROOT/var/cache/pacman/pkg"/* "$ROOT/var/lib/pacman/sync"/* 2>/dev/null || true
  # drop docs/man/info and non-English locales (headless device image)
  rm -rf "$ROOT/usr/share/doc" "$ROOT/usr/share/man" "$ROOT/usr/share/info" \
         "$ROOT/usr/share/gtk-doc" "$ROOT/usr/share/help" 2>/dev/null || true
  find "$ROOT/usr/share/locale" -mindepth 1 -maxdepth 1 \
    ! -name 'en*' ! -name locale.alias -exec rm -rf {} + 2>/dev/null || true
  rm -rf "$ROOT/var/log/journal"/* "$ROOT/var/log/pacman.log" "$ROOT/root/.cache" 2>/dev/null || true
  # punch holes for freed blocks so they read back as zeros (compress to nothing)
  fstrim "$ROOT" 2>/dev/null || true
  fstrim "$ROOT/boot" 2>/dev/null || true
  sync
  kill_chroot_procs
  local m i
  for m in "$ROOT/dev/pts" "$ROOT/dev" "$ROOT/proc" "$ROOT/sys" "$ROOT/run" "$ROOT/boot" "$ROOT" "$ROOT"; do
    mountpoint -q "$m" || continue
    for i in 1 2 3 4 5; do umount "$m" 2>/dev/null && break; sleep 1; done
    mountpoint -q "$m" && { warn "lazy unmount of $m"; umount -l "$m"; }
  done
  e2fsck -fyD "${LOOP}p2" >/dev/null || true
  shrink_image
  log "Compressing"
  xz -T0 -9e -f -k "$IMG"
  rm -f "$IMG"
  ( cd "$OUT" && sha256sum bifrost.img.xz > bifrost.img.xz.sha256 )
  ls -lh "$OUT"
}

# Shrink the root filesystem, its partition and the image file to the minimum
# (plus a little slack). The first-boot bifrost-resize service grows it back
# to fill the SD card, so nothing is lost.
shrink_image() {
  local p2="${LOOP}p2" min bs slack_k size_k start sectors end
  log "Shrinking image to minimum size"
  e2fsck -fy "$p2" >/dev/null || true
  min=$(resize2fs -P "$p2" 2>/dev/null | awk '/minimum size/ {print $NF}')
  bs=$(dumpe2fs -h "$p2" 2>/dev/null | awk '/^Block size/ {print $NF}')
  [ -n "$min" ] && [ -n "$bs" ] || die "could not determine minimum filesystem size"
  slack_k=$(( ${SHRINK_SLACK_MB:-32} * 1024 ))
  size_k=$(( min * bs / 1024 + slack_k ))
  resize2fs "$p2" "${size_k}K" >/dev/null
  e2fsck -fy "$p2" >/dev/null || true

  start=$(sgdisk -i 2 "$IMG" | awk '/First sector/ {print $3}')
  sectors=$(( size_k * 2 ))
  sectors=$(( (sectors + 2047) / 2048 * 2048 ))   # 1 MiB aligned
  end=$(( start + sectors - 1 ))
  losetup -d "$LOOP"; LOOP=""
  sgdisk -d 2 -n "2:${start}:${end}" -t 2:8300 -c 2:bifrostroot -u "2:${ROOT_PARTUUID}" "$IMG" >/dev/null
  # keep room for the backup GPT (33 sectors), then re-create it at the new end
  truncate -s $(( (end + 1 + 33) * 512 )) "$IMG"
  sgdisk -e "$IMG" >/dev/null 2>&1 || true
  sgdisk -v "$IMG" || true
  ls -l "$IMG"
}
