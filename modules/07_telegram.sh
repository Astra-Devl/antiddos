tg_load(){ [[ -f /etc/pteroshield/telegram.conf ]] && source /etc/pteroshield/telegram.conf; }
tg_send(){
 tg_load
 [[ -n "${TG_BOT_TOKEN:-}" && -n "${TG_CHAT_ID:-}" ]] || { echo "Telegram not configured"; return 1; }
 curl -fsS --connect-timeout 8 --max-time 15 \
  -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
  --data-urlencode "chat_id=${TG_CHAT_ID}" --data-urlencode "text=$1" >/dev/null
}
telegram_menu(){
 tg_load
 echo "1) Configure bot"
 echo "2) Send test notification"
 echo "0) Back"
 read -r -p "Select: " x
 case "$x" in
  1)
   read -r -s -p "Bot token: " TG_BOT_TOKEN; echo
   read -r -p "Chat ID: " TG_CHAT_ID
   umask 077
   printf 'TG_BOT_TOKEN=%q\nTG_CHAT_ID=%q\n' "$TG_BOT_TOKEN" "$TG_CHAT_ID" > /etc/pteroshield/telegram.conf
   chmod 0600 /etc/pteroshield/telegram.conf
   echo "Saved securely."
   ;;
  2) tg_send "PteroShield: Telegram notification test from $(hostname) at $(date -Is)" && echo "Sent.";;
  0) return;;
  *) echo "Invalid";;
 esac
}
