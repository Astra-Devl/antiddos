# Shared helpers
ps_log(){ printf '[%s] %s\n' "$(date '+%F %T')" "$*" | tee -a /var/log/pteroshield/pteroshield.log; }
ps_confirm(){ local a; read -r -p "$1 [y/N]: " a; [[ "$a" == "y" || "$a" == "Y" ]]; }
ps_valid_port(){ [[ "$1" =~ ^[0-9]{1,5}$ ]] && ((10#$1 >= 1 && 10#$1 <= 65535)); }
ps_secure_file(){ chmod 0600 "$1"; }
