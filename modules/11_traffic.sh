traffic_menu(){
 echo "=== Website / VPS traffic monitoring ==="
 echo "This reads local interface counters and Nginx access logs."
 echo "It does not inspect encrypted payloads or guarantee DDoS prevention."
 echo
 echo "1) One-time traffic report"
 echo "2) Live traffic monitor (refresh 2 seconds; Ctrl+C to stop)"
 echo "3) Top client IPs in recent Nginx access logs"
 echo "4) Configure alert thresholds"
 echo "0) Back"
 read -r -p "Select: " choice
 case "$choice" in
  1) traffic_report;;
  2) traffic_live;;
  3) traffic_top_ips;;
  4) traffic_thresholds;;
  0) return;;
  *) echo "Invalid option";;
 esac
}

traffic_iface(){
 ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}'
}

traffic_counters(){
 local iface="$1"
 awk -v i="$iface" '$1==i":" {print $2, $10}' /proc/net/dev
}

traffic_logs(){
 local files=()
 [[ -f /var/log/nginx/access.log ]] && files+=(/var/log/nginx/access.log)
 [[ -d /var/log/nginx ]] && while IFS= read -r f; do files+=("$f"); done < <(find /var/log/nginx -maxdepth 1 -type f -name '*access*.log' ! -name '*.gz' 2>/dev/null)
 printf '%s\n' "${files[@]}" | awk 'NF && !seen[$0]++'
}

traffic_report(){
 local iface rx tx conns logs
 iface="$(traffic_iface)"
 echo "Timestamp: $(date -Is)"
 echo "Interface: ${iface:-unknown}"
 if [[ -n "$iface" ]]; then
  read -r rx tx < <(traffic_counters "$iface")
  echo "Received bytes: ${rx:-0}"
  echo "Transmitted bytes: ${tx:-0}"
 fi
 conns="$(ss -Htn state established 2>/dev/null | wc -l)"
 echo "Established TCP connections: $conns"
 echo
 echo "Nginx access log files:"
 logs="$(traffic_logs)"
 if [[ -n "$logs" ]]; then printf '%s\n' "$logs"; else echo "No standard Nginx access logs found."; fi
 echo
 echo "Recent HTTP status distribution (last 1000 lines):"
 if [[ -n "$logs" ]]; then
  while IFS= read -r f; do
   [[ -f "$f" ]] && tail -n 1000 "$f"
  done <<< "$logs" | awk '
   { for(i=1;i<=NF;i++) if($i ~ /^[1-5][0-9][0-9]$/) {s=$i; c[s]++; break} }
   END {for(s in c) print s,c[s]}' | sort
 fi
 echo
 echo "Top source IPs (recent logs):"
 traffic_top_ips
}

traffic_top_ips(){
 local logs
 logs="$(traffic_logs)"
 if [[ -z "$logs" ]]; then echo "No Nginx access logs found."; return; fi
 while IFS= read -r f; do
  [[ -f "$f" ]] && tail -n 2000 "$f"
 done <<< "$logs" | awk '{print $1}' | sort | uniq -c | sort -nr | head -20
}

traffic_live(){
 local iface prev_rx prev_tx rx tx now_rx now_tx down up conns logs reqrate
 iface="$(traffic_iface)"
 [[ -n "$iface" ]] || { echo "Cannot detect default network interface."; return; }
 read -r prev_rx prev_tx < <(traffic_counters "$iface")
 while true; do
  sleep 2
  read -r rx tx < <(traffic_counters "$iface")
  down=$(( (rx-prev_rx)/2 )); up=$(( (tx-prev_tx)/2 ))
  (( down < 0 )) && down=0
  (( up < 0 )) && up=0
  prev_rx="$rx"; prev_tx="$tx"
  conns="$(ss -Htn state established 2>/dev/null | wc -l)"
  logs="$(traffic_logs)"
  reqrate="n/a"
  if [[ -n "$logs" ]]; then
   reqrate="$(while IFS= read -r f; do [[ -f "$f" ]] && tail -n 200 "$f"; done <<< "$logs" | awk -v t="$(date '+%d/%b/%Y:%H:%M')" 'index($0,t){n++} END{print n+0}')"
  fi
  clear || true
  echo "PteroShield | Live traffic monitor | $(date '+%F %T')"
  echo "Interface: $iface"
  printf "Inbound:  %s\n" "$(numfmt --to=iec "$down")B/s"
  printf "Outbound: %s\n" "$(numfmt --to=iec "$up")B/s"
  echo "Established TCP: $conns"
  echo "Recent matching-minute Nginx log entries (rough request indicator): $reqrate"
  echo
  echo "Top current established peer endpoints:"
  ss -Htn state established | awk '{print $5}' | sort | uniq -c | sort -nr | head -10
  echo
  echo "Press Ctrl+C to stop."
 done
}

traffic_thresholds(){
 local conf=/etc/pteroshield/traffic.conf
 [[ -f "$conf" ]] && source "$conf"
 echo "Current alert thresholds:"
 echo "RX bytes/sec: ${TRAFFIC_RX_BPS:-50000000}"
 echo "TX bytes/sec: ${TRAFFIC_TX_BPS:-50000000}"
 echo "Established TCP: ${TRAFFIC_TCP_MAX:-2000}"
 echo "Nginx requests/min per IP: ${TRAFFIC_IP_RPM:-600}"
 read -r -p "Inbound bytes/sec threshold [${TRAFFIC_RX_BPS:-50000000}]: " v; TRAFFIC_RX_BPS="${v:-${TRAFFIC_RX_BPS:-50000000}}"
 read -r -p "Outbound bytes/sec threshold [${TRAFFIC_TX_BPS:-50000000}]: " v; TRAFFIC_TX_BPS="${v:-${TRAFFIC_TX_BPS:-50000000}}"
 read -r -p "Established TCP threshold [${TRAFFIC_TCP_MAX:-2000}]: " v; TRAFFIC_TCP_MAX="${v:-${TRAFFIC_TCP_MAX:-2000}}"
 read -r -p "Requests/min/IP threshold [${TRAFFIC_IP_RPM:-600}]: " v; TRAFFIC_IP_RPM="${v:-${TRAFFIC_IP_RPM:-600}}"
 for n in "$TRAFFIC_RX_BPS" "$TRAFFIC_TX_BPS" "$TRAFFIC_TCP_MAX" "$TRAFFIC_IP_RPM"; do [[ "$n" =~ ^[0-9]+$ ]] || { echo "Thresholds must be integers."; return; }; done
 umask 077
 printf 'TRAFFIC_RX_BPS=%q\nTRAFFIC_TX_BPS=%q\nTRAFFIC_TCP_MAX=%q\nTRAFFIC_IP_RPM=%q\n' \
  "$TRAFFIC_RX_BPS" "$TRAFFIC_TX_BPS" "$TRAFFIC_TCP_MAX" "$TRAFFIC_IP_RPM" > "$conf"
 chmod 0600 "$conf"
 echo "Thresholds saved. Traffic monitor timer reads them on its next run."
}
