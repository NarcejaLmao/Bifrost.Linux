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

  # Device-specific blobs (adsp/cdsp/...) are not in linux-firmware.
  if [ ! -d "$ROOT/usr/lib/firmware/updates/qcom/sm8550/ayntec/thor" ]; then
    warn "no Thor firmware in firmware/qcom/sm8550/ayntec/thor: remoteproc (adsp/cdsp) will fail with request_firmware -2 (see firmware/README.md)"
  fi
  [ -n "$(find "$ROOT/usr/lib/firmware/qcom/vpu" -name 'vpu*' 2>/dev/null | head -1)" ] \
    || warn "no qcom/vpu firmware in the image: qcom-iris will fail with firmware download failed -2"

  render "$SRC/templates/extlinux.conf.in" "$ROOT/boot/extlinux/extlinux.conf"
}
