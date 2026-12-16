# C007 Nachsuche 8: Wirken Betreiberwerte der von abgeleiteten Defaults genannten Schlüssel in Compose/Rust, und welche Werte nutzt setup.sh an 6941/6960/7006/8966/9491?
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B M
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -n "PROXY_HTTP_PORT\|LOOPBACK_BIND_IP\|CONFIG_DIR\|KEA_DATA_DIR\|CONTAINER_NAME_PREFIX" | cut -c1-170'
s 'sed -n "6936,6965p;7000,7010p" "$B"'
s 'sed -n "8960,8976p;9488,9493p" "$B"'
