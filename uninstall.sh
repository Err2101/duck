#!/usr/bin/env bash
# Remove vesktop-duck. Volumes are restored when the service stops.
#
#   ./uninstall.sh          remove everything but keep your settings
#   ./uninstall.sh --purge  also delete ~/.config/vesktop-duck
set -euo pipefail

BINDIR="$HOME/.local/bin"
UNITDIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
APPDIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICONDIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/128x128/apps"
AUTOSTART="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"

systemctl --user disable --now vesktop-duck.service 2>/dev/null || true
pkill -f "$BINDIR/vesktop-duck-tray" 2>/dev/null || true
rm -f "$BINDIR/vesktop-duck" "$BINDIR/vesktop-duck-tray" \
      "$UNITDIR/vesktop-duck.service" \
      "$APPDIR/vesktop-duck-tray.desktop" "$AUTOSTART/vesktop-duck-tray.desktop" \
      "$ICONDIR/vesktop-duck.png" \
      "$HOME/.local/state/vesktop-duck.json"
systemctl --user daemon-reload

if [ "${1:-}" = "--purge" ]; then
  rm -rf "$HOME/.config/vesktop-duck"
  echo "Removed vesktop-duck and its settings."
else
  echo "Removed vesktop-duck (settings kept in ~/.config/vesktop-duck)."
fi
