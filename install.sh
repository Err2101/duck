#!/usr/bin/env bash
# Install vesktop-duck for the current user (no root needed).
#
#   ./install.sh               install service + tray icon (tray autostarts at login)
#   ./install.sh --no-tray     service only; edit ~/.config/vesktop-duck/config.json by hand
#   ./install.sh --no-autostart  install the tray but don't start it at login
set -euo pipefail

cd "$(dirname "$0")"
BINDIR="$HOME/.local/bin"
UNITDIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
APPDIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICONDIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/128x128/apps"
AUTOSTART="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"

TRAY=1 AUTO=1
for arg in "$@"; do
  case "$arg" in
    --no-tray) TRAY=0 ;;
    --no-autostart) AUTO=0 ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

ok()   { printf '  \e[32mok\e[0m   %s\n' "$*"; }
warn() { printf '  \e[33mwarn\e[0m %s\n' "$*"; }
fail() { printf '  \e[31mfail\e[0m %s\n' "$*"; FAILED=1; }
FAILED=0

echo "Checking requirements..."
for cmd in python3 pactl pw-record systemctl; do
  command -v "$cmd" >/dev/null && ok "$cmd" || fail "$cmd not found"
done
if command -v pactl >/dev/null; then
  if pactl info 2>/dev/null | grep -q 'on PipeWire'; then ok "PipeWire (pipewire-pulse)"
  else fail "audio server is not PipeWire with pipewire-pulse (plain PulseAudio isn't supported)"; fi
  pactl -f json info >/dev/null 2>&1 && ok "pactl JSON output" \
    || fail "pactl is too old for -f json (needs PulseAudio/pipewire-pulse tools 16+)"
fi
if command -v pw-record >/dev/null; then
  pw-record --help 2>&1 | grep -q -- '--raw' && ok "pw-record --raw" \
    || fail "pw-record is too old (needs --raw; update PipeWire)"
fi
systemctl --user show-environment >/dev/null 2>&1 && ok "systemd user session" \
  || fail "no systemd user session"
if [ "$TRAY" = 1 ]; then
  if python3 -c 'import PySide6' 2>/dev/null; then ok "PySide6 (tray icon)"
  else
    fail "PySide6 not installed (tray icon). Install it, e.g.:"
    echo "         Arch: sudo pacman -S pyside6    Fedora: sudo dnf install python3-pyside6"
    echo "         Debian/Ubuntu: sudo apt install python3-pyside6.qtwidgets"
    echo "         or rerun with --no-tray to skip the tray icon"
  fi
fi
[ "$FAILED" = 0 ] || { echo; echo "Fix the above and run ./install.sh again."; exit 1; }

echo "Installing..."
install -Dm755 vesktop-duck "$BINDIR/vesktop-duck"
install -Dm644 vesktop-duck.service "$UNITDIR/vesktop-duck.service"
ok "service -> $BINDIR/vesktop-duck"

if [ "$TRAY" = 1 ]; then
  install -Dm755 vesktop-duck-tray "$BINDIR/vesktop-duck-tray"
  mkdir -p "$ICONDIR"
  if "$BINDIR/vesktop-duck-tray" --export-icon "$ICONDIR/vesktop-duck.png" 2>/dev/null; then
    ICON=vesktop-duck
  else
    ICON=audio-volume-low
    warn "no emoji font with a duck found; using a speaker icon (install Noto Color Emoji for the duck)"
  fi
  sed -e "s|@BINDIR@|$BINDIR|" -e "s|@ICON@|$ICON|" vesktop-duck-tray.desktop.in > tray.desktop.tmp
  install -Dm644 tray.desktop.tmp "$APPDIR/vesktop-duck-tray.desktop"
  if [ "$AUTO" = 1 ]; then
    install -Dm644 tray.desktop.tmp "$AUTOSTART/vesktop-duck-tray.desktop"
    ok "tray icon (starts at login)"
  else
    rm -f "$AUTOSTART/vesktop-duck-tray.desktop"
    ok "tray icon (not autostarted; launch \"Vesktop Ducking\" from your app menu)"
  fi
  rm -f tray.desktop.tmp
fi

systemctl --user daemon-reload
systemctl --user enable vesktop-duck.service >/dev/null 2>&1
systemctl --user restart vesktop-duck.service
sleep 1
systemctl --user is-active --quiet vesktop-duck && ok "vesktop-duck service running" \
  || { fail "service didn't start: journalctl --user -u vesktop-duck"; exit 1; }

if [ "$TRAY" = 1 ] && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
  pkill -f "$BINDIR/vesktop-duck-tray" 2>/dev/null || true
  setsid -f "$BINDIR/vesktop-duck-tray" >/dev/null 2>&1 </dev/null
  ok "tray icon started"
fi

echo
echo "Done. Settings: tray icon (left-click), or ~/.config/vesktop-duck/config.json"
echo "Tune sensitivity from real calls: journalctl --user -u vesktop-duck -f"
