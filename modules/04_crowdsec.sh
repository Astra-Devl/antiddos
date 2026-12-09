crowdsec_menu(){
 if ! command -v cscli >/dev/null 2>&1; then
  echo "CrowdSec is not installed."
  if ps_confirm "Install CrowdSec engine from the official package repository?"; then
   echo "Official install instructions can change. See https://docs.crowdsec.net/u/getting_started/installation/"
   echo "This helper does not add third-party repository keys automatically."
   if command -v snap >/dev/null 2>&1; then echo "Use the official apt repository instructions for your distribution."; fi
  fi
 else
  systemctl status crowdsec --no-pager || true
  cscli metrics 2>/dev/null || true
  cscli decisions list 2>/dev/null || true
  echo "Enforcement requires a compatible firewall bouncer; verify configuration before enabling."
 fi
}
