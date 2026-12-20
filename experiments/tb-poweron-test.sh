#!/bin/sh
# One-off test, run as root AFTER a sleep, when USB-C has dropped to USB 2.
# Calls the Mac firmware's own GPIO routine that powers the Thunderbolt chip
# on (what the firmware itself does on wake in Windows mode), then rescans.
# Changes nothing permanently; a reboot undoes everything.
set -u
RP=/sys/bus/pci/devices/0000:00:1c.4
call() { echo "$1" > /proc/acpi/call; printf '%s -> %s\n' "$1" "$(tr -d '\0' < /proc/acpi/call)"; }
modprobe acpi_call || { echo "acpi_call module missing"; exit 1; }
echo "before: root port $( [ -e $RP ] && od -An -tx4 -N4 $RP/config 2>/dev/null || echo absent)"
call '\_SB.SGDI 0x02060000'
call '\_SB.SGDI 0x02060001'
sleep 1
[ -e $RP ] && echo on > $RP/power/control
echo 1 > /sys/bus/pci/rescan
sleep 3
[ -e $RP ] && echo 1 > $RP/rescan
sleep 2
modprobe thunderbolt
echo "after: root port $( [ -e $RP ] && od -An -tx4 -N4 $RP/config 2>/dev/null || echo absent)"
lspci | grep -iE 'thunderbolt|usb'
