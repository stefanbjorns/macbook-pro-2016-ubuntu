#!/bin/sh
# Keep the MacBook awake whenever the charger is plugged in. Sleep (S3) kills
# the USB-C dock's display and Ethernet until a reboot, so while on power,
# block sleep and the lid-close action. On battery, sleep works normally.
INHIBIT_PID=""

charging() { [ "$(cat /sys/class/power_supply/ADP1/online 2>/dev/null)" = 1 ]; }

trap '[ -n "$INHIBIT_PID" ] && kill "$INHIBIT_PID" 2>/dev/null; exit 0' TERM INT

while :; do
  if charging; then
    if [ -z "$INHIBIT_PID" ] || ! kill -0 "$INHIBIT_PID" 2>/dev/null; then
      systemd-inhibit --what=sleep:handle-lid-switch --mode=block \
        --who="No sleep on charger" --why="On charger: sleep would disconnect the USB-C dock" \
        sleep infinity &
      INHIBIT_PID=$!
      echo "charging: sleep blocked"
    fi
  elif [ -n "$INHIBIT_PID" ]; then
    kill "$INHIBIT_PID" 2>/dev/null
    INHIBIT_PID=""
    echo "on battery: sleep allowed"
  fi
  sleep 5
done
