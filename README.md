# Ubuntu on the 13-inch MacBook Pro (2016, no Touch Bar)

**Make Ubuntu run properly on the 2016 13" MacBook Pro without Touch Bar:**
reliable sleep, working speakers and camera, a touchpad that doesn't freeze,
and automatic brightness, all installed with one script.

| | |
|---|---|
| **Model** | MacBook Pro (13-inch, 2016, Two Thunderbolt 3 ports) |
| **Model identifier** | `MacBookPro13,1` (check with `cat /sys/class/dmi/id/product_name`) |
| **Apple model number** | A1708 |
| **Tested with** | Ubuntu 26.04.1 LTS, kernel 7.3.0-oem, KDE Plasma 6.6 on Wayland |

> Out of the box, Ubuntu boots on this machine but the speakers are silent,
> the camera does not exist, sleep hangs or eats the SSD, and the
> touchpad gets stuck. This repository fixes all of that, and every fix is
> explained below so you can take only what you need.

---

## Contents

- [Quick start](#quick-start)
- [What works](#what-works)
- [Will it work on my Mac?](#will-it-work-on-my-mac)
- [What each fix does](#what-each-fix-does)
- [Kernel updates](#kernel-updates)
- [Known issues](#known-issues)
- [Uninstall](#uninstall)
- [Contributing](#contributing)
- [Credits](#credits)

## Quick start

```bash
git clone https://github.com/stefanbjorns/macbook-pro-2016-ubuntu.git
cd macbook-pro-2016-ubuntu
./install.sh
sudo reboot
```

Run it as your normal user; it asks for `sudo` when it needs it. It is safe to
run again, for example after reinstalling or when you pull an update.

| Option | What it does |
|---|---|
| `--no-drivers` | Skip building the speaker and camera drivers. |
| `--no-sleep-on-ac` | Never sleep while the charger is connected (for USB-C docks, [see below](#no-sleep-on-the-charger-optional)). |
| `--kde-prefs` | Also apply the author's KDE preferences: faster key repeat and touchpad, Mac-style F3/F4 keys, mouse back/forward buttons in Firefox, and red/yellow/green window buttons. |

## What works

| Hardware | Status | Notes |
|---|:---:|---|
| Display, Iris 540 graphics | ✅ | Works out of the box. |
| Wi-Fi (Broadcom BCM4350) | ✅ | `iommu=pt`; driver reloaded around sleep. |
| Bluetooth | ✅ | Works out of the box. |
| Keyboard (SPI) | ✅ | ISO layout fix for European keyboards. |
| Keyboard backlight | ✅ | Automatic, from the ambient light sensor. |
| Touchpad (SPI) | ✅ | Palm rejection tuned from measurements: no frozen cursor, no palm clicks. |
| Internal speakers (Cirrus CS8409) | ✅ | Out-of-tree driver, rebuilt automatically on kernel updates. |
| Headphone jack, microphone | ❔ | Detected, not yet tested. |
| FaceTime HD camera | ✅ | `facetimehd` driver via DKMS, low-light fix. |
| Suspend / resume (S3) | ✅ | NVMe and Thunderbolt handled by a sleep hook. |
| Ambient light sensor | ✅ | Drives screen and keyboard brightness. |
| Fan and temperature sensors | ✅ | `applesmc`, works out of the box. |
| USB-C / Thunderbolt 3, USB-C docks | ✅ | USB 3 controller kept awake so docks come up at full speed. |
| DisplayLink dock displays | ✅ | Two 2560×1440 screens on a ThinkPad Hybrid USB-C dock; needs the DisplayLink driver. |
| Battery life in sleep | ⚠️ | About 1.8 % per hour in S3, measured over 23 hours. |

## Will it work on my Mac?

Only the `MacBookPro13,1` has been tested. The 2016–2017 MacBook Pros share a
lot of hardware, so much of this should carry over, but **treat other models
as untested**. Reports are very welcome ([Contributing](#contributing)).

| Model | Identifier | What to expect |
|---|---|---|
| 13" 2016, no Touch Bar | `MacBookPro13,1` | ✅ Tested, everything in this README. |
| 13" 2017, no Touch Bar | `MacBookPro14,1` | Probably most of it. Same SPI keyboard/touchpad, NVMe, camera and CS8409 audio. The sleep hook uses fixed PCI addresses (`00:1c.0`, `00:1c.4`, `04:00.0`…) that you must check with `lspci`. |
| 13" 2016–2017 with Touch Bar | `MacBookPro13,2` `14,2` | Keyboard, camera, audio and NVMe fixes likely apply. The Touch Bar itself is not covered here, and PCI addresses differ. |
| 15" 2016–2017 | `MacBookPro13,3` `14,3` | Partly. Different audio amplifiers and a discrete GPU; not covered here. |
| 2018 and later (T2 chip) | `MacBookPro15,x`+ | ❌ No. T2 Macs need a different set of drivers; see [t2linux.org](https://t2linux.org). |

`install.sh` checks the model identifier and asks before continuing on
anything other than a `MacBookPro13,1`. Pieces that are safe on any of these
models: the touchpad quirk (after you measure your own values), the camera
driver, `kde-auto-brightness`, and the keyboard layout fix.

## What each fix does

Everything is plain files: `system/` mirrors where files go under `/`, and
`user/` goes into your home directory. Nothing is hidden in the installer.

### Sleep and the NVMe SSD

The Apple NVMe controller (`106b:2003`) does not come back from the D3cold
power state, which shows up as I/O errors or a frozen machine after resume.
The Thunderbolt controller does not come back from S3 at all.

- **Kernel parameters** (`etc/default/grub.d/99-macbook-sleep.cfg`):
  `nvme_core.default_ps_max_latency_us=0 nvme.noacpi=1 button.lid_init_state=open pci=noaer reboot=pci`
- **Keep the NVMe out of D3cold**: a udev rule, a boot service
  (`apple-nvme-d3cold.service`) and a sleep hook (`apple-nvme-sleep.sh`).
- **Use real S3 sleep** (`etc/systemd/sleep.conf.d/macbook-sleep.conf`) instead
  of s2idle, which drains the battery far faster on this machine.
- **The main sleep hook** (`usr/lib/systemd/system-sleep/macbook-s3-fix.sh`).
  Before sleep it keeps the NVMe and Thunderbolt root ports out of D3cold,
  unloads the Wi-Fi and Thunderbolt drivers, detaches the Thunderbolt
  controller, and limits wake-up to the lid and the power button (the SPI
  keyboard otherwise wakes the machine about 3 seconds into every sleep).
  After resume it reloads Wi-Fi and rescans the Thunderbolt port in the
  background so the USB-C ports come back without delaying wake-up. Every step
  is commented in the file.

### Wi-Fi

`iommu=pt` (`etc/default/grub.d/99-macbook-wifi.cfg`) keeps the Broadcom card
stable.

### Keyboard layout

On ISO (European) keyboards, Linux swaps the key next to left Shift with the
key below Esc. `etc/modprobe.d/apple.conf` sets `iso_layout=1` for the internal
keyboard (`applespi`) and external Apple keyboards (`hid_apple`).

### Touchpad: the cursor freezes

libinput ignores touches it thinks are palms. With the wrong thresholds it
decides that a normal finger pressing slightly harder is a palm, **in the
middle of moving the cursor**, and the cursor stops until you lift the finger.

The values in `etc/libinput/local-overrides.quirks` were measured on this
machine with `sudo libinput record /dev/input/eventX`, which logs the size
and position of every touch:

| Touch | Size (touch major) |
|---|---|
| Normal finger | peaks at ~800, 95 % under ~700 |
| Palm resting on the right edge | lands small, grows to 1100–3400 |

A palm starts as a small touch, so libinput first treats it as a finger and
the cursor jumps or clicks until the touch grows past the threshold. With a
threshold of 1700 some palms took 300 ms to be caught, and some never were.
Too low a threshold (850) caught firmly pressed fingers instead. The palm
threshold is therefore **1200** and the thumb threshold 1100. Hands differ:
if the cursor freezes when you press firmly, raise both by a couple of
hundred; if your palm still moves the cursor, lower them. Takes effect after you log out and in.

### Speakers

The internal speakers sit behind a Cirrus CS8409 bridge and two MAX98706
amplifiers that the mainline driver does not set up.
[davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro)
does. The trouble with any out-of-tree driver is that the next kernel update
silently breaks it, so this repository adds automatic rebuilds:

- `drivers/install-speaker-driver.sh` puts the driver source in
  `/usr/local/src/snd_hda_macbookpro` and builds it for the running kernel.
- `/usr/local/sbin/mbp-speaker-rebuild`, called by
  `/etc/kernel/header_postinst.d/zz-mbp-speaker`, rebuilds it every time new
  kernel headers are installed. Ubuntu ships no `linux-source` for its OEM
  kernels, so the matching sound sources are fetched from kernel.org and
  verified against kernel.org's `sha256sums`.
- A failed rebuild never breaks `apt`. It is logged to
  `/var/log/mbp-speaker-rebuild.log` and shown as a desktop notification.

### FaceTime HD camera

The camera is a PCIe device that needs
[patjak/facetimehd](https://github.com/patjak/facetimehd) plus firmware that
Apple only ships inside macOS. `drivers/install-facetimehd.sh` extracts the
firmware with
[facetimehd-firmware](https://github.com/patjak/facetimehd-firmware) (about
17 MB downloaded from Apple's update servers) and builds the driver with DKMS,
so it survives kernel updates.

**Dark picture fix:** the driver runs the camera at a fixed 30 fps, which
limits each frame's exposure to 1/30 s, so the image is very dark indoors.
`user/bin/facetime-low-light` runs at login and lets the camera lower its
frame rate in the dark. In a dim room the average brightness of the picture
went from 9 to 97 (out of 255).

### Automatic brightness

The ambient light sensor (`acpi-als`) works, but KDE Plasma does not use it.
`user/bin/kde-auto-brightness` is a small user service that reads it every two
seconds and:

- fades the screen brightness along a lux → percent curve, through KDE's own
  `org.kde.ScreenBrightness` interface, so the brightness slider stays in sync;
- turns the keyboard backlight on below 8 lux and off above 40 lux, with a gap
  in between so it does not flicker;
- steps aside when you change the brightness yourself, or when KDE dims the
  screen for inactivity: it pauses for 15 minutes, or until the room light
  changes a lot. A keyboard backlight level you choose is remembered.

Tune `CURVE` and the `KBD_*` settings at the top of the file. Watch it work
with `journalctl --user -u kde-auto-brightness -f`.

### USB-C docks and DisplayLink displays

The USB 3 controller inside the Thunderbolt 3 chip (Alpine Ridge JHL6540,
`8086:15d4`) runtime-suspends when nothing is plugged in, and on this Mac it
does **not** wake up when you then plug something into a USB-C port. The dock
still appears, but only its USB 2 side: hubs, mouse and keyboard work, while
everything on its USB 3 side is missing, including the DisplayLink chip
(so no external displays) and the dock's Ethernet.

`etc/udev/rules.d/99-macbook-thunderbolt-usb3.rules` keeps that controller
and its bridges powered (`power/control=on`). It applies at boot, after
resume (the sleep hook rescans the Thunderbolt port, which re-adds the
devices) and on hot-plug. It costs a little power.

The DisplayLink driver itself is not part of this repository: install
**DisplayLink USB Graphics Software for Ubuntu** from
[Synaptics](https://www.synaptics.com/products/displaylink-graphics/downloads/ubuntu)
(it adds Synaptics' apt repository and the `evdi` kernel module). Tested with
a Lenovo ThinkPad Hybrid USB-C with USB-A Dock (`17e9:6015`) driving two
2560×1440 @ 60 Hz screens.

Check that a dock is on USB 3: `lsusb` should list its devices on a bus with
a `3.0 root hub`, and DisplayLink displays appear in
`kscreen-doctor -o` as `DVI-I-1`, `DVI-I-2`.

### No sleep on the charger (optional)

With a USB-C dock, S3 sleep can leave the dock's display and Ethernet dead
until a reboot. `--no-sleep-on-ac` installs a small service that blocks sleep
and the lid-close action while the charger is connected. On battery, sleep
works as normal.

### KDE preferences (optional)

`--kde-prefs` applies the author's taste:

- key repeat 250 ms / 40 per second, touchpad speed 0.55;
- **F3** (the Mission Control key, three boxes) opens KDE's **Overview**, and
  **F4** (the Launchpad key, six boxes) opens the **application launcher**.
  Out of the box these keys send `XF86LaunchA` / `XF86LaunchB` and do nothing
  in KDE. Takes effect at the next login.
- **Mouse back/forward buttons in Firefox.** Some mice (a Logitech Signature
  M650 here) send `BTN_BACK` / `BTN_FORWARD` for their side buttons. Chromium
  and Electron apps treat those as back/forward, Firefox ignores them: it only
  knows `BTN_SIDE` / `BTN_EXTRA`. The Logitech driver sends them without a
  scan code, so a udev hwdb remap cannot reach them. Instead KWin's button
  rebinding (`[ButtonRebinds][Mouse]` in `kcminputrc`) turns the side buttons
  into **Alt+Left / Alt+Right**, which every browser and file manager
  understands. Applies at once.
- **macOS-coloured window buttons.** `user/aurorae/MacTraffic` is a small
  Aurorae window decoration: a Breeze-light title bar with red / yellow /
  green round buttons that show ✕ – + on hover and turn grey in inactive
  windows. The buttons stay where Plasma puts them (right side). Firefox draws
  its own title bar, so the script also adds `user/firefox/userChrome.css` to
  each Firefox profile and turns on
  `toolkit.legacyUserProfileCustomizations.stylesheets`; restart Firefox
  fully (Ctrl+Q) for it to apply. Switch back under *System Settings →
  Colors & Themes → Window Decorations*.

Two notes for anyone scripting KDE: `kwriteconfig6 --notify` only tells KWin
about a change when the stored value actually changes, so the script writes a
dummy value first. And do not set global shortcuts with kglobalaccel's
`setForeignShortcutKeys` D-Bus call while logged in: it crashed KWin (and with
it every open window) during testing, so the script edits
`kglobalshortcutsrc` instead.

## Kernel updates

Two drivers live outside the kernel and must be rebuilt for every new kernel:
the speaker driver and the camera driver. **Both rebuild themselves
automatically** when Ubuntu installs new kernel headers (which it does
together with every kernel update), so normally you do nothing.

| Driver | Rebuilt by | If it fails |
|---|---|---|
| Speakers (`snd-hda-codec-cs8409`) | `/etc/kernel/header_postinst.d/zz-mbp-speaker` → `mbp-speaker-rebuild` | Desktop notification + `/var/log/mbp-speaker-rebuild.log` |
| Camera (`facetimehd`) | DKMS (`AUTOINSTALL=yes`) | Shown in the `apt` output; `dkms status` |

Everything else (kernel parameters, sleep hook, touchpad and keyboard
settings) does not depend on the kernel version and carries over by itself.

**After a kernel update, before rebooting**, you can check that both drivers
are ready for the new kernel:

```bash
./tools/driver-status.sh
```

```
KERNEL                   HEADERS  SPEAKERS   CAMERA   NOTE
7.3.0-1004-oem           yes      ok         ok       running
7.3.0-1007-oem           yes      ok         ok       boots next
```

If the kernel that **boots next** shows `MISSING`, rebuild by hand:

```bash
sudo mbp-speaker-rebuild 7.3.0-1007-oem      # speakers
sudo dkms autoinstall -k 7.3.0-1007-oem      # camera
```

`HEADERS no` means the headers for that kernel are not installed; install
them with `sudo apt install linux-headers-<version>` and the drivers build
automatically. If a new kernel breaks a driver's source, the old kernel still
works: pick it under *Advanced options* in the GRUB menu (hold <kbd>Esc</kbd>
or <kbd>Shift</kbd> while booting) and check the driver's upstream project for
a fix.

## Known issues

- **USB-C docks after sleep.** The Thunderbolt controller is reset on resume.
  Simple USB-C devices come back; a dock may lose its displays and Ethernet
  until you unplug and replug it. Use `--no-sleep-on-ac` if you sleep while
  docked.
- **`Touch jump detected and discarded`** appears in the log a few times an
  hour. The SPI touchpad occasionally reports a bogus position and libinput
  drops it. At worst you notice a tiny hitch.
- **Battery percentage jumps** by a few percent on aging batteries; the gauge
  itself is noisy.

## Experiments

`experiments/` holds things that were tried and are **not installed**:

- `99-macbook-thunderbolt.cfg` boots with `acpi_osi=!Darwin`, so the firmware
  manages Thunderbolt power the way it does under Boot Camp.
- `tb-poweron-test.sh` calls the firmware's own GPIO routine that powers the
  Thunderbolt chip back on after sleep (needs `acpi_call`).

If you get Thunderbolt to come back cleanly after S3, please open an issue.

## Uninstall

```bash
# system files
cd macbook-pro-2016-ubuntu/system && find . -type f | sed 's|^\.||' | xargs sudo rm -f
sudo systemctl disable apple-nvme-d3cold.service macbook-no-sleep-on-ac.service
sudo update-grub && sudo update-initramfs -u

# drivers
sudo dkms remove facetimehd/<version> --all        # see: dkms status
sudo rm -f /lib/modules/*/updates/codecs/cirrus/snd-hda-codec-cs8409.ko && sudo depmod -a

# user services
systemctl --user disable --now kde-auto-brightness facetime-low-light
rm ~/.local/bin/kde-auto-brightness ~/.local/bin/facetime-low-light
```

## Contributing

Issues and pull requests are welcome, especially:

- results on other 2016–2017 models (paste `cat /sys/class/dmi/id/product_name`
  and what worked);
- touchpad measurements from other hands and machines;
- a clean Thunderbolt resume.

## Credits

This builds on the work of others:

- [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro): the speaker driver.
- [patjak/facetimehd](https://github.com/patjak/facetimehd) and
  [patjak/facetimehd-firmware](https://github.com/patjak/facetimehd-firmware): the camera driver and firmware extraction.
- The Linux `applespi`, `applesmc` and `brcmfmac` drivers and their maintainers.

## License

[MIT](LICENSE) for the scripts and configuration in this repository. The
drivers it downloads keep their own licenses.

*MacBook Pro and FaceTime are trademarks of Apple Inc. This project is not
affiliated with or endorsed by Apple.*
