fetch_kernel() {
  log "Fetching ROCKNIX SM8550 release"
  mkdir -p "$WORK/rocknix"
  cd "$WORK/rocknix"
  if [ -z "$ROCKNIX_TAG" ]; then
    gh release download --repo ROCKNIX/distribution --pattern 'ROCKNIX-SM8550.aarch64-*.img.gz' --clobber
  else
    gh release download "$ROCKNIX_TAG" --repo ROCKNIX/distribution --pattern 'ROCKNIX-SM8550.aarch64-*.img.gz' --clobber
  fi
  gunzip -f ROCKNIX-SM8550.aarch64-*.img.gz
  local rimg; rimg=$(ls ROCKNIX-SM8550.aarch64-*.img | head -1)

  RLOOP=$(losetup -fP --show "$rimg")
  local found=0 p
  for p in "${RLOOP}"p*; do
    if mount -o ro "$p" "$RMNT" 2>/dev/null; then
      if find "$RMNT" -maxdepth 2 \( -name KERNEL -o -name SYSTEM \) -type f | grep -q .; then found=1; break; fi
      umount "$RMNT"
    fi
  done
  [ "$found" = 1 ] || die "no ROCKNIX boot partition with KERNEL/SYSTEM found"

  local k; k=$(find "$RMNT" -maxdepth 2 \( -name KERNEL -o -name Image -o -name Image.gz \) -type f | head -1)
  [ -n "$k" ] || die "kernel file not found in ROCKNIX image"
  case "$(file -b "$k")" in
    *"gzip compressed"*) gunzip -c "$k" > "$KDIR/Image" ;;
    *"ARM64 boot executable"*|*"Linux kernel ARM64"*) cp "$k" "$KDIR/Image" ;;
    *"Android bootimg"*) die "ROCKNIX KERNEL is an Android boot image; unpack it first" ;;
    *) cp "$k" "$KDIR/Image"; echo "warning: unrecognised kernel format: $(file -b "$k")" ;;
  esac

  local dtb
  dtb=$(find "$RMNT" -name 'qcs8550-ayntec-thor.dtb' | head -1)
  [ -n "$dtb" ] || dtb=$(find "$RMNT" -iname '*thor*.dtb' ! -iname '*lite*' | head -1)
  [ -n "$dtb" ] || { find "$RMNT" -name '*.dtb'; die "no Thor dtb found in ROCKNIX image"; }
  cp "$dtb" "$KDIR/thor.dtb"
  DTB_NAME=$(basename "$dtb")
  echo "kernel: $k   dtb: $dtb"

  local sq; sq=$(find "$RMNT" -maxdepth 2 -name SYSTEM -type f | head -1)
  [ -n "$sq" ] || die "SYSTEM squashfs not found"
  log "Extracting modules and firmware from SYSTEM"
  rm -rf "$SYS"
  unsquashfs -no-progress -f -d "$SYS" "$sq" >/dev/null || true

  local moddir
  moddir=$(find "$SYS" -type d -path '*/lib/modules' | head -1)
  [ -n "$moddir" ] || die "no lib/modules in SYSTEM"
  KVER=$(ls "$moddir" | head -1)
  [ -n "$KVER" ] || die "empty modules dir"
  rm -rf "$KDIR/modules" "$KDIR/firmware"
  mkdir -p "$KDIR/modules" "$KDIR/firmware"
  cp -a "$moddir/$KVER" "$KDIR/modules/$KVER"
  while IFS= read -r fw; do cp -a "$fw"/. "$KDIR/firmware/"; done < <(find "$SYS" -type d -path '*/lib/firmware')
  echo "kernel version: $KVER"

  umount "$RMNT"
  losetup -d "$RLOOP"; RLOOP=""
  rm -rf "$SYS" "$WORK/rocknix"
  cd "$SRC"
}
