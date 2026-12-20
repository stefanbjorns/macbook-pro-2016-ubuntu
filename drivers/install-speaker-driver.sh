#!/bin/bash
# Internal speakers (Cirrus CS8409 + MAX98706 amps) via davidjo/snd_hda_macbookpro.
# Installs the source to /usr/local/src so /usr/local/sbin/mbp-speaker-rebuild
# can rebuild it automatically for every new kernel (hooked from
# /etc/kernel/header_postinst.d/zz-mbp-speaker). Builds it now for every
# installed kernel that has headers.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
SRC=/usr/local/src/snd_hda_macbookpro
if [ -d "$SRC/.git" ]; then
  git -c safe.directory="$SRC" -C "$SRC" pull --ff-only
else
  git clone https://github.com/davidjo/snd_hda_macbookpro.git "$SRC"
fi
for m in /lib/modules/*; do
  [ -d "$m/build" ] && /usr/local/sbin/mbp-speaker-rebuild "$(basename "$m")"
done
grep -E "^(OK|FAILED)" /var/log/mbp-speaker-rebuild.log | tail -n 5
