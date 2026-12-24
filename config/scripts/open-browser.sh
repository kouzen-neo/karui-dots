#!/usr/bin/env bash
# Launch the preferred installed web browser.

set -euo pipefail

if [[ -n "${BROWSER:-}" ]] && command -v "$BROWSER" >/dev/null 2>&1; then
  exec "$BROWSER" "$@"
fi

if command -v google-chrome-stable >/dev/null 2>&1; then
  exec google-chrome-stable --enable-features=TouchpadOverscrollHistoryNavigation "$@"
fi

for candidate in chromium firefox zen-browser brave librewolf; do
  if command -v "$candidate" >/dev/null 2>&1; then
    exec "$candidate" "$@"
  fi
done

if command -v xdg-open >/dev/null 2>&1; then
  exec xdg-open "https://"
fi

notify-send --app-name="Browser" "No browser found" "Install a browser or set the \$BROWSER environment variable."
exit 1
