#!/bin/bash
# Install the MacBookPro13,1 fixes on Ubuntu (KDE Plasma 6).
#
#   ./install.sh                 system fixes + drivers + user services
#   ./install.sh --no-drivers    skip the speaker and camera drivers
#   ./install.sh --no-sleep-on-ac  also block sleep while on the charger
#                                  (workaround for USB-C docks, see README)
#   ./install.sh --kde-prefs     also apply the author's KDE input preferences
#
# Run as your normal user; it asks for sudo when needed. Safe to re-run.
set -euo pipefail
cd "$(dirname "$0")"

DRIVERS=1 NOSLEEP=0 KDEPREFS=0
for a in "$@"; do
  case "$a" in
    --no-drivers) DRIVERS=0 ;;
    --no-sleep-on-ac) NOSLEEP=1 ;;
    --kde-prefs) KDEPREFS=1 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
  esac
done
[ "$(id -u)" != 0 ] || { echo "Run as your normal user, not root."; exit 1; }

model=$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)
if [ "$model" != "MacBookPro13,1" ]; then
  echo "This is '$model', not a MacBookPro13,1. Some fixes (PCI addresses in"
  echo "the sleep hook) are specific to that model."
  read -rp "Continue anyway? [y/N] " ok; [ "$ok" = y ] || exit 1
fi

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

say "Installing system files (sudo)"
sudo bash -s "$NOSLEEP" <<'ROOT'
set -euo pipefail
NOSLEEP=$1
cd system
find . -type f | while read -r f; do
  dst="/${f#./}"
  [ "$NOSLEEP" = 1 ] || case "$dst" in *macbook-no-sleep-on-ac*) continue ;; esac
  mode=644; [ -x "$f" ] && mode=755
  install -D -m "$mode" "$f" "$dst"
  echo "  $dst"
done
systemctl daemon-reload
systemctl enable apple-nvme-d3cold.service
[ "$NOSLEEP" = 1 ] && systemctl enable --now macbook-no-sleep-on-ac.service
udevadm control --reload
update-initramfs -u
update-grub
ROOT

if [ "$DRIVERS" = 1 ]; then
  say "Speaker driver (Cirrus CS8409)"
  sudo ./drivers/install-speaker-driver.sh
  say "FaceTime HD camera driver"
  sudo ./drivers/install-facetimehd.sh
fi

say "User services (auto brightness, camera low-light)"
install -D -m 755 user/bin/kde-auto-brightness "$HOME/.local/bin/kde-auto-brightness"
install -D -m 755 user/bin/facetime-low-light "$HOME/.local/bin/facetime-low-light"
mkdir -p "$HOME/.config/systemd/user"
install -m 644 user/systemd/*.service "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable kde-auto-brightness.service facetime-low-light.service
systemctl --user restart kde-auto-brightness.service || true

if [ "$KDEPREFS" = 1 ]; then
  say "KDE input preferences"
  ./user/kde-preferences.sh
fi

say "Done. Reboot to load the kernel parameters, initramfs and drivers."
