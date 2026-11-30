install_kernel() {
  log "Installing kernel $KVER, devicetree, modules, firmware, extlinux"
  install -m644 "$KDIR/Image" "$ROOT/boot/Image"
  mkdir -p "$ROOT/boot/dtbs/qcom" "$ROOT/boot/extlinux"
  install -m644 "$KDIR/$DTB_NAME" "$ROOT/boot/dtbs/qcom/$DTB_NAME"

  mkdir -p "$ROOT/usr/lib/modules"
  rm -rf "$ROOT/usr/lib/modules/$KVER"
  cp -a "$KDIR/modroot/lib/modules/$KVER" "$ROOT/usr/lib/modules/$KVER"
  chroot "$ROOT" depmod -a "$KVER"

  if find "$SRC/firmware" -type f ! -name README.md | grep -q .; then
    mkdir -p "$ROOT/usr/lib/firmware/updates"
    cp -a "$SRC/firmware"/. "$ROOT/usr/lib/firmware/updates/"
    rm -f "$ROOT/usr/lib/firmware/updates/README.md"
  fi

  render "$SRC/templates/extlinux.conf.in" "$ROOT/boot/extlinux/extlinux.conf"
}
