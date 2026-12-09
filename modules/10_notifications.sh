# Notification wrapper can be used by future event hooks.
ps_notify(){
 local msg="$1"
 ps_log "$msg"
 if [[ -f /etc/pteroshield/telegram.conf ]]; then
  source /etc/pteroshield/telegram.conf
  if [[ -n "${TG_BOT_TOKEN:-}" && -n "${TG_CHAT_ID:-}" ]]; then
   curl -fsS --connect-timeout 5 --max-time 10 \
    -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TG_CHAT_ID}" --data-urlencode "text=PteroShield: $msg" >/dev/null || true
  fi
 fi
}
