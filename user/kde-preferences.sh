#!/bin/bash
# The author's KDE Plasma 6 input preferences. Matter of taste, so only
# applied with ./install.sh --kde-prefs.
#  - key repeat: 250 ms delay, 40/s (default 600 ms, 25/s)
#  - built-in touchpad pointer speed 0.55 (default 0)
#  - F3 (Mission Control key) -> Overview, F4 (Launchpad key) -> app launcher
#
# Note: kwriteconfig6 only tells KWin about a change (--notify) when the value
# actually changes, so write a dummy value first.
set -euo pipefail
kw() { kwriteconfig6 --notify --file kcminputrc "$@"; }

kw --group Keyboard --key KeyRepeat repeat
kw --group Keyboard --key RepeatDelay 0;  kw --group Keyboard --key RepeatDelay 250
kw --group Keyboard --key RepeatRate 0;   kw --group Keyboard --key RepeatRate 40

TP=(--group Libinput --group 1739 --group 1367 --group "Apple SPI Touchpad")
kw "${TP[@]}" --key NaturalScroll true
kw "${TP[@]}" --key PointerAcceleration 0
kw "${TP[@]}" --key PointerAcceleration 0.550
# F3 / F4 send XF86LaunchA / XF86LaunchB ("Launch (A)" / "Launch (B)" in KDE).
# Written to kglobalshortcutsrc rather than set over D-Bus: calling
# kglobalaccel's setForeignShortcutKeys made KWin abort once, taking every
# open window with it. Takes effect at the next login.
add_shortcut() {  # component action key
  local cur keys rest
  cur=$(kreadconfig6 --file kglobalshortcutsrc --group "$1" --key "$2")
  [ -n "$cur" ] || { echo "  $1/$2 not found, skipped"; return; }
  keys=${cur%%,*}; rest=${cur#*,}
  case $'\t'"$keys"$'\t' in *$'\t'"$3"$'\t'*) return ;; esac
  kwriteconfig6 --file kglobalshortcutsrc --group "$1" --key "$2" "$keys"$'\t'"$3,$rest"
}
add_shortcut kwin Overview "Launch (A)"
add_shortcut plasmashell "activate application launcher" "Launch (B)"

echo "Key repeat and touchpad speed set. F3/F4 shortcuts apply at next login."
