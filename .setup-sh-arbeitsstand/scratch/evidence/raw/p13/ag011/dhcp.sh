f=$1; for n in is_valid_ipv4 is_valid_dhcp_proxy_boot_filename; do grep -qE "^$n\(\)" $f || echo "fehlt $n"; done
die() { echo "DIE: $*"; exit 1; }
is_valid_ipv4() { [[ $1 =~ ^[0-9]+(\.[0-9]+){3}$ ]]; }; is_valid_dhcp_proxy_boot_filename() { [[ $1 != *[[:space:],]* ]]; }; is_valid_dhcp_ntp_list() { is_valid_ipv4 "$1"; }; is_valid_dns_name() { [[ $1 != *' '* ]]; }; is_valid_dhcp_proxy_interface() { [[ $1 != *' '* ]]; }
env_file=E ENV_UNSAFE_CHARS_TEXT=X
a=$(grep -n 'What: optional fields are checked when set' $f | head -1 | cut -d: -f1); b=$(awk -v a=$a 'NR>a && /What: PXE needs both/{print NR; exit}' $f)
block=$(sed -n "${a},$((b-1))p" $f)
K="DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI"
for k in $K; do for v in "" 1.2.3.4 "b d"; do ( declare -A dhcp; for x in $K; do dhcp[$x]=""; done; dhcp[$k]=$v; eval "$block"; echo "$k [$v] ok" ); done; done
