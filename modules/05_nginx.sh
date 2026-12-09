nginx_menu(){
 local zone=/etc/nginx/conf.d/00-pteroshield-zones.conf
 local snippet=/etc/nginx/snippets/pteroshield-limits.conf
 echo "Nginx test:"; nginx -t 2>&1 || true
 if ps_confirm "Create a conservative rate-limit zone and optional snippet (not auto-included)?"; then
  install -d -m 0755 /etc/nginx/snippets
  [[ -e "$zone" ]] || cat > "$zone" <<'EOF'
# PteroShield zones; included by Nginx conf.d
limit_req_zone $binary_remote_addr zone=ptero_req:10m rate=8r/s;
limit_conn_zone $binary_remote_addr zone=ptero_conn:10m;
EOF
  [[ -e "$snippet" ]] || cat > "$snippet" <<'EOF'
# Include inside the intended HTTPS server{} block only after real-client-IP setup.
limit_req zone=ptero_req burst=30 nodelay;
limit_conn ptero_conn 25;
EOF
  nginx -t && systemctl reload nginx
  echo "Snippet created. It is NOT active until included in the correct server block."
  echo "Do not include before configuring trusted Cloudflare real IP ranges if proxied."
 fi
 echo "Security headers and TLS should be reviewed in the Panel vhost; this helper does not overwrite it."
}
