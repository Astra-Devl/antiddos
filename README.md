# PteroShield Full Protection

**Developed by AstraCodeX**

Modular defensive security toolkit for Ubuntu and Debian servers hosting Pterodactyl Panel.

## Included
- Interactive CLI and unattended-safe installer
- UFW firewall helper (does not enable/reset firewall without confirmation)
- SSH/F​​ail2ban hardening
- CrowdSec installation helper (optional; does not overwrite existing bouncer setup)
- Nginx security audit and optional rate-limit snippet (manual include)
- Cloudflare API token/Zone configuration, connection test, list/block/unblock IP
- Telegram + terminal notifications
- Host security audit, process/connection snapshots, logs
- Configuration backup/restore and cautious uninstall
- systemd oneshot monitor + timer (5-minute snapshots; threshold alerts for load, memory, disk, established TCP connections, and inbound/outbound interface throughput with a 30-minute cooldown)
- Website traffic report from local Nginx access logs: HTTP status distribution and top client IPs
- Live network throughput display (RX/TX bytes per second) and current established peer endpoints
- Configurable traffic thresholds in `/etc/pteroshield/traffic.conf`

## Supported
Ubuntu and Debian (systemd, apt). Intended for a dedicated VPS or host running Pterodactyl Panel/Wings. Review firewall ports before applying changes.

## Install
```bash
unzip pteroshield.zip
cd PteroShield
sudo bash install.sh
```

After installation:
```bash
sudo pteroshield
```

## Cloudflare setup
Create a **Custom API Token** scoped to the zone(s) you intend to manage:
- Zone / Zone / Read
- Zone / Firewall Services / Edit (for IP access rules)
Use the smallest possible zone scope. Do not use the Global API Key.
In PteroShield choose `Cloudflare settings`, enter the token, Zone ID, and optional domain.
The token is stored in `/etc/pteroshield/cloudflare.conf` with mode 0600.
Do not paste tokens into chat or shell command arguments.

Cloudflare IP blocking is zone-scoped and affects traffic proxied through Cloudflare. It does not protect exposed origin ports, Wings SFTP, game allocations, SSH, or non-proxied DNS records.

## Telegram setup
Create a Telegram bot with BotFather, obtain the chat ID, and enter both values using the CLI. Credentials are stored in `/etc/pteroshield/telegram.conf` (0600). Treat them as secrets.

## Important safety notes
- No script can make a VPS immune to DDoS. Volumetric attacks must be mitigated upstream by the hosting provider/CDN.
- Do not expose the origin IP. Restrict web origin access to Cloudflare IP ranges only after validating all domains, DNS records, IPv6 behavior, health checks, and any non-Cloudflare clients.
- The installer does not reset UFW, change SSH ports, rewrite Pterodactyl configs, or automatically close ports.
- Before enabling UFW, allow SSH, Panel HTTP/HTTPS, Wings API/SFTP, allocations, databases, monitoring, and any custom services actually in use.
- Nginx rate-limit snippet is created but NOT automatically included in the Panel vhost. Configure trusted real client IPs first; otherwise all Cloudflare users may appear to share proxy IPs.
- CrowdSec is optional. The script installs the engine only; a firewall bouncer and parser/scenario configuration must be deliberately selected and validated before enforcement.
- Malware/rootkit scanners are on-demand. Scanner findings require human review; do not auto-delete files.
- Run on a test VPS first. Keep provider console access available before firewall changes.

## Uninstall
Use CLI > Uninstall. It removes PteroShield-owned files and systemd units. It does not disable/reset UFW, remove packages, delete user logs/backups, or revert unrelated server settings. Restore backups manually if needed.


## Website traffic monitoring
From the CLI choose **10) Website traffic monitor**:
- One-time report: interface counters, TCP connections, Nginx status distribution and top logged client IPs.
- Live monitor: RX/TX throughput, established connections and recent Nginx log activity.
- Top client IPs: recent requests in local Nginx access logs.
- Threshold settings: inbound/outbound bytes/sec and TCP connection count.

The periodic systemd monitor samples interface byte counters every five minutes and sends Telegram/terminal log alerts when configured thresholds are crossed. This is anomaly indication, not packet inspection or guaranteed attack detection. Request-rate analytics depend on standard Nginx access logs; custom log formats/paths may need adaptation. If Cloudflare proxy is used, configure trusted real-IP restoration before trusting client IPs in Nginx logs. Avoid automatic IP blocking based solely on request counts because shared NATs, crawlers, and proxies can cause false positives.

## GitHub publishing
Create a repository, then from the extracted project directory:
```bash
git init
git add .
git commit -m "Initial PteroShield release"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/PteroShield.git
git push -u origin main
```
Do not commit real API tokens, Telegram bot tokens, private keys, backups, logs, or server-specific configuration.
