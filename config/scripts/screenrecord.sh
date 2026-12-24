#!/usr/bin/env bash

set -euo pipefail

readonly PIDFILE="/tmp/wf-recorder.pid"
readonly OUTDIR="$HOME/Videos/screenrecord"
readonly CONF_FILE="$HOME/.config/screenrecord.conf"
readonly VAAPI_DEV="/dev/dri/renderD128"

# Defaults
AREA="full"
RESOLUTION="native"
FPS="60"
BITRATE="8M"
AUDIO="system"
CODEC="h264_vaapi"

load_config() {
  if [[ -f "$CONF_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$CONF_FILE"
  fi
}

save_config() {
  mkdir -p "$(dirname "$CONF_FILE")"
  cat > "$CONF_FILE" <<EOF
AREA="$AREA"
RESOLUTION="$RESOLUTION"
FPS="$FPS"
BITRATE="$BITRATE"
AUDIO="$AUDIO"
CODEC="$CODEC"
EOF
}

stop_recording() {
  killall -s SIGINT wf-recorder
  while pgrep -x "wf-recorder" >/dev/null; do
    sleep 0.1
  done

  local last_file=""
  last_file="$(cat "$PIDFILE" 2>/dev/null || echo "")"
  rm -f "$PIDFILE"
  pkill -RTMIN+8 waybar 2>/dev/null || true

  if [[ -n "$last_file" && -f "$last_file" ]]; then
    notify-send --app-name="Screen Recorder" --expire-time=2500 \
      "Recording Finished" "Saved $(basename "$last_file")"
  else
    notify-send --app-name="Screen Recorder" --expire-time=2500 \
      "Recording Finished" "Video saved to Videos/screenrecord"
  fi
}

rofi_pick() {
  local prompt="$1"
  shift
  local lines=$#
  printf '%s\n' "$@" | rofi -dmenu -i -p "$prompt" \
    -theme-str "window { width: 380px; } listview { lines: ${lines}; }"
}

configure_menu() {
  while true; do
    local opt_start="󰑊  Start Recording  [$AREA | $RESOLUTION | ${FPS}fps | $BITRATE | $AUDIO]"
    local opt_area="󰩭  Area: $AREA"
    local opt_res="󰍹  Resolution: $RESOLUTION"
    local opt_fps="󰥔  Framerate: $FPS"
    local opt_bit="󰓅  Bitrate: $BITRATE"
    local opt_aud="󰍬  Audio: $AUDIO"
    local opt_enc="󰘚  Encoder: $CODEC"

    local choice
    choice=$(rofi_pick "Screen Record" \
      "$opt_start" "$opt_area" "$opt_res" "$opt_fps" "$opt_bit" "$opt_aud" "$opt_enc") || return 1

    case "$choice" in
      "$opt_start")
        return 0
        ;;
      "$opt_area")
        local sel
        sel=$(rofi_pick "Area" "full" "region") || continue
        AREA="$sel"
        save_config
        ;;
      "$opt_res")
        local sel
        sel=$(rofi_pick "Resolution" "native" "1080p" "720p" "480p") || continue
        RESOLUTION="$sel"
        save_config
        ;;
      "$opt_fps")
        local sel
        sel=$(rofi_pick "Framerate" "60" "30" "auto") || continue
        FPS="$sel"
        save_config
        ;;
      "$opt_bit")
        local sel
        sel=$(rofi_pick "Bitrate" "4M" "8M" "12M" "20M") || continue
        BITRATE="$sel"
        save_config
        ;;
      "$opt_aud")
        local sel
        sel=$(rofi_pick "Audio Input" "system" "mic" "none") || continue
        AUDIO="$sel"
        save_config
        ;;
      "$opt_enc")
        local sel
        sel=$(rofi_pick "Encoder" "h264_vaapi" "libx264") || continue
        CODEC="$sel"
        save_config
        ;;
    esac
  done
}

build_filter() {
  local width=""
  case "$RESOLUTION" in
    1080p) width="1920" ;;
    720p)  width="1280" ;;
    480p)  width="854" ;;
    *)     width="" ;;
  esac

  if [[ "$CODEC" == "h264_vaapi" ]]; then
    if [[ -n "$width" ]]; then
      echo "scale_vaapi=w=${width}:h=-2:format=nv12"
    else
      echo "scale_vaapi=format=nv12"
    fi
  elif [[ -n "$width" ]]; then
    echo "scale=${width}:-2"
  fi
}

start_recording() {
  local -a args=()

  if [[ "$AREA" == "region" ]]; then
    local geom
    geom="$(slurp 2>/dev/null)" || return 0
    [[ -n "$geom" ]] || return 0
    args+=(-g "$geom")
  fi

  case "$AUDIO" in
    system)
      local sink
      sink="$(pactl get-default-sink 2>/dev/null || echo "")"
      if [[ -n "$sink" ]]; then
        args+=("--audio=${sink}.monitor")
      else
        args+=(--audio)
      fi
      ;;
    mic)
      local src
      src="$(pactl get-default-source 2>/dev/null || echo "")"
      if [[ -n "$src" ]]; then
        args+=("--audio=${src}")
      else
        args+=(--audio)
      fi
      ;;
    none)
      ;;
  esac

  if [[ "$FPS" != "auto" ]]; then
    args+=(-r "$FPS")
  fi

  if [[ "$CODEC" == "h264_vaapi" && -e "$VAAPI_DEV" ]]; then
    args+=(-c h264_vaapi -d "$VAAPI_DEV")
  else
    args+=(-c libx264 -x yuv420p -p preset=veryfast)
  fi

  args+=(-p "b=$BITRATE")

  local filter
  filter="$(build_filter)"
  if [[ -n "$filter" ]]; then
    args+=(-F "$filter")
  fi

  mkdir -p "$OUTDIR"
  local file="$OUTDIR/recording_$(date '+%Y-%m-%d_%H-%M-%S').mp4"
  echo "$file" > "$PIDFILE"
  args+=(-f "$file")

  notify-send --app-name="Screen Recorder" --expire-time=1800 \
    "Recording Started" "${RESOLUTION} | ${FPS}fps | ${BITRATE} | audio: ${AUDIO} (Super+Shift+G to stop)"

  nohup wf-recorder "${args[@]}" >/tmp/wf-recorder.log 2>&1 </dev/null &
  pkill -RTMIN+8 waybar 2>/dev/null || true

  sleep 0.6
  if ! pgrep -x "wf-recorder" >/dev/null; then
    rm -f "$PIDFILE"
    pkill -RTMIN+8 waybar 2>/dev/null || true
    notify-send --app-name="Screen Recorder" --expire-time=4000 \
      "Recording Failed" "Check /tmp/wf-recorder.log"
    exit 1
  fi
}

main() {
  if pgrep -x "wf-recorder" >/dev/null; then
    stop_recording
    exit 0
  fi

  load_config
  save_config

  if [[ "${1:-}" != "quick" ]]; then
    configure_menu || exit 0
  fi

  start_recording
}

main "$@"
