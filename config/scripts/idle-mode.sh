#!/usr/bin/env bash

set -euo pipefail

readonly STATE_FILE="$HOME/.cache/idle-mode"
mkdir -p "$(dirname "$STATE_FILE")"

get_mode() {
  if [[ -f "$STATE_FILE" ]]; then
    cat "$STATE_FILE"
  else
    echo "60"
  fi
}

apply_mode() {
  local -r mode="$1"
  pkill -x swayidle 2>/dev/null || true

  case "$mode" in
    60)
      printf '60\n' > "$STATE_FILE"
      setsid -f swayidle -w \
        timeout 3600 'niri msg action power-off-monitors' \
        resume 'niri msg action power-on-monitors' \
        timeout 3900 'pgrep -x gtklock >/dev/null || gtklock' \
        before-sleep 'pgrep -x gtklock >/dev/null || gtklock' \
        >/dev/null 2>&1 </dev/null
      ;;
    120)
      printf '120\n' > "$STATE_FILE"
      setsid -f swayidle -w \
        timeout 7200 'niri msg action power-off-monitors' \
        resume 'niri msg action power-on-monitors' \
        timeout 7500 'pgrep -x gtklock >/dev/null || gtklock' \
        before-sleep 'pgrep -x gtklock >/dev/null || gtklock' \
        >/dev/null 2>&1 </dev/null
      ;;
    none)
      printf 'none\n' > "$STATE_FILE"
      ;;
    *)
      printf '60\n' > "$STATE_FILE"
      apply_mode "60"
      return
      ;;
  esac
}

if [[ "${1:-}" == "apply" ]]; then
  apply_mode "$(get_mode)"
  exit 0
fi

current=$(get_mode)
label_current="${current}"
[[ "$current" != "none" ]] && label_current="${current}m"

readonly OPT_60="󰥔  60 Minutes"
readonly OPT_120="󰥔  120 Minutes"
readonly OPT_NONE="󰅶  None (Off)"

choice=$(printf '%s\n' "$OPT_60" "$OPT_120" "$OPT_NONE" | \
  rofi -dmenu -i -p "Idle [$label_current]" \
    -theme-str 'window { width: 260px; } listview { lines: 3; }')

case "$choice" in
  "$OPT_60")
    apply_mode "60"
    notify-send "Idle Mode" "Timeout set to 60 minutes"
    ;;
  "$OPT_120")
    apply_mode "120"
    notify-send "Idle Mode" "Timeout set to 120 minutes"
    ;;
  "$OPT_NONE")
    apply_mode "none"
    notify-send "Idle Mode" "Idle timeout disabled (Off)"
    ;;
esac
