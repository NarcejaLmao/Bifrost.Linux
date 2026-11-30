build_kernel() {
  log "Fetching mainline Linux ($KERNEL_REF from $KERNEL_GIT)"
  rm -rf "$LINUX_SRC" "$KBUILD" "$KDIR"
  mkdir -p "$KDIR" "$KBUILD"
  git clone --depth 1 --branch "$KERNEL_REF" "$KERNEL_GIT" "$LINUX_SRC"

  local dts="$LINUX_SRC/arch/arm64/boot/dts/qcom/qcs8550-ayntec-thor.dts"
  [ -f "$dts" ] || die "$KERNEL_REF has no qcs8550-ayntec-thor.dts; set KERNEL_REF to a newer mainline ref"

  cd "$LINUX_SRC"
  apply_openabl_patch
  apply_local_patches

  local MK=(make -C "$LINUX_SRC" O="$KBUILD" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j"$(nproc)")

  log "Configuring kernel"
  "${MK[@]}" defconfig
  : > "$KBUILD/panels.config"
  local sym
  for sym in $(grep -hoE '^config DRM_PANEL_[A-Z0-9_]*(ICNA|CH13726|CHIPONE|CHIPWEALTH)[A-Z0-9_]*' drivers/gpu/drm/panel/Kconfig | awk '{print $2}'); do
    echo "CONFIG_$sym=m" >> "$KBUILD/panels.config"
  done
  [ -s "$KBUILD/panels.config" ] || warn "no Thor panel driver found in this tree; the screens may stay blank"
  ARCH=arm64 "$LINUX_SRC/scripts/kconfig/merge_config.sh" -m -O "$KBUILD" "$KBUILD/.config" "$SRC/kernel/bifrost.config" "$KBUILD/panels.config" >/dev/null
  "${MK[@]}" olddefconfig

  log "Building kernel (slow)"
  "${MK[@]}" Image modules qcom/qcs8550-ayntec-thor.dtb
  KVER=$("${MK[@]}" -s kernelrelease)

  log "Staging kernel $KVER"
  install -m644 "$KBUILD/arch/arm64/boot/Image" "$KDIR/Image"
  install -m644 "$KBUILD/arch/arm64/boot/dts/qcom/$DTB_NAME" "$KDIR/$DTB_NAME"
  "${MK[@]}" modules_install INSTALL_MOD_PATH="$KDIR/modroot" INSTALL_MOD_STRIP=1
  rm -f "$KDIR/modroot/lib/modules/$KVER/build" "$KDIR/modroot/lib/modules/$KVER/source"

  rm -rf "$LINUX_SRC" "$KBUILD"
  cd "$SRC"
}

apply_openabl_patch() {
  [ "$APPLY_OPENABL_PATCH" = 1 ] || return 0
  log "Applying OpenABL kernel patch (qcom_scm allowlist for UEFI variables)"
  git clone --depth 1 https://github.com/OpenHandheldCollective/OpenABL "$WORK/openabl" || { warn "could not fetch OpenABL"; return 0; }
  local p n=0
  for p in "$WORK/openabl"/Linux/*.patch "$WORK/openabl"/Linux/*.diff; do
    [ -f "$p" ] || continue
    n=$((n+1))
    if patch -p1 -N --dry-run < "$p" >/dev/null 2>&1; then
      patch -p1 -N < "$p"
    else
      warn "$(basename "$p") does not apply to this tree; skipping"
    fi
  done
  [ "$n" -gt 0 ] || warn "no patch found in OpenABL/Linux"
  rm -rf "$WORK/openabl"
}

apply_local_patches() {
  local p
  for p in "$SRC"/kernel/patches/*.patch; do
    [ -f "$p" ] || continue
    log "Applying $(basename "$p")"
    patch -p1 < "$p"
  done
}
