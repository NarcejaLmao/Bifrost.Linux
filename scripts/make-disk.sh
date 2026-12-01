make_disk() {
  log "Creating $IMG ($IMG_SIZE)"
  rm -f "$IMG"
  truncate -s "$IMG_SIZE" "$IMG"
  ROOT_PARTUUID=$(uuidgen | tr 'A-Z' 'a-z')
  sgdisk -o \
    -n "1:2048:+${BOOT_SIZE}" -t 1:EF00 -c 1:BIFROSTBOOT \
    -n 2:0:0 -t 2:8300 -c 2:bifrostroot -u "2:${ROOT_PARTUUID}" "$IMG" >/dev/null
  LOOP=$(losetup -fP --show "$IMG")
  mkfs.vfat -F32 -n BIFROSTBOOT "${LOOP}p1" >/dev/null
  mkfs.ext4 -q -L bifrostroot "${LOOP}p2"
  mount "${LOOP}p2" "$ROOT"
  mount --bind "$ROOT" "$ROOT"
  mkdir -p "$ROOT/boot"
  mount "${LOOP}p1" "$ROOT/boot"
}
