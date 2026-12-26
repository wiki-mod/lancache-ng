# Probe J-05/J-06: .env der Installation und des Updates. $1 = alt|neu, $2 = standard|anders
. /funktionen.sh /w/setup.sh
eval "$(grep -E '^readonly (-a )?LEGACY_' /w/setup.sh)"
P=/i/deploy/prod; mkdir -p $P /st; cp /w/deploy/prod/docker-compose.yml $P/; LANCACHE_STATE_DIR=/st
cache_default=$(prod_state_dir_for_key CACHE_DIR "" /st); kea_default=""; NTP_DATA_DIR=/st/$(prod_env_default STATE_SUBDIR_NTP)
default_cache_mem_mb=$(prod_env_default CACHE_MEM_MB); default_cache_gb=$(prod_env_default CACHE_MAX_GB); default_dhcp_mode=$(prod_env_default DHCP_MODE); default_dhcp_domain=$(prod_env_default DHCP_DOMAIN); install_reverse_zones=$(prod_env_default DNS_LOCAL_REVERSE_ZONES); NTP_ENABLED=$(prod_env_default NTP_ENABLED)
CACHE_DIR=$cache_default CACHE_MEM_MB=$default_cache_mem_mb cache_gb=$default_cache_gb DHCP_MODE=$default_dhcp_mode DHCP_DOMAIN=$default_dhcp_domain DNS_LOCAL_REVERSE_ZONES=$install_reverse_zones KEA_DATA_DIR=""
[ "$2" = standard ] || { CACHE_DIR=/gross/cache CACHE_MEM_MB=256 cache_gb=99 DHCP_MODE=kea KEA_DATA_DIR=/gross/kea kea_default=/st/kea DHCP_DOMAIN=lab.lan NTP_ENABLED=0; DNS_LOCAL_REVERSE_ZONES=$((1-install_reverse_zones)); }
IP_HTTP=192.0.2.5 IP_HTTPS= HTTPS_ENABLED=0 LANCACHE_IMAGE_REGISTRY=r LANCACHE_IMAGE_PREFIX=p LANCACHE_IMAGE_CHANNEL=nightly LANCACHE_IMAGE_TAG=nightly KEA_CTRL_TOKEN=t DDNS_TSIG_KEY=t PDNS_API_KEY=t SNMP_COMMUNITY=t SECONDARY_REGISTRATION_TOKEN=t AUTO_UPDATE_ENABLED=0
awk '/^# What: the line KEY=value, or nothing/{p=1} /^# What: the first .env text/{p=1} /^validate_initial_env$/{exit} p' /w/setup.sh > /teil.sh; . /teil.sh; validate_initial_env || exit 9
render_initial_env > $P/.env; grep -vE '^#|^$|=$' $P/.env > /werte
for x in DHCP DNS PROXY SERVICES UI; do echo "LANCACHE_IMAGE_REF_$x=r/p/x:1" >> $P/.env; done
cfg() { stack_compose $P $P/.env config 2>/tmp/f || { echo "PROBE UNGÜLTIG: $(tail -2 /tmp/f)" >&2; }; }
cfg > /aus/$2-$1.yml; echo "$2/$1: $(grep -cE '^[A-Z_]+=.' $P/.env) Werte, Compose $(wc -l < /aus/$2-$1.yml) Zeilen"; grep -hE '^(CACHE|KEA_DATA|NTP|DHCP_MODE|DHCP_DOMAIN|DNS_LOCAL|UI_BIND|AUTO)[A-Z_]*=' $P/.env | tr '\n' ' '; echo
resolve_lancache_image_channel() { echo nightly; }; resolve_lancache_image_tag() { echo nightly; }; lancache_image_refs_for_tag() { :; }; write_lancache_image_refs() { :; }; merge_retired_ui_settings() { :; }; assert_resolved_image_tag_platform_supported() { :; }; adopt_moved_config_prod_keys() { :; }
for i in 1 2; do ( migrate_env_for_update $P ) > /l 2>&1 || { tail -2 /l; }; cp $P/.env /u$i; done; cmp /u1 /u2 && echo "Update zweimal: gleich"; cfg > /aus/$2-$1-update.yml; echo "nach Update: $(grep -hE '^(CACHE|KEA_DATA|NTP|DHCP_MODE|DHCP_DOMAIN|DNS_LOCAL|UI_BIND|AUTO)[A-Z_]*=' $P/.env | tr '\n' ' ')"
