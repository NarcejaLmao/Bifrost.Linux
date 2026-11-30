#!/usr/bin/env bash
# Bifrost.Linux image builder. Run as root. Steps live in scripts/, config in
# config.sh, kernel config in kernel/, files that land in the image in
# overlay/, templates/, firmware/ and chroot/.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ "$(id -u)" -eq 0 ] || { echo "run as root"; exit 1; }

source "$SRC/config.sh"
for f in lib build-kernel make-disk install-base configure install-kernel finish; do
  source "$SRC/scripts/$f.sh"
done

trap cleanup EXIT
mkdir -p "$OUT" "$WORK" "$ROOT"

build_kernel
make_disk
install_base
configure_rootfs
install_kernel
finish_image
