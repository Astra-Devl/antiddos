scanner_menu(){
 echo "On-demand scanners (findings are advisory; no automatic deletion)."
 echo "1) ClamAV scan"
 echo "2) Rootkit checks"
 echo "0) Back"
 read -r -p "Select: " x
 case "$x" in
  1)
   apt-get install -y clamav clamav-daemon
   systemctl stop clamav-freshclam 2>/dev/null || true
   freshclam || true
   read -r -p "Directory to scan [/var/www]: " d; d="${d:-/var/www}"
   [[ -d "$d" ]] && clamscan -r -i --log=/var/log/pteroshield/clamav.log "$d" || echo "Directory not found"
   ;;
  2)
   apt-get install -y chkrootkit rkhunter
   chkrootkit | tee /var/log/pteroshield/chkrootkit.log || true
   rkhunter --check --sk --rwo | tee /var/log/pteroshield/rkhunter.log || true
   ;;
  0) return;;
  *) echo "Invalid";;
 esac
}
