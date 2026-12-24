#!/usr/bin/env bash

set -euo pipefail

output=$(niri msg pick-color 2>/dev/null || true)
[[ -n "$output" ]] || exit 0

hex=$(printf '%s\n' "$output" | grep -oE '#[0-9a-fA-F]{6}' | head -n1 || true)

if [[ -z "$hex" ]]; then
  rgb=$(printf '%s\n' "$output" | grep -oE 'rgb\([^)]+\)' | head -n1 || true)
  if [[ -n "$rgb" ]]; then
    hex=$(python3 -c '
import re, sys
vals = [float(x) for x in re.findall(r"[0-9]+(?:\.[0-9]+)?", sys.argv[1])]
if len(vals) >= 3:
    if max(vals[:3]) <= 1.0:
        vals = [round(v * 255) for v in vals[:3]]
    else:
        vals = [round(v) for v in vals[:3]]
    print("#{:02X}{:02X}{:02X}".format(*vals))
' "$rgb")
  fi
fi

if [[ -n "$hex" ]]; then
  printf '%s' "$hex" | wl-copy
  notify-send "Color Picker" "Copied $hex to clipboard"
fi
