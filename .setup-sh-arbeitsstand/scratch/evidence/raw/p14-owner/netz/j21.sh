mkdir -p /w; source /q/lib.sh
declare -F host_port > /dev/null && for h in 127.0.0.1 ::1 fd00::5 kea.lan; do host_port $h 8000; done
curl() { printf '%s\n' "$*" >> /w/curl; printf '[{"result":0,"text":"ok"}]'; }
export -f curl; install_missing_tools() { :; }; confirm_snapshot_rollback() { :; }
S=/w/i/deploy/prod; mkdir -p $S; cp /w/repo/deploy/prod/docker-compose.yml $S/; mkdir -p /w/st/kea/snap/1700000000000000000
kea_snapshot_host_dir() { echo /w/st/kea/snap; }; list_kea_snapshot_ids() { echo 1700000000000000000; }; echo '{}' > /w/st/kea/snap/1700000000000000000/dhcp4.json
for a in "" 0.0.0.0 127.0.0.1 ::1 fd00::5; do : > /w/curl; printf 'KEA_CTRL_TOKEN=x\nIP_HTTP=192.0.2.5\nLANCACHE_STATE_DIR=/w/st\n%s' "${a:+KEA_CTRL_ADDRESS=$a}" > $S/.env; ( set -e; reset_kea_to_last_known_good_config $S "" 1 ) > /w/o 2>&1; echo "KEA_CTRL_ADDRESS='$a' rc=$? $(grep -oE 'http://[^ ]*' /w/curl | sort -u | tr '\n' ' ') $(strip < /w/o | grep ✗)"; done
