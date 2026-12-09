backup_config(){
 local dest="/var/backups/pteroshield/pteroshield-$(date +%Y%m%d-%H%M%S).tar.gz"
 tar -czf "$dest" -C / etc/pteroshield etc/fail2ban/jail.d/pteroshield.local etc/sysctl.d/99-pteroshield.conf etc/nginx/conf.d/00-pteroshield-zones.conf etc/nginx/snippets/pteroshield-limits.conf 2>/dev/null || true
 chmod 0600 "$dest"
 echo "Backup created: $dest"
}
restore_config(){
 local f
 read -r -p "Full backup path: " f
 [[ -f "$f" ]] || { echo "File not found"; return; }
 if ps_confirm "Restore files from $f? This may overwrite matching PteroShield files."; then
  tar -xzf "$f" -C /
  systemctl daemon-reload
  systemctl restart fail2ban 2>/dev/null || true
  nginx -t && systemctl reload nginx 2>/dev/null || true
  echo "Restore complete; review services and firewall manually."
 fi
}
uninstall_menu(){
 echo "Uninstall removes PteroShield-owned app files and timer/service only."
 echo "It will NOT reset UFW, remove packages, or delete logs/backups."
 if ps_confirm "Proceed with uninstall?"; then
  systemctl disable --now pteroshield-monitor.timer 2>/dev/null || true
  rm -f /etc/systemd/system/pteroshield-monitor.timer /etc/systemd/system/pteroshield-monitor.service
  systemctl daemon-reload
  rm -f /usr/local/sbin/pteroshield
  rm -rf /opt/pteroshield
  echo "Removed application and systemd units. Config, logs and backups retained at /etc/pteroshield, /var/log/pteroshield, /var/backups/pteroshield."
 fi
}
