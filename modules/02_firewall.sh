firewall_menu(){
 echo "UFW status:"; ufw status verbose || true
 echo "This helper never resets UFW and never enables it without explicit confirmation."
 read -r -p "SSH port to allow [22]: " sshp; sshp="${sshp:-22}"
 ps_valid_port "$sshp" || { echo "Invalid port"; return; }
 ufw allow "$sshp/tcp" comment 'PteroShield SSH'
 ufw allow 80/tcp comment 'PteroShield HTTP'
 ufw allow 443/tcp comment 'PteroShield HTTPS'
 if ps_confirm "Add common Pterodactyl Wings ports 8080/tcp and 2022/tcp?"; then
  ufw allow 8080/tcp comment 'PteroShield Wings API'
  ufw allow 2022/tcp comment 'PteroShield Wings SFTP'
 fi
 echo "Add any allocation/database/custom ports required by your nodes BEFORE enabling UFW."
 if ps_confirm "Set default incoming policy to deny (does not enable UFW)?"; then ufw default deny incoming; ufw default allow outgoing; fi
 if ps_confirm "Enable UFW now? Confirm you have provider console access and all ports allowed."; then ufw --force enable; fi
 ufw status numbered
}
