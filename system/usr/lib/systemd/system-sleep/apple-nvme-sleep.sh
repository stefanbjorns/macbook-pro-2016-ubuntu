#!/bin/sh
# Prevent Apple NVMe controller from entering D3cold before suspend and after resume
case "$1/$2" in
    pre/*|post/*)
        for dev in /sys/bus/pci/devices/*; do
            if [ -f "$dev/vendor" ] && [ "$(cat "$dev/vendor" 2>/dev/null)" = "0x106b" ]; then
                if [ -f "$dev/d3cold_allowed" ]; then
                    echo 0 > "$dev/d3cold_allowed"
                fi
            fi
        done
        ;;
esac
