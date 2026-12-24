#!/usr/bin/env bash
# Lightweight Rofi settings hub for desktop utilities.

set -euo pipefail

readonly SCRIPTS_DIR="$HOME/.config/scripts"
readonly ROFI_WIDTH="320px"
readonly DND_MODE="do-not-disturb"

readonly OPT_WALLPAPER="󰸉  Wallpaper & Theme"
readonly OPT_IDLE="󰥔  Idle Timeout"
readonly OPT_RECORD="󰑊  Screen Recorder"
readonly OPT_AUDIO="󰕾  Audio Mixer"
readonly OPT_NETWORK="󰤨  Network (Wi-Fi)"
readonly OPT_BLUETOOTH="󰂯  Bluetooth"
readonly OPT_SYSTEM="  System Monitor"
readonly OPT_DISPLAYS="󰍹  Displays"
readonly OPT_CLEAR_CLIP="󰃢  Clear Clipboard"
readonly OPT_WAYBAR="󰑓  Restart Waybar"
readonly OPT_POWER="󰐥  Power Menu"

is_dnd_active() {
  command -v makoctl >/dev/null 2>&1 && makoctl mode 2>/dev/null | grep -qx "$DND_MODE"
}

toggle_dnd() {
  if ! command -v makoctl >/dev/null 2>&1; then
    return 0
  fi

  if is_dnd_active; then
    makoctl mode -r "$DND_MODE" >/dev/null
    notify-send --app-name="Notifications" --expire-time=1800 "Do Not Disturb Off" "Notifications resumed"
  else
    makoctl dismiss -a 2>/dev/null || true
    makoctl mode -a "$DND_MODE" >/dev/null
  fi
}

open_bluetooth() {
  if command -v bluetui >/dev/null 2>&1; then
    exec alacritty --title "Bluetooth" -e bluetui
  fi
  exec alacritty --title "Bluetooth" -e bluetoothctl
}

clear_clipboard() {
  if command -v cliphist >/dev/null 2>&1; then
    cliphist wipe
  fi
  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy --clear
  fi
  notify-send --app-name="Clipboard" --expire-time=1800 "Clipboard Cleared" "Clipboard history has been wiped"
}

restart_waybar() {
  pkill -x waybar 2>/dev/null || true
  setsid -f waybar >/dev/null 2>&1 </dev/null
}

main() {
  local opt_dnd="󰂚  Do Not Disturb: Off"
  if is_dnd_active; then
    opt_dnd="󰂛  Do Not Disturb: On"
  fi

  local -a options=(
    "$OPT_WALLPAPER"
    "$OPT_IDLE"
    "$opt_dnd"
    "$OPT_RECORD"
    "$OPT_AUDIO"
    "$OPT_NETWORK"
    "$OPT_BLUETOOTH"
    "$OPT_SYSTEM"
    "$OPT_DISPLAYS"
    "$OPT_CLEAR_CLIP"
    "$OPT_WAYBAR"
    "$OPT_POWER"
  )

  local choice
  choice="$(printf '%s\n' "${options[@]}" | \
    rofi -dmenu -i -p "Settings" \
      -theme-str "window { width: ${ROFI_WIDTH}; } listview { lines: ${#options[@]}; }")" || exit 0

  case "$choice" in
    "$OPT_WALLPAPER")  exec "$SCRIPTS_DIR/bgselector.sh" ;;
    "$OPT_IDLE")       exec "$SCRIPTS_DIR/idle-mode.sh" ;;
    "$opt_dnd")        toggle_dnd ;;
    "$OPT_RECORD")     exec "$SCRIPTS_DIR/screenrecord.sh" ;;
    "$OPT_AUDIO")      exec alacritty --title "Audio Mixer" -e wiremix ;;
    "$OPT_NETWORK")    exec alacritty --title "nmtui" -e nmtui ;;
    "$OPT_BLUETOOTH")  open_bluetooth ;;
    "$OPT_SYSTEM")     exec alacritty --title "System Monitor" -e htop ;;
    "$OPT_DISPLAYS")   exec alacritty --title "Displays" -e bash -c 'niri msg outputs; printf "\nPress Enter to close..."; read -r _' ;;
    "$OPT_CLEAR_CLIP") clear_clipboard ;;
    "$OPT_WAYBAR")     restart_waybar ;;
    "$OPT_POWER")      exec "$SCRIPTS_DIR/powermenu.sh" ;;
  esac
}

main "$@"
