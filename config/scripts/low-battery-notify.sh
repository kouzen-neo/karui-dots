#!/usr/bin/env bash

set -u

readonly POLL_INTERVAL_SECONDS=60
readonly WARN_LEVEL=20
readonly CRITICAL_LEVEL=10
readonly SHUTDOWN_LEVEL=5
readonly RESET_LEVEL=21
readonly LOCK_FILE="$HOME/.cache/low-battery-notify.lock"

detect_battery_dir() {
  local candidate
  for candidate in /sys/class/power_supply/BAT*; do
    if [[ -r "$candidate/status" && -r "$candidate/capacity" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

BAT_DIR="$(detect_battery_dir || true)"
if [[ -z "$BAT_DIR" ]]; then
  exit 0
fi

# Prevent duplicate background instances (e.g. if also started via systemd)
mkdir -p "$(dirname "$LOCK_FILE")"
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  exit 0
fi

notified_20=0
notified_10=0
notified_5=0

while true; do
  if [[ -r "$BAT_DIR/status" && -r "$BAT_DIR/capacity" ]]; then
    battery_status=$(<"$BAT_DIR/status")
    battery_level=$(<"$BAT_DIR/capacity")

    if [[ "$battery_status" == "Discharging" ]]; then
      if (( battery_level <= WARN_LEVEL && battery_level > CRITICAL_LEVEL && notified_20 == 0 )); then
        notify-send -u critical "Battery ${battery_level}%" "Connect charger"
        notified_20=1
      elif (( battery_level <= CRITICAL_LEVEL && battery_level > SHUTDOWN_LEVEL && notified_10 == 0 )); then
        notify-send -u critical "Battery ${battery_level}%" "Connect charger now"
        notified_10=1
      elif (( battery_level <= SHUTDOWN_LEVEL && notified_5 == 0 )); then
        notify-send -u critical "Battery ${battery_level}%" "System will shutdown soon"
        notified_5=1
      fi
    elif [[ "$battery_status" == "Charging" || "$battery_status" == "Full" ]] || (( battery_level > RESET_LEVEL )); then
      notified_20=0
      notified_10=0
      notified_5=0
    fi
  fi

  sleep "$POLL_INTERVAL_SECONDS"
done
