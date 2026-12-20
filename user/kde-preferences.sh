#!/bin/bash
# The author's KDE Plasma 6 input preferences. Matter of taste, so only
# applied with ./install.sh --kde-prefs.
#  - key repeat: 250 ms delay, 40/s (default 600 ms, 25/s)
#  - built-in touchpad pointer speed 0.55 (default 0)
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
echo "Key repeat and touchpad speed set."
