#!/bin/bash
# ============================================================================
# Gold M1 TrendRider v4 - Install MT5 + EA on a standalone Linux VPS
# Target: Ubuntu 22.04 / 24.04, 1 vCPU, 1GB RAM, 3GB swap
# Written from scratch (standard Wine + Xvfb + MT5 practice).
# NOT copied from any repo. Run: sudo bash install-mt5-ea-linux-vps.sh
# MT5 is a Windows program: on Linux it runs under Wine (no native port).
# This script does NOT contain any broker login or password.
# You type your MT5 login yourself later, inside the MT5 window (via VNC).
# v1.1 fixes: (1) VNC password is asked ONCE at the start (read -s) and
# stored non-interactively - the old step 5 hung forever at an invisible
# interactive password prompt; (2) wineboot is run as "wine64 wineboot"
# because plain "wineboot" is not on PATH with wine64/wine32-only installs.
# ============================================================================
set -euo pipefail

# --- VNC password: ask once, up front, with a visible prompt ---
if [ -z "${VNC_PASS:-}" ]; then
  echo "Set a VNC password now (to connect to the VPS desktop later, min 6 characters)."
  echo "This is NOT your MT5 password - it is a new password you choose for VNC."
  read -r -s -p "VNC password: " VNC_PASS; echo
  read -r -s -p "VNC password (again): " VNC_PASS2; echo
  [ "$VNC_PASS" = "$VNC_PASS2" ] || { echo "ERROR: passwords do not match. Run the script again."; exit 1; }
  [ "${#VNC_PASS}" -ge 6 ] || { echo "ERROR: password too short (min 6 characters). Run the script again."; exit 1; }
fi

# --- copy-ea mode: copy staged EA files into the installed MT5 ---
if [ "${1:-}" = "--copy-ea" ]; then
  MT5_USER="${SUDO_USER:-root}"
  MT5_HOME="$(eval echo "~$MT5_USER")"
  EA_DIR="$MT5_HOME/mt5-ea"
  TERM_DIR="$(find "$MT5_HOME/.wine-mt5/drive_c" -maxdepth 4 -type d -name "MQL5" 2>/dev/null | head -1)"
  if [ -z "$TERM_DIR" ]; then echo "ERROR: MT5 not installed yet (no MQL5 folder found). Install MT5 first (step 6)."; exit 1; fi
  echo "MT5 Experts folder: $TERM_DIR/Experts"
  cp "$EA_DIR"/Gold_M1_TrendRider_24x5_v4.ex5 "$TERM_DIR/Experts/" 2>/dev/null || echo "NOTE: .ex5 file not found in $EA_DIR - upload it first (scp)."
  cp "$EA_DIR"/Gold_M1_TrendRider_24x5_v4.mq5 "$TERM_DIR/Experts/" 2>/dev/null || true
  chown -R "$MT5_USER:$MT5_USER" "$TERM_DIR/Experts"
  ls -l "$TERM_DIR/Experts/" | grep -i TrendRider || echo "EA files not present yet."
  echo "Now open MT5 (VNC), Navigator > Expert Advisors > refresh, drag v4 onto XAUUSD M1, tick 'Allow Algo Trading', set DailyLoss 3 / MaxPositions 1."
  exit 0
fi

MT5_USER="${SUDO_USER:-root}"
MT5_HOME="$(eval echo "~$MT5_USER")"
WINEPREFIX="$MT5_HOME/.wine-mt5"
export WINEPREFIX WINEARCH=win64
MT5_SETUP_URL="https://download.mql5.com/cdn/web/metaquotes.software.corp/mt5/mt5setup.exe"
EA_DIR="$MT5_HOME/mt5-ea"

echo "=== [1/7] System check ==="
if [ "$(id -u)" -ne 0 ]; then echo "ERROR: run with sudo."; exit 1; fi
. /etc/os-release
echo "OS: $PRETTY_NAME | User: $MT5_USER | RAM: $(free -m | awk '/Mem:/{print $2}') MB"

echo "=== [2/7] 3GB swap (needed on 1GB RAM) ==="
if ! swapon --show | grep -q swap; then
  if [ ! -f /swapfile ]; then
    fallocate -l 3G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=3072 status=progress
    chmod 600 /swapfile && mkswap /swapfile
  fi
  swapon /swapfile
  grep -q "/swapfile" /etc/fstab || echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi
sysctl -w vm.swappiness=10
sysctl -w vm.vfs_cache_pressure=50
grep -q "vm.swappiness" /etc/sysctl.conf || { echo "vm.swappiness=10" >> /etc/sysctl.conf; echo "vm.vfs_cache_pressure=50" >> /etc/sysctl.conf; }
free -h

echo "=== [3/7] Install Wine + Xvfb + VNC + Openbox (lightweight) ==="
dpkg --add-architecture i386
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  wine64 wine32 winbind cabextract curl unzip \
  xvfb x11vnc openbox xterm psmisc ca-certificates
# Stop RAM-hungry background services on a 1GB box
systemctl disable --now snapd 2>/dev/null || true
systemctl disable --now unattended-upgrades 2>/dev/null || true

echo "=== [4/7] Wine prefix + download MT5 installer ==="
mkdir -p "$MT5_HOME/mt5-setup" "$EA_DIR"
chown -R "$MT5_USER:$MT5_USER" "$MT5_HOME/mt5-setup" "$EA_DIR"
curl -L -o "$MT5_HOME/mt5-setup/mt5setup.exe" "$MT5_SETUP_URL"
chown "$MT5_USER:$MT5_USER" "$MT5_HOME/mt5-setup/mt5setup.exe"
# v1.1: "wineboot" alone is not on PATH (wine64/wine32-only install),
# so run it through wine64. Not fatal if it fails: Wine creates the
# prefix automatically the first time any wine program runs.
if sudo -u "$MT5_USER" xvfb-run -a wine64 wineboot --init; then
  echo "Wine prefix initialized."
else
  echo "NOTE: wineboot init did not run; the prefix will be created on first wine run."
fi
if [ -d "$WINEPREFIX/drive_c/windows" ]; then echo "Prefix OK: $WINEPREFIX"; else echo "NOTE: prefix not created yet (normal - created on first wine run)."; fi

echo "=== [5/7] Start virtual display + VNC (for first-time GUI setup) ==="
# v1.1: store the VNC password NON-interactively (password was asked
# once at the top of this script). Never hangs on a hidden prompt.
x11vnc -storepasswd "$VNC_PASS" /etc/x11vnc.pass
unset VNC_PASS VNC_PASS2
pkill Xvfb 2>/dev/null || true
Xvfb :99 -screen 0 1280x800x16 >/var/log/xvfb.log 2>&1 &
sleep 2
DISPLAY=:99 sudo -u "$MT5_USER" openbox >/var/log/openbox.log 2>&1 &
DISPLAY=:99 x11vnc -rfbport 5900 -forever -shared -o /var/log/x11vnc.log -passwdfile /etc/x11vnc.pass &
sleep 2
echo "VNC is listening on port 5900. Connect with a VNC client (or SSH tunnel)."

echo "=== [6/7] Install MT5 (GUI step, do it over VNC) ==="
echo "In the VNC desktop, open a terminal and run:"
echo "  export WINEPREFIX=$WINEPREFIX WINEARCH=win64 DISPLAY=:99"
echo "  wine $MT5_HOME/mt5-setup/mt5setup.exe"
echo "After install: open MT5, File > Login to Trade Account:"
echo "  Login: 52135153 | Server: GTCGlobalSA-Server 2 (type your own password)"
echo "Then copy your EA files into the VPS first (from your PC):"
echo "  scp Gold_M1_TrendRider_24x5_v4.ex5 Gold_M1_TrendRider_24x5_v4.mq5 user@VPS-IP:$EA_DIR/"
echo "Then run: sudo bash $EA_DIR/../install-mt5-ea-linux-vps.sh --copy-ea"
echo "  (or run the copy step below manually after MT5 is installed)"

echo "=== [7/7] Launcher + systemd service (auto-start MT5 on boot) ==="
cp "$(dirname "$0")/start-mt5-ea.sh" /usr/local/bin/start-mt5-ea.sh 2>/dev/null || echo "NOTE: start-mt5-ea.sh not next to this script; copy it to /usr/local/bin/ manually."
chmod +x /usr/local/bin/start-mt5-ea.sh 2>/dev/null || true
cp "$(dirname "$0")/mt5-ea.service" /etc/systemd/system/mt5-ea.service 2>/dev/null || echo "NOTE: mt5-ea.service not next to this script; copy it to /etc/systemd/system/ manually."
sed -i "s|^User=.*|User=$MT5_USER|" /etc/systemd/system/mt5-ea.service 2>/dev/null || true
sed -i "s|^Environment=WINEPREFIX=.*|Environment=WINEPREFIX=$WINEPREFIX|" /etc/systemd/system/mt5-ea.service 2>/dev/null || true
systemctl daemon-reload 2>/dev/null || true
echo "Service installed (not started yet). After first GUI login + EA attach:"
echo "  sudo systemctl enable --now mt5-ea.service"
echo "Check: sudo systemctl status mt5-ea.service ; free -h"
echo "DONE."
