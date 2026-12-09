#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root: sudo bash install.sh"; exit 1; }
BASE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
. /etc/os-release
case "${ID:-}" in ubuntu|debian) ;; *) echo "Supported OS: Ubuntu/Debian"; exit 1;; esac
command -v systemctl >/dev/null || { echo "systemd is required"; exit 1; }
apt-get update
apt-get install -y bash curl ca-certificates jq ufw fail2ban nginx iproute2 procps util-linux python3
install -d -m 0750 /opt/pteroshield /etc/pteroshield /var/log/pteroshield /var/backups/pteroshield
cp -a "$BASE/." /opt/pteroshield/
install -m 0755 /opt/pteroshield/bin/pteroshield /usr/local/sbin/pteroshield
chmod 0755 /opt/pteroshield/modules/*.sh
chmod 0600 /opt/pteroshield/config/*.example 2>/dev/null || true
for f in cloudflare telegram settings traffic; do
  [[ -e "/etc/pteroshield/$f.conf" ]] || install -m 0600 "/opt/pteroshield/config/$f.conf.example" "/etc/pteroshield/$f.conf"
done
cat > /etc/systemd/system/pteroshield-monitor.service <<'UNIT'
[Unit]
Description=PteroShield lightweight security snapshot
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/pteroshield --monitor
User=root
UMask=0077
UNIT
cat > /etc/systemd/system/pteroshield-monitor.timer <<'UNIT'
[Unit]
Description=Run PteroShield monitor periodically

[Timer]
OnBootSec=3min
OnUnitActiveSec=5min
Persistent=true

[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now pteroshield-monitor.timer
echo "PteroShield installed. Run: sudo pteroshield"
