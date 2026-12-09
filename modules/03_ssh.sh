ssh_menu(){
 echo "Fail2ban status:"; fail2ban-client status 2>/dev/null || true
 if ps_confirm "Install/enable Fail2ban SSH jail with conservative defaults?"; then
  apt-get install -y fail2ban
  install -d -m 0755 /etc/fail2ban/jail.d
  [[ -f /etc/fail2ban/jail.d/pteroshield.local ]] || cat > /etc/fail2ban/jail.d/pteroshield.local <<'EOF'
[sshd]
enabled = true
backend = systemd
findtime = 10m
maxretry = 5
bantime = 1h
EOF
  systemctl enable --now fail2ban
  systemctl restart fail2ban
 fi
 echo "SSH daemon effective settings:"
 sshd -T 2>/dev/null | grep -E '^(port|permitrootlogin|passwordauthentication|maxauthtries) ' || true
 echo "For stronger SSH security, add a tested public key first. Do not disable password auth or root login blindly; retain console access."
}
