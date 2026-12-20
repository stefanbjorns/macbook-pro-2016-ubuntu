#!/bin/bash
# The author's KDE Plasma 6 input preferences. Matter of taste, so only
# applied with ./install.sh --kde-prefs.
#  - key repeat: 250 ms delay, 40/s (default 600 ms, 25/s)
#  - built-in touchpad pointer speed 0.55 (default 0)
#  - F3 (Mission Control key) -> Overview, F4 (Launchpad key) -> app launcher
#  - mouse back/forward side buttons -> Alt+Left / Alt+Right (see below)
#  - "Mac Traffic Lights" window decoration: red / yellow / green buttons
#  - the same button colours in Firefox (userChrome.css), restart Firefox
#
# Note: kwriteconfig6 only tells KWin about a change (--notify) when the value
# actually changes, so write a dummy value first.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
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

# Mouse side buttons. Some mice (e.g. Logitech Signature M650) send
# BTN_BACK / BTN_FORWARD, which Firefox ignores; it only knows BTN_SIDE /
# BTN_EXTRA. The codes come from the Logitech driver with no scan code, so a
# hwdb remap cannot touch them. KWin's button rebinding turns all four into
# Alt+Left / Alt+Right, which every browser and file manager understands.
RB=(--group ButtonRebinds --group Mouse)
kw "${RB[@]}" --key ExtraButton1 "Key,Alt+Left"    # BTN_SIDE
kw "${RB[@]}" --key ExtraButton2 "Key,Alt+Right"   # BTN_EXTRA
kw "${RB[@]}" --key ExtraButton3 "Key,Alt+Right"   # BTN_FORWARD
kw "${RB[@]}" --key ExtraButton4 "Key,Alt+Left"    # BTN_BACK

# Window decoration: Breeze-light title bar with macOS-coloured buttons.
# Button placement is left as it is (Plasma default: right side).
THEMES=~/.local/share/aurorae/themes
mkdir -p "$THEMES"
cp -r "$HERE/aurorae/MacTraffic" "$THEMES/"
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__MacTraffic
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

# Firefox draws its own title bar, so colour its buttons with userChrome.css
# in every profile found (snap and deb installs).
MARK="macOS-style traffic-light window buttons"
for ini in ~/snap/firefox/common/.mozilla/firefox/profiles.ini \
           ~/.mozilla/firefox/profiles.ini ~/.config/mozilla/firefox/profiles.ini; do
  [ -f "$ini" ] || continue
  base=$(dirname "$ini")
  while IFS= read -r rel; do
    prof="$base/$rel"; [ -d "$prof" ] || continue
    mkdir -p "$prof/chrome"
    if ! grep -qs "$MARK" "$prof/chrome/userChrome.css"; then
      cat "$HERE/firefox/userChrome.css" >> "$prof/chrome/userChrome.css"
    fi
    grep -qs legacyUserProfileCustomizations "$prof/user.js" ||
      echo 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' >> "$prof/user.js"
    echo "  Firefox profile $rel: window buttons coloured"
  done < <(sed -n 's/^Path=//p' "$ini")
done

echo "Key repeat, touchpad, mouse buttons and window buttons set."
echo "F3/F4 shortcuts apply at next login; restart Firefox (Ctrl+Q) for its buttons."
