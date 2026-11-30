#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

PAC="pacman --noconfirm"
pacman --help 2>&1 | grep -q disable-sandbox && PAC="$PAC --disable-sandbox"

pacman-key --init
pacman-key --populate archlinuxarm
$PAC -Rdd linux-aarch64 || true
$PAC -Syu
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' packages.txt)
$PAC -S --needed "${PKGS[@]}"

sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
echo LANG=en_US.UTF-8 > /etc/locale.conf
ln -sf /usr/share/zoneinfo/UTC /etc/localtime

userdel -r alarm 2>/dev/null || true
id arch >/dev/null 2>&1 || useradd -m -G wheel,video,audio,input -s /bin/bash arch
echo 'arch:arch' | chpasswd
echo 'root:root' | chpasswd
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel

systemctl enable NetworkManager systemd-timesyncd bifrost-resize.service
pacman -Scc --noconfirm >/dev/null 2>&1 || true
