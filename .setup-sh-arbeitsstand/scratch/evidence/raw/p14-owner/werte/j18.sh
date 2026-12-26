mkdir -p /w; source /q/lib.sh; source /q/upshim.sh
for c in 'strict|' 'strict|192.0.2.0/24' 'lazy|' 'lazy|192.0.2.0/24' '|' 'Strict|'; do IFS='|' read -r m n <<< "$c"; base "DHCP_MODE=off\n${m:+PROXY_SECURITY_MODE=$m\n}PROXY_ALLOWED_CLIENT_CIDRS=$n\n"; mig
echo "--- Modus '$m', Liste '$n': rc=$rc | nachher: $(key 'PROXY_[A-Z_]*') | $(grep -E 'PROXY_SEC' /w/o2)"; done
