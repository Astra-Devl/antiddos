audit_all(){
 echo "=== OS ==="; cat /etc/os-release | grep -E '^(PRETTY_NAME|VERSION)=' || true
 echo; echo "=== Uptime / load ==="; uptime || true
 echo; echo "=== Disk ==="; df -hT
 echo; echo "=== Memory ==="; free -h
 echo; echo "=== Services ==="
 for s in nginx pteroq wings fail2ban ufw crowdsec; do printf '%-12s ' "$s"; systemctl is-active "$s" 2>/dev/null || true; done
 echo; echo "=== Firewall ==="; ufw status verbose 2>/dev/null || true
 echo; echo "=== Listening ports ==="; ss -lntup
 echo; echo "=== Recent auth failures ==="
 if [[ -f /var/log/auth.log ]]; then grep -iE 'failed password|invalid user|authentication failure' /var/log/auth.log | tail -n 15 || true
 elif command -v journalctl >/dev/null; then journalctl -u ssh -u sshd --since '24 hours ago' --no-pager | grep -iE 'failed|invalid' | tail -n 15 || true; fi
}
monitor_snapshot(){
 local load1 mem_pct disk_pct tcp_count msg state_file now last iface rx tx prev_file prev_rx prev_tx elapsed rxrate txrate
 load1="$(awk '{print $1}' /proc/loadavg)"
 mem_pct="$(free | awk '/Mem:/ {if ($2>0) printf "%.0f", ($3/$2)*100; else print 0}')"
 disk_pct="$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')"
 tcp_count="$(ss -Htn state established 2>/dev/null | wc -l)"
 iface="$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')"
 rxrate=0; txrate=0
 if [[ -n "$iface" ]]; then
  read -r rx tx < <(awk -v i="$iface" '$1==i":" {print $2, $10}' /proc/net/dev)
  prev_file="/var/lib/pteroshield/net-${iface}.state"
  install -d -m 0700 /var/lib/pteroshield
  now="$(date +%s)"
  if [[ -r "$prev_file" ]]; then
   read -r prev_rx prev_tx last < "$prev_file" || true
   elapsed=$((now-${last:-now}))
   if (( elapsed > 0 && rx >= ${prev_rx:-0} && tx >= ${prev_tx:-0} )); then
    rxrate=$(( (rx-prev_rx)/elapsed ))
    txrate=$(( (tx-prev_tx)/elapsed ))
   fi
  fi
  printf '%s %s %s\n' "$rx" "$tx" "$now" > "$prev_file"
 fi
 {
  echo "===== $(date -Is) ====="
  uptime
  free -h
  df -h /
  echo "memory_used_pct=$mem_pct disk_used_pct=$disk_pct established_tcp=$tcp_count interface=$iface rx_bytes_sec=$rxrate tx_bytes_sec=$txrate"
  echo "-- top remote endpoints --"
  ss -Htn state established | awk '{print $5}' | sort | uniq -c | sort -nr | head -10
 } >> /var/log/pteroshield/monitor.log 2>&1

 local traffic_conf=/etc/pteroshield/traffic.conf
 [[ -f "$traffic_conf" ]] && source "$traffic_conf"
 local rx_limit="${TRAFFIC_RX_BPS:-50000000}" tx_limit="${TRAFFIC_TX_BPS:-50000000}" tcp_limit="${TRAFFIC_TCP_MAX:-2000}"
 msg=""
 awk -v n="$load1" 'BEGIN{exit !(n>=8)}' && msg+="High 1-minute load: $load1. "
 (( mem_pct >= 92 )) && msg+="Memory usage high: ${mem_pct}%. "
 (( disk_pct >= 90 )) && msg+="Root filesystem usage high: ${disk_pct}%. "
 (( tcp_count >= tcp_limit )) && msg+="Established TCP connections high: $tcp_count. "
 (( rxrate >= rx_limit )) && msg+="Inbound network throughput high: ${rxrate} bytes/sec. "
 (( txrate >= tx_limit )) && msg+="Outbound network throughput high: ${txrate} bytes/sec. "
 if [[ -n "$msg" ]]; then
  state_file=/var/lib/pteroshield/last-alert
  install -d -m 0700 /var/lib/pteroshield
  now="$(date +%s)"
  last="$(cat "$state_file" 2>/dev/null || echo 0)"
  if (( now - last >= 1800 )); then
   echo "$now" > "$state_file"
   ps_notify "Server/traffic warning on $(hostname): $msg"
  fi
 fi
}
