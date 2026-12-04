#!/bin/bash
# Launcher for the MT5 EA systemd service (headless, virtual display).
# Started by mt5-ea.service. Do not run MT5 twice: check first.
set -u
export WINEPREFIX="${WINEPREFIX:-$HOME/.wine-mt5}"
export WINEARCH=win64
export DISPLAY=:99

if pgrep -f "terminal64.exe" >/dev/null; then
  echo "MT5 already running, exiting."
  exit 0
fi

# Virtual display (killed on service stop)
Xvfb :99 -screen 0 1280x800x16 >/var/log/xvfb.log 2>&1 &
XVFB_PID=$!
sleep 2
openbox >/var/log/openbox.log 2>&1 &
sleep 1

TERM_EXE="$(find "$WINEPREFIX/drive_c" -maxdepth 5 -name "terminal64.exe" 2>/dev/null | head -1)"
if [ -z "$TERM_EXE" ]; then
  echo "ERROR: terminal64.exe not found under $WINEPREFIX (MT5 not installed?)."
  kill $XVFB_PID 2>/dev/null || true
  exit 1
fi

echo "Starting MT5: $TERM_EXE"
# /portable keeps all MT5 data inside its own folder (easier backup).
wine "$TERM_EXE" /portable &
MT5_PID=$!
wait $MT5_PID
kill $XVFB_PID 2>/dev/null || true
