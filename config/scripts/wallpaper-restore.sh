#!/usr/bin/env bash

set -euo pipefail

readonly CACHE="$HOME/.cache/awww/last-wallpaper"

[[ -f "$CACHE" ]] || exit 0

WALL="$(cat "$CACHE")"
[[ -f "$WALL" ]] || exit 0

if [[ "${WALL,,}" =~ \.(mp4|mkv|webm|mov|m4v)$ ]]; then
  pkill -x mpvpaper 2>/dev/null || true
  mpvpaper -f -p -o "no-audio loop hwdec=auto" "*" "$WALL"
  exit 0
fi

for _ in $(seq 1 30); do
  awww query > /dev/null 2>&1 && break
  sleep 0.1
done

awww img "$WALL" -t none
