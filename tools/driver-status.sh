#!/bin/bash
# Show, for every installed kernel, whether the out-of-tree drivers are built.
# Run it after a kernel update, before rebooting into the new kernel.
running=$(uname -r)
default=$(basename "$(readlink -f /boot/vmlinuz 2>/dev/null)" | sed 's/^vmlinuz-//')
printf '%-24s %-8s %-10s %-8s %s\n' KERNEL HEADERS SPEAKERS CAMERA NOTE
for m in /lib/modules/*; do
  k=$(basename "$m")
  [ -e "/boot/vmlinuz-$k" ] || continue
  h=no;  [ -d "$m/build" ] && h=yes
  s=MISSING; ls "$m"/updates/codecs/cirrus/snd-hda-codec-cs8409.ko* >/dev/null 2>&1 && s=ok
  c=MISSING; ls "$m"/updates/dkms/facetimehd.ko* >/dev/null 2>&1 && c=ok
  note=""; [ "$k" = "$running" ] && note="running"
  [ "$k" = "$default" ] && note="${note:+$note, }boots next"
  printf '%-24s %-8s %-10s %-8s %s\n' "$k" "$h" "$s" "$c" "$note"
done
