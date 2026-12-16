# C008 Nachsuche: Schemazeilen der von setup.sh geprüften Schlüssel; Inventar der Prüfer; Lage des DHCP-Prüfblocks
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
I=/opt/lancache_ng/scratch/setup.sh/inventory.tsv
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S I
K="IP_HTTP IP_HTTPS CACHE_DIR CACHE_MEM_MB DHCP_DOMAIN DHCP_MODE KEA_DATA_DIR DHCP_SUBNET DHCP_GATEWAY DHCP_RANGE_START DHCP_RANGE_END DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI DHCP_RELAY_LOCAL_ADDR UPSTREAM_DHCP_IP UI_SESSION_TTL_SECONDS LANCACHE_IMAGE_TAG LANCACHE_IMAGE_CHANNEL LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX KEA_CTRL_TOKEN KEA_CTRL_PORT CACHE_MAX_GB CACHE_VALID_DAYS"
export K
s 'for k in $K; do r=$(yq -r ".runtime.schema[]" "$S" | grep "^$k=" || true); printf "%-36s %s\n" "$k" "${r#*=}"; done'
s 'yq -r ".runtime.schema[]" "$S" | cut -d= -f2 | cut -d";" -f1 | sed "s/?$//" | sort | uniq -c | sort -rn'
s 'awk -F"\t" "NR>1 && \$5 ~ /^(validate_|is_valid|is_dnsmasq|is_lan_domain|is_positive|is_absolute|uint_in_range|ip_value_form|ipv4_cidr_split|require_env_value|require_separate|validate_initial_env|is_release_tag|is_commit_image_tag|is_offered_channel)/ {print \$1, \$3, \$5, \$19, \$20, \$21, \$24}" "$I"'
s 'awk "NR<5600 && /^[a-z_]+\(\) \{/ {f=NR\": \"\$0} NR==5600{print f}" "$B"'
s 'sed -n "5596,5620p" "$B"'
s 'sed -n "1040,1060p;11160,11190p" "$B"'
s 'for n in 1047 5621 5633 5637 5665 9000 10568 10646 10678 10723 10770 10795 10812 10864 10633 4571 4704 4713 4625; do awk -F"\t" -v n=$n "NR>1 && \$3+0<=n && \$4+0>=n {print n, \$1, \$3\"-\"\$4, \$5, \$19, \$20, \$21, \$24}" "$I"; done'
s 'grep -n "UI_SESSION_TTL_MAX_SECONDS\|UI_SESSION_TTL_SECONDS" /opt/lancache_ng/tmp/lng.rs "$S" | cut -c1-170'
s 'grep -n "fn check" -A40 /opt/lancache_ng/tmp/lng.rs | sed -n "1,60p" | cut -c1-150'
