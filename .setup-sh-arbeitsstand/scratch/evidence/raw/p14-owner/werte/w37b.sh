mkdir -p /w; source /q/lib.sh; source /q/upshim.sh
echo "## DHCP_ENABLED aus 0.3, ohne DHCP_MODE"
for v in 1 true yes 0 false '' maybe; do base "DHCP_ENABLED=$v\n"; mig; echo "[$v] rc=$rc $(key DHCP_MODE) $(grep ✗ /w/o2)"; done
echo "## alte DHCP-Optionen"
for v in '' '43:abc;60:x'; do base "DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_CUSTOM_OPTIONS=$v\n"; mig; echo "[$v] rc=$rc $(key DHCP_PROXY_CUSTOM_OPTIONS) $(grep CUSTOM /w/o2)"; done
echo "## config/prod/dhcp-proxy.local.env"
base "DHCP_MODE=dnsmasq-proxy\n"; mkdir -p /w/repo/config/prod; echo 'DHCP_PROXY_CUSTOM_OPTIONS=43:abc' > /w/repo/config/prod/dhcp-proxy.local.env
( set -e; adopt_moved_config_prod_keys $STACK $STACK/.env copy ) > /w/o 2>&1; echo "copy rc=$? $(key DHCP_PROXY_CUSTOM_OPTIONS) $(strip </w/o)"; mig; echo "Update rc=$rc $(grep CUSTOM /w/o2)"
