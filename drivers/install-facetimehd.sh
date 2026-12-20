#!/bin/bash
# FaceTime HD camera (Broadcom 1570) via patjak/facetimehd, built with DKMS so
# it is rebuilt for new kernels. The firmware is extracted from an Apple macOS
# update image on Apple's CDN (only the needed byte ranges, ~17 MB).
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
apt-get install -y dkms git curl xz-utils cpio linux-headers-"$(uname -r)"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
git clone --depth 1 https://github.com/patjak/facetimehd-firmware.git "$W/fw"
make -C "$W/fw"
make -C "$W/fw" install

git clone --depth 1 https://github.com/patjak/facetimehd.git "$W/drv"
VER=$(sed -n 's/^PACKAGE_VERSION=//p' "$W/drv/dkms.conf")
dkms remove "facetimehd/$VER" --all >/dev/null 2>&1 || true
rm -rf "/usr/src/facetimehd-$VER"
cp -r "$W/drv" "/usr/src/facetimehd-$VER"; rm -rf "/usr/src/facetimehd-$VER/.git"
dkms install "facetimehd/$VER"
modprobe facetimehd
sleep 2; ls -l /dev/video*
