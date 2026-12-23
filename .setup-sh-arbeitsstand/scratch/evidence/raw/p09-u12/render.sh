. /p/lib.sh; mkdir -p /q
# Vorlage der Installation in beiden Fassungen mit gleichen Antworten; Vergleich der aufgeloesten Compose-Konfiguration
werte='UI_LOOPBACK_HINT=127.0.0.1; LANCACHE_STATE_DIR=/opt/lancache-ng; IP_HTTP=192.0.2.20; IP_HTTPS=; HTTPS_ENABLED=0
cache_default=$(prod_state_dir_for_key CACHE_DIR "" $LANCACHE_STATE_DIR); kea_default=$(prod_state_dir_for_key KEA_DATA_DIR "" $LANCACHE_STATE_DIR)
default_cache_gb=$(prod_env_default CACHE_MAX_GB); default_cache_mem_mb=$(prod_env_default CACHE_MEM_MB); default_dhcp_mode=$(prod_env_default DHCP_MODE); default_dhcp_domain=$(prod_env_default DHCP_DOMAIN); install_reverse_zones=$(prod_env_default DNS_LOCAL_REVERSE_ZONES)
CACHE_DIR=$cache_default; KEA_DATA_DIR=; NTP_DATA_DIR=; CACHE_MAX_GB=$default_cache_gb; CACHE_MEM_MB=$default_cache_mem_mb; DHCP_MODE=$default_dhcp_mode; DHCP_DOMAIN=$default_dhcp_domain; DNS_LOCAL_REVERSE_ZONES=$install_reverse_zones; NTP_ENABLED=$(bool_word NTP_ENABLED "$(prod_env_default NTP_ENABLED)")
for v in DHCP_SUBNET DHCP_GATEWAY DHCP_RANGE_START DHCP_RANGE_END DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY UPSTREAM_DHCP_IP DHCP_RELAY_LOCAL_ADDR DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_CUSTOM_OPTIONS DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES DNS_EXTRA_LAN_DOMAINS UI_SESSION_TTL_SECONDS UI_BIND_IP; do printf -v $v ""; done
LANCACHE_IMAGE_REGISTRY=ghcr.io; LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng; LANCACHE_IMAGE_CHANNEL=nightly; LANCACHE_IMAGE_TAG=nightly; AUTO_UPDATE_ENABLED=0; UI_AUTH_USER=admin; UI_AUTH_PASSWORD_HASH=x; ALLOW_INSECURE_UI=false
for v in KEA_CTRL_TOKEN DDNS_TSIG_KEY PDNS_API_KEY SNMP_COMMUNITY SECONDARY_REGISTRATION_TOKEN; do printf -v $v fest; done
'
abw='CACHE_DIR=/data/cache; KEA_DATA_DIR=/data/kea; CACHE_MAX_GB=123; CACHE_MEM_MB=777; DHCP_MODE=dnsmasq-proxy; DHCP_DOMAIN=heim.lan; DNS_LOCAL_REVERSE_ZONES=0; NTP_ENABLED=1
'
for fall in standard abweichend; do
 for F in alt neu; do lab_new $F; S=/opt/lancache-ng/nightly/setup.sh
  a=$(grep -n '^env_deviation_line() {' $S | cut -d: -f1); r=$(grep -n '^render_initial_env() {' $S | cut -d: -f1); e=$(awk -v r=$r 'NR>r && /^}/{print NR; exit}' $S); v=$(grep -n '^validate_initial_env() {' $S | cut -d: -f1); ve=$(awk -v r=$v 'NR>r && /^}/{print NR; exit}' $S)
  { echo "$werte"; [[ $fall = standard ]] || echo "$abw"; echo 'cache_gb=$CACHE_MAX_GB'; sed -n "${a:-$r},${e}p;${v},${ve}p" $S; echo "validate_initial_env; render_initial_env > $D/.env"; } > /w/p.sh
  f ". /w/p.sh"; echo "$fall $F rc=$?"
  for k in DHCP DNS PROXY SERVICES UI; do echo "LANCACHE_IMAGE_REF_$k=ghcr.io/wiki-mod/lancache-ng/${k,,}@sha256:$(printf '%064d' 1)"; done >> $D/.env; echo COMPOSE_PROFILES=primary >> $D/.env
  sed '/^#/d;/^$/d' $D/.env | sort > /q/$fall.$F.env; cfg > /q/$fall.$F.cfg; pfade > /q/$fall.$F.pf; done
 echo "== $fall: Unterschied der .env-Schluessel"; diff /q/$fall.alt.env /q/$fall.neu.env
 echo "== $fall: Compose ($(wc -l < /q/$fall.neu.cfg) Zeilen)"; diff /q/$fall.alt.cfg /q/$fall.neu.cfg && echo gleich; [[ $(wc -l < /q/$fall.neu.cfg) -gt 50 ]] || echo 'PROBE UNGUELTIG'
 echo "== $fall: Zustandspfade"; diff /q/$fall.alt.pf /q/$fall.neu.pf && echo gleich; [[ $(wc -l < /q/$fall.neu.cfg) -gt 50 ]] || echo 'PROBE UNGUELTIG'
done
