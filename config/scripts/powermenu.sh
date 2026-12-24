#!/usr/bin/env bash

set -euo pipefail

readonly LOCK="󰌾  Lock"
readonly SLEEP="󰤄  Sleep"
readonly LOGOUT="󰍃  Logout"
readonly REBOOT="󰜉  Reboot"
readonly SHUTDOWN="󰐥  Shutdown"

choice=$(printf '%s\n' "$LOCK" "$SLEEP" "$LOGOUT" "$REBOOT" "$SHUTDOWN" | \
    rofi -dmenu -i -p "Power" \
        -theme-str 'window { width: 260px; } listview { lines: 5; }')

case "$choice" in
    "$LOCK")     gtklock ;;
    "$SLEEP")    systemctl suspend ;;
    "$LOGOUT")   niri msg action quit --skip-confirmation ;;
    "$REBOOT")   systemctl reboot ;;
    "$SHUTDOWN") systemctl poweroff ;;
esac
