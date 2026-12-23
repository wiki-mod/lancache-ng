mkdir -p /w; source /q/lib.sh; source /q/secshim.sh
echo "##### Secondary"
for ip in fd00::1 300.1.1.1 192.0.2; do echo "--- --listen-ip $ip"; PHTTPS= sec --listen-ip $ip; rm -f $STACK/.env; done
echo "--- --listen-ip-https fd00::2"; PHTTPS=192.0.2.21 sec --listen-ip 192.0.2.31 --listen-ip-https fd00::2; rm -f $STACK/.env
echo "--- Primary meldet IP_HTTP=fd00::20"; PIP=fd00::20 PHTTPS= sec --listen-ip 192.0.2.31; rm -f $STACK/.env
echo "--- gültig"; PHTTPS= sec --listen-ip 192.0.2.31; rm -f $STACK/.env
echo "##### Update-Migration"
docker() { [[ "$1" = volume ]] && return 0; command docker "$@"; }
mig() { printf 'IP_HTTP=%s\nHTTPS_ENABLED=%s\nIP_HTTPS=%s\nLANCACHE_IMAGE_CHANNEL=nightly\nDHCP_MODE=off\n' "$1" "$2" "$3" > $STACK/.env; a=$(sha256sum < $STACK/.env)
 ( set -e; migrate_env_for_update $STACK 1 ) > /w/o 2>&1 < /dev/null; echo "--- IP_HTTP='$1' HTTPS=$2 IP_HTTPS='$3': rc=$? ; $(strip < /w/o | grep -E '✗' | tail -1)"; [[ "$a" = "$(sha256sum < $STACK/.env)" ]] && echo "    .env unverändert" || echo "    .env migriert"; }
lancache_expected_image_pins() { local -n t=$1 r=$2; t=nightly; r=$(lancache_image_ref_vars | awk "{print \$1\"=ghcr.io/x/\"\$2\":n\"}"); }
mig fd00::1 0 ""; mig 300.1.1.1 0 ""; mig "" 0 ""; mig 192.0.2.20 0 ""; mig fd00::1 1 192.0.2.21; mig 192.0.2.20 1 192.0.2.20; mig 192.0.2.20 1 192.0.2.21
echo "##### Install und update-ip: Eingabe am Terminal"
cat > /w/ask.sh <<'X'
source /q/lib.sh; IP_HTTP=""; ask_checked IP_HTTP "Server IP (HTTP mode)" "" is_valid_ipv4 "Invalid IPv4 address"; echo "angenommen: $IP_HTTP"
X
(for l in fd00::1 300.1.1.1 "" 192.0.2.20; do sleep 1; printf '%s\n' "$l"; done; sleep 1) | timeout 30 script -qec "bash /w/ask.sh" /dev/null | strip | grep -v '^$'
