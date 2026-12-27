#!/bin/bash
set -Eeuo pipefail

# TOM_TUNNEL SSH WebSocket bridge
# Nginx owns public ports 80/443 and forwards SSH WebSocket traffic to 127.0.0.1:700.
# This bridge therefore listens only on 700 and forwards to Dropbear on 109.

PROXY_JS="/usr/local/sbin/proxy3.js"
SERVICE_FILE="/etc/systemd/system/tom-sshws-bridge.service"
RAW_BASE="https://raw.githubusercontent.com/DIGITALTOMACADEMI-HUB/TOM_TUNNEL/main"

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Run this script as root."
    exit 1
fi

command -v apt-get >/dev/null 2>&1 || { echo "[ERROR] apt-get not found."; exit 1; }

if ! command -v node >/dev/null 2>&1; then
    echo "[INFO] Installing Node.js..."
    apt-get update -y
    apt-get install -y nodejs
fi

mkdir -p /usr/local/sbin
if [[ ! -s "$PROXY_JS" ]]; then
    echo "[INFO] Installing SSH WebSocket bridge..."
    wget -qO "$PROXY_JS" "$RAW_BASE/module/proxy3.js"
fi
chmod 755 "$PROXY_JS"

# Remove the old detached processes. They included a listener on port 80,
# which conflicts with Nginx; Nginx is the public HTTP/HTTPS frontend.
tmux kill-session -t sshws >/dev/null 2>&1 || true
tmux kill-session -t sshwsssl >/dev/null 2>&1 || true

cat > "$SERVICE_FILE" <<'UNIT'
[Unit]
Description=TOM_TUNNEL SSH WebSocket bridge (Nginx to Dropbear)
Wants=network-online.target
After=network-online.target dropbear.service
Requires=dropbear.service
StartLimitIntervalSec=0

[Service]
Type=simple
User=root
WorkingDirectory=/usr/local/sbin
ExecStartPre=/usr/bin/test -s /usr/local/sbin/proxy3.js
ExecStart=/usr/bin/node /usr/local/sbin/proxy3.js -dhost 127.0.0.1 -dport 109 -mport 700
Restart=always
RestartSec=3
KillSignal=SIGTERM
TimeoutStopSec=10
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable tom-sshws-bridge.service
systemctl restart tom-sshws-bridge.service

if ! systemctl is-active --quiet tom-sshws-bridge.service; then
    echo "[ERROR] SSH WebSocket bridge did not start. Recent logs:"
    journalctl -u tom-sshws-bridge.service -n 40 --no-pager || true
    exit 1
fi

echo "[OK] SSH WebSocket bridge is active on 127.0.0.1:700 -> 127.0.0.1:109."
echo "[INFO] Nginx continues to handle public ports 80/443."
