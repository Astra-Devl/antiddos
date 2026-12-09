cf_load(){
 [[ -f /etc/pteroshield/cloudflare.conf ]] && source /etc/pteroshield/cloudflare.conf
}
cf_save(){
 umask 077
 cat > /etc/pteroshield/cloudflare.conf <<EOF
CF_API_TOKEN=$(printf '%q' "$CF_API_TOKEN")
CF_ZONE_ID=$(printf '%q' "$CF_ZONE_ID")
CF_DOMAIN=$(printf '%q' "$CF_DOMAIN")
EOF
 chmod 0600 /etc/pteroshield/cloudflare.conf
}
cf_request(){
 local method="$1" endpoint="$2" data="${3:-}"
 [[ -n "${CF_API_TOKEN:-}" ]] || { echo "API token missing"; return 1; }
 local args=(-sS --connect-timeout 10 --max-time 30 -X "$method"
  -H "Authorization: Bearer $CF_API_TOKEN" -H "Content-Type: application/json")
 [[ -n "$data" ]] && args+=(--data "$data")
 curl "${args[@]}" "https://api.cloudflare.com/client/v4${endpoint}"
}
cloudflare_menu(){
 cf_load
 echo "Cloudflare zone: ${CF_DOMAIN:-not set} / ${CF_ZONE_ID:-not set}"
 echo "1) Configure token and Zone ID"
 echo "2) Test API connection"
 echo "3) List PteroShield-created IP access rules"
 echo "4) Block IP"
 echo "5) Unblock rule by ID"
 echo "0) Back"
 read -r -p "Select: " x
 case "$x" in
  1)
   read -r -s -p "Cloudflare API Token: " CF_API_TOKEN; echo
   read -r -p "Zone ID: " CF_ZONE_ID
   read -r -p "Domain label (optional): " CF_DOMAIN
   [[ "$CF_ZONE_ID" =~ ^[a-fA-F0-9]{32}$ ]] || { echo "Zone ID format invalid"; return; }
   cf_save; echo "Saved securely (0600)."
   ;;
  2)
   cf_load
   local r; r="$(cf_request GET "/zones/$CF_ZONE_ID")" || return
   echo "$r" | jq '{success, errors, zone: .result.name}'
   ;;
  3)
   cf_load
   cf_request GET "/zones/$CF_ZONE_ID/firewall/access_rules/rules?per_page=50&configuration.target=ip" |
    jq '{success, errors, result: [.result[]? | {id, mode, configuration, notes, created_on}]}'
   ;;
  4)
   cf_load
   local ip note payload response
   read -r -p "IPv4/IPv6 address or CIDR to block: " ip
   python3 - "$ip" <<'PY' || { echo "Invalid IP/CIDR"; return; }
import ipaddress,sys
ipaddress.ip_network(sys.argv[1], strict=False)
PY
   read -r -p "Reason/notes: " note
   payload="$(jq -n --arg ip "$ip" --arg note "PteroShield: $note" '{mode:"block",configuration:{target:"ip",value:$ip},notes:$note}')"
   response="$(cf_request POST "/zones/$CF_ZONE_ID/firewall/access_rules/rules" "$payload")"
   echo "$response" | jq '{success, errors, result: {id:.result.id, mode:.result.mode, configuration:.result.configuration}}'
   ;;
  5)
   cf_load
   local id; read -r -p "Cloudflare rule ID: " id
   [[ "$id" =~ ^[a-fA-F0-9-]{16,64}$ ]] || { echo "Invalid rule ID"; return; }
   if ps_confirm "Delete Cloudflare access rule $id?"; then
    cf_request DELETE "/zones/$CF_ZONE_ID/firewall/access_rules/rules/$id" | jq '{success, errors}'
   fi
   ;;
  0) return;;
  *) echo "Invalid";;
 esac
}
