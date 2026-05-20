#!/usr/bin/env bash
set -euo pipefail

echo "[1/9] Checking root..."
if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root: sudo $0"
  exit 1
fi

SCRIPT_PATH="$(readlink -f "$0")"

echo "[2/9] Waiting for cloud-init to finish..."
if command -v cloud-init >/dev/null 2>&1; then
  cloud-init status --wait || true
fi

echo "[3/9] Cleaning cloud-init state..."
if command -v cloud-init >/dev/null 2>&1; then
  cloud-init clean --logs --machine-id
fi

echo "[4/9] Removing SSH host keys..."
rm -f /etc/ssh/ssh_host_*

echo "[5/9] Cleaning machine-id..."
truncate -s 0 /etc/machine-id

if [[ -e /var/lib/dbus/machine-id || -L /var/lib/dbus/machine-id ]]; then
  rm -f /var/lib/dbus/machine-id
fi

ln -sf /etc/machine-id /var/lib/dbus/machine-id

echo "[6/9] Cleaning temporary files, caches, and logs..."
apt-get clean || true
rm -rf /var/lib/apt/lists/*
rm -rf /tmp/*
rm -rf /var/tmp/*

find /var/log -type f -exec truncate -s 0 {} \; 2>/dev/null || true
rm -rf /var/log/journal/* 2>/dev/null || true

echo "[7/9] Removing shell history..."
rm -f /root/.bash_history
rm -f /home/*/.bash_history 2>/dev/null || true
unset HISTFILE || true

echo "[8/9] Removing baked SSH authorized_keys..."
rm -f /root/.ssh/authorized_keys 2>/dev/null || true
rm -f /home/*/.ssh/authorized_keys 2>/dev/null || true

echo "[9/9] Removing this script before shutdown..."
rm -f "$SCRIPT_PATH"

echo
echo "Template cleanup complete."
echo "The VM will power off now."
echo "Do NOT boot this VM again before converting it to a Proxmox template."
echo

sync
systemctl poweroff