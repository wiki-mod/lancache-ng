# C008 Nachsuche 5: Prüfstellen in setup.sh (ask_checked, uint_in_range, is_*-Aufrufe an Schlüsseln) mit Schemazeile des Schlüssels
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S
s 'yq -r ".runtime.schema[]" "$S" > /opt/lancache_ng/tmp/e0082-schema.txt; wc -l < /opt/lancache_ng/tmp/e0082-schema.txt'
s 'grep -nE "^[[:space:]]*ask_checked [A-Z_]+" "$B" | while IFS= read -r l; do n=${l%%:*}; k=$(sed -E "s/^[0-9]+:[[:space:]]*ask_checked ([A-Z_]+).*/\1/" <<< "$l"); c=$(grep -oE "(is_[a-z_0-9]+|validate_[a-z_0-9]+|uint_in_range|[a-z_]+_valid[a-z_]*)" <<< "$l" | tail -1); r=$(grep "^$k=" /opt/lancache_ng/tmp/e0082-schema.txt | cut -d= -f2-); printf "%s %s %s | schema: %s\n" "$n" "$k" "${c:-?}" "${r:-KEINE}"; done'
s 'grep -nE "uint_in_range|is_positive_integer|is_valid_ipv4|is_valid_cidr|is_valid_dns_name|is_lan_domain|is_absolute_path|is_valid_dhcp_|is_dnsmasq_subnet_start|is_valid_port|is_valid_host_port" "$B" | grep -v "^[0-9]*:[a-z_0-9]*() {" | grep -v "^[0-9]*:[[:space:]]*#" | grep -vE "^[0-9]*:[[:space:]]*ask_checked" | cut -c1-170'
