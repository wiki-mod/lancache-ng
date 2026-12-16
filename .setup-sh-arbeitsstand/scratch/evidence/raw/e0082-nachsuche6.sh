# C008 Nachsuche 6: Rust-Behandlung der Schlüssel ohne Schemazeile; setup.sh 4120-4130 (CACHE_MAX); Rust canonical_ip
R=/opt/lancache_ng/tmp/lng.rs
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export R B
s 'for k in IP_HTTPS CACHE_MEM_MB DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY DHCP_PROXY_ROUTER DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI DHCP_DOMAIN; do printf "%s: %s\n" "$k" "$(grep -c "\"$k\"" "$R")"; done'
s 'grep -n "unknown key\|no such setting\|not a setting\|is no setting\|not in the schema\|fn validate" "$R" | head -20'
s 'grep -n "pub fn canonical_ip" -A25 "$R" | head -35'
s 'sed -n "4112,4130p" "$B"'
s 'grep -n "\"DHCP_PROXY_ROUTER\"\|\"IP_HTTPS\"\|\"DHCP_DOMAIN\"" "$R" | head -20 | cut -c1-170'
