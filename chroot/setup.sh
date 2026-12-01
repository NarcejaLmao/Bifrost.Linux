#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

PAC="pacman --noconfirm"
# --disable-sandbox is only listed in the operation help (pacman -S --help), not
# in plain `pacman --help`. Capture first: grep -q + pipefail can SIGPIPE.
SYNC_HELP="$(pacman -S --help 2>&1 || true)"
case "$SYNC_HELP" in *disable-sandbox*) PAC="$PAC --disable-sandbox" ;; esac

pacman-key --init
pacman-key --populate archlinuxarm
$PAC -Rdd linux-aarch64 || true
$PAC -Syu
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' packages.txt)
$PAC -S --needed "${PKGS[@]}"

# On-screen keyboard for touch. plasma-keyboard is KDE's own Wayland keyboard
# (Arch extra); maliit-keyboard is AUR-only. Install each only if a repo has it
# so a missing package does not fail the whole build.
OPTIONAL=(plasma-keyboard maliit-keyboard)
for pkg in "${OPTIONAL[@]}"; do
  if pacman -Si "$pkg" >/dev/null 2>&1; then
    $PAC -S --needed "$pkg"
  else
    echo "NOTE: optional package '$pkg' not in repos, skipping"
  fi
done

# Point KWin at whichever virtual keyboard was installed (prefer plasma-keyboard).
mapfile -t IMS < <(grep -rl --include='*.desktop' '^X-KDE-Wayland-VirtualKeyboard=true' /usr/share/applications 2>/dev/null)
IM=""
for f in "${IMS[@]}"; do case "$f" in *plasma*) IM="$f"; break ;; esac; done
[ -n "$IM" ] || IM="${IMS[0]:-}"
sed -i '/^InputMethod=/d' /etc/xdg/kwinrc
if [ -n "$IM" ]; then
  sed -i "/^\[Wayland\]/a InputMethod=$IM" /etc/xdg/kwinrc
else
  echo "WARNING: no Wayland virtual keyboard installed; no on-screen keyboard in the session"
fi

# Qualcomm firmware (Iris video codec vpu*.mbn, Adreno gmu/sqe, wifi/bt, ...).
# Arch split linux-firmware into per-vendor packages; fall back to the full one.
$PAC -S --needed linux-firmware-qcom || $PAC -S --needed linux-firmware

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

systemctl enable sddm NetworkManager systemd-timesyncd bifrost-resize.service
pacman -Scc --noconfirm >/dev/null 2>&1 || true
# stop gpg-agent/dirmngr spawned by pacman-key so the image can be unmounted
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
