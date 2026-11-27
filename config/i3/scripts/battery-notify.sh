#!/usr/bin/env bash
# Low-battery notifications for the i3 desktop, delivered through dunst.
# Run periodically (systemd user timer); safe to run by hand.
set -u

BAT="${BAT:-/sys/class/power_supply/BAT0}"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/battery-notify"
STATE="$STATE_DIR/last-threshold"
mkdir -p "$STATE_DIR"

cap=$(cat "$BAT/capacity" 2>/dev/null || true)
status=$(cat "$BAT/status" 2>/dev/null || true)

# Only warn while running on battery; reset history once plugged in.
if [ "$status" != "Discharging" ]; then
  rm -f "$STATE"
  exit 0
fi

case "$cap" in ''|*[!0-9]*) exit 0 ;; esac
command -v notify-send >/dev/null 2>&1 || exit 0

last=$(cat "$STATE" 2>/dev/null || echo 100)
case "$last" in ''|*[!0-9]*) last=100 ;; esac

send() {
  notify-send -a battery -u "$2" -i battery-caution \
    "Battery ${cap}%" "$3"
  printf '%s\n' "$1" > "$STATE"
}

if [ "$cap" -le 5 ] && [ "$last" -gt 5 ]; then
  send 5 critical "Plug in now - the battery is about to die."
elif [ "$cap" -le 10 ] && [ "$last" -gt 10 ]; then
  send 10 critical "Very low. Plug in soon."
elif [ "$cap" -le 20 ] && [ "$last" -gt 20 ]; then
  send 20 normal "Low battery. Consider plugging in."
fi
