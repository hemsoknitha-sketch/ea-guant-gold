#!/bin/bash
# ============================================================================
# Optimize a 1GB RAM Linux VPS for MT5 EA (Wine + Xvfb)
# Written from scratch. Run: sudo bash optimize-vps-1gb.sh
# - 3GB swap file (MT5 under Wine needs RAM headroom; swap is slow disk,
#   so this prevents OOM kills but does NOT make the VPS fast)
# - Low swappiness (prefer RAM, use swap only when needed)
# - Small journald logs, no snap / no unattended-upgrades (RAM + CPU spikes)
# ============================================================================
set -euo pipefail
if [ "$(id -u)" -ne 0 ]; then echo "ERROR: run with sudo."; exit 1; fi

echo "== Before =="; free -h; df -h / | tail -1

echo "== 3GB swap =="
if swapon --show | grep -q swap; then
  echo "Swap already active:"; swapon --show
else
  if [ ! -f /swapfile ]; then
    fallocate -l 3G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=3072 status=progress
    chmod 600 /swapfile && mkswap /swapfile
  fi
  swapon /swapfile
  grep -q "/swapfile" /etc/fstab || echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi

echo "== Kernel memory tuning =="
sysctl -w vm.swappiness=10
sysctl -w vm.vfs_cache_pressure=50
grep -q "vm.swappiness" /etc/sysctl.conf || { echo "vm.swappiness=10" >> /etc/sysctl.conf; echo "vm.vfs_cache_pressure=50" >> /etc/sysctl.conf; }

echo "== Trim background RAM use =="
systemctl disable --now snapd 2>/dev/null || true
systemctl disable --now unattended-upgrades 2>/dev/null || true
mkdir -p /etc/systemd/journald.conf.d
printf '[Journal]\nSystemMaxUse=100M\nRuntimeMaxUse=50M\n' > /etc/systemd/journald.conf.d/mt5-ea.conf
systemctl restart systemd-journald 2>/dev/null || true

echo "== After =="; free -h
echo "OK. Keep only ONE MT5 instance and ONE chart (XAUUSD M1) on this VPS."
echo "In MT5: Tools > Options > Charts > Max bars in chart: 5000, uncheck News."
