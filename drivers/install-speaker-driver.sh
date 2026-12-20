#!/bin/bash
# Internal speakers (Cirrus CS8409 + MAX98706 amps) via davidjo/snd_hda_macbookpro.
# Installs the source to /usr/local/src so system/usr/local/sbin/mbp-speaker-rebuild
# can rebuild it automatically for every new kernel (hooked from
# /etc/kernel/header_postinst.d/zz-mbp-speaker).
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
SRC=/usr/local/src/snd_hda_macbookpro
if [ -d "$SRC/.git" ]; then
  git -C "$SRC" pull --ff-only
else
  git clone https://github.com/davidjo/snd_hda_macbookpro.git "$SRC"
fi
/usr/local/sbin/mbp-speaker-rebuild "$(uname -r)"
tail -n 3 /var/log/mbp-speaker-rebuild.log
