#!/bin/sh
# systemd-sleep hook: make S3 (deep) resume work on MacBookPro13,1.
# Installed as /usr/lib/systemd/system-sleep/macbook-s3-fix.sh
#  - keep the Apple NVMe *and its PCIe root port* out of D3cold
#  - keep the Thunderbolt PCIe root port (00:1c.4) out of D3cold: it fails
#    "D3hot to D0, device inaccessible" on resume and the next suspend hangs
#  - unload the Broadcom Wi-Fi (brcmfmac) and Thunderbolt drivers around suspend,
#    both of which are known to hang S3 resume on 2016/2017 MacBook Pros
#  - detach the Thunderbolt controller (04:00.0 and everything below it) before
#    suspend: it does not come back from S3, and the kernel otherwise waits
#    ~65 s for it on resume ("not ready 65535ms after resume; giving up").
#    After resume, power the root port back on and rescan it in the background
#    so resume is not blocked; this brings the USB-C ports back.
#  - only let the lid, keyboard/trackpad and power button wake the machine:
#    the PCIe ports, USB controller and Wi-Fi are disabled as wake sources,
#    and so is the SPI keyboard/trackpad (SPIT, GPE 0x17): it woke the machine
#    ~3 s into every suspend. Wake with the lid or the power button.
#  - during a Windows-mode test boot (acpi_osi=!Darwin) leave Thunderbolt
#    alone, to see whether the firmware brings it back from S3 by itself.
MODEF=/run/macbook-sleep-mode
TB=/sys/bus/pci/devices/0000:04:00.0
case "$1" in
  pre)
    WINTEST=0
    grep -q 'acpi_osi=!Darwin' /proc/cmdline && WINTEST=1
    MODE=deep
    echo "$MODE" > /sys/power/mem_sleep
    echo "$MODE" > "$MODEF"
    # Windows-mode test boot (acpi_osi=!Darwin): leave Thunderbolt alone so we
    # can see whether the firmware brings it back from S3 by itself.
    [ $WINTEST = 1 ] && echo wintest > "$MODEF"
    if [ "$MODE" = deep ]; then
    for d in 0000:00:1c.0 0000:01:00.0 0000:00:1c.4; do
      [ -w /sys/bus/pci/devices/$d/d3cold_allowed ] && echo 0 > /sys/bus/pci/devices/$d/d3cold_allowed
    done
    modprobe -r brcmfmac_wcc brcmfmac 2>/dev/null
    fi
    if [ "$MODE" = deep ] && [ $WINTEST = 0 ]; then
    modprobe -r thunderbolt 2>/dev/null
    [ -w "$TB/remove" ] && echo 1 > "$TB/remove"
    # Hand the Thunderbolt root port back to runtime PM (post sets it to "on").
    # If it is still "on" at suspend it comes back "D3hot to D0, device
    # inaccessible" and the machine wakes itself a few seconds into sleep.
    echo auto > /sys/bus/pci/devices/0000:00:1c.4/power/control
    fi
    for d in 0000:00:14.0 0000:00:1c.0 0000:00:1c.4 0000:00:1d.0 0000:00:1d.1 0000:02:00.0; do
      [ -w /sys/bus/pci/devices/$d/power/wakeup ] && echo disabled > /sys/bus/pci/devices/$d/power/wakeup
    done
    KBD=/sys/bus/spi/devices/spi-APP000D:00/power/wakeup
    [ -w "$KBD" ] && echo disabled > "$KBD"
    # The lid switch wakes the machine within seconds if it is already open
    # (sleep chosen from the menu). Let it wake only when sleeping lid-closed;
    # with the lid open, wake with the power button.
    LIDW=/sys/devices/platform/PNP0C0D:00/power/wakeup
    if grep -q closed /proc/acpi/button/lid/*/state 2>/dev/null; then
      echo enabled > "$LIDW"
    else
      echo disabled > "$LIDW"
    fi
    ;;
  post)
    MODE=$(cat "$MODEF" 2>/dev/null)
    rm -f "$MODEF"
    [ "$MODE" = s2idle ] && exit 0
    modprobe brcmfmac 2>/dev/null
    [ "$MODE" = wintest ] && exit 0
    # The root port is runtime-suspended (D3hot) once its children are gone, and a
    # rescan cannot see behind it: force it on first, then rescan just that port.
    RP=/sys/bus/pci/devices/0000:00:1c.4
    # Run it as its own transient unit: a plain background job is killed along
    # with systemd-suspend.service as soon as this hook returns.
    systemd-run --no-block --quiet --unit=macbook-tb-rescan-$$ --on-active=2 \
      /bin/sh -c "echo on > $RP/power/control; echo 1 > $RP/rescan; modprobe thunderbolt" \
      >/dev/null 2>&1
    ;;
esac
exit 0
