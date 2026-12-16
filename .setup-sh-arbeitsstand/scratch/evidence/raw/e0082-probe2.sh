# C008 Probe 2: setup.sh-Prüfer der Baseline gegen Werte, die runtime.schema/Spec::check (Rust, statisch 3396-3470) annimmt.
# Lauf in debian:trixie, --network none; kopf.sh = head -n 10358 der Baseline; Prüfer direkt aufgerufen.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1
t() { local f="$1"; shift; if "$f" "$@"; then r=0; else r=$?; fi; printf "%-36s %-28s rc=%s\n" "$f" "$*" "$r"; }
t is_valid_dhcp_ntp_list "ntp1.example ntp2.example"
t is_valid_dhcp_ntp_list "pool.ntp.org:123"
t is_valid_dhcp_ntp_list "192.0.2.1:123"
t is_valid_dhcp_ntp_list "2001:db8::1"
t is_valid_dhcp_proxy_interface "eth0"
t is_valid_dhcp_proxy_interface "eth0 eth1"
t is_valid_ipv4 "2001:db8::1"
t is_dnsmasq_subnet_start "10.0.0.5"
t is_dnsmasq_subnet_start "10.0.0.0"
t is_lan_domain "Lan Party"
t is_lan_domain "lan"
printf "UI_SESSION_TTL_MAX_SECONDS=%s\n" "$(prod_env_default UI_SESSION_TTL_MAX_SECONDS)"
( validate_ui_session_ttl_seconds 31536000 /r/deploy/prod/.env; echo "31536000 rc=$?" ) 2>&1
( validate_ui_session_ttl_seconds 31536001 /r/deploy/prod/.env; echo "31536001 rc=$?" ) 2>&1
' 2>&1 | sed 's/[[:space:]]*$//'
printf '[rc=%s]\n' "${PIPESTATUS[0]}"
