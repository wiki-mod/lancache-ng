mkdir -p /w; source /q/lib.sh; source /q/secshim.sh
ip link set lo up; ip link add dummy0 type dummy; for a in 20 40 41 31; do ip addr add 192.0.2.$a/24 dev dummy0; done; ip link set dummy0 up
occ() { L=""; : > /w/l; [[ -z "$1" ]] && return; python3 -I /q/listen.py $1 > /w/l & L=$!; for i in 1 2 3 4 5 6 7 8 9 10; do grep -q ok /w/l && break; sleep 0.2; done; grep -q ok /w/l || echo "LISTENER FEHLT: $1"; }
rel() { [[ -z "$L" ]] || { kill $L; wait $L 2>/dev/null; }; }
primenv() { { printf 'DNS_REPLICATION_ROLE=primary\nIP_HTTP=192.0.2.20\nIP_HTTPS=%s\nHTTPS_ENABLED=%s\nUI_BIND_IP=192.0.2.20\nDHCP_MODE=off\nLANCACHE_IMAGE_REGISTRY=r\nLANCACHE_IMAGE_PREFIX=p\nLANCACHE_IMAGE_TAG=t\n%b' "$1" "$([[ -n "$1" ]] && echo 1 || echo 0)" "${2:-}"; lancache_image_ref_vars | awk '{print $1"=x:n"}'; } > $STACK/.env; }
cat > /w/uip.sh <<'X'
source /q/lib.sh; source /q/secshim.sh; setup_command=update-ip; set -e
apply_env_change_gated() { shift 5; echo "APPLY $*" >> /w/log; }
ensure_host_ipv4() { echo "HOSTIP $1" >> /w/log; }
cmd_update_ip $STACK
X
uip() { # name | listener | Eingaben | https | zusatz-env
 primenv "$4" "$5"; h=$(sha256sum < $STACK/.env); occ "$2"; : > /w/log
 (sleep 0.8; IFS='|'; for l in $3; do printf '%s\n' "$l"; sleep 1.5; done) | timeout 25 script -qec "bash /w/uip.sh" /dev/null 2>&1 | strip > /w/o; rel
 echo "--- $1 :: $(grep -oE 'Port 53 is already.*|Ports of the stack.*|Ports are busy.*|Use another bind IP \[[^]]*\]|✗.*' /w/o | head -5 | tr '\n' ';') => $(tr '\n' ';' < /w/log)"; [[ -z "${ZEIG:-}" ]] || grep -E '^    [0-9]+/' /w/o | head -4 | sed 's/users.*//'; [[ "$h" = "$(sha256sum < $STACK/.env)" ]] || echo ".env GEÄNDERT"; }
