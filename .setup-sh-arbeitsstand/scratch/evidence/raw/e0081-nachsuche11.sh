# C007 Nachsuche 11: gleichnamige Host-/Containerpfade in setup.sh; ENV-Zeilen der Dockerfiles für die von abgeleiteten Defaults genannten Schlüssel
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B M
s 'grep -nwE "CACHE_DIR|KEA_DATA_DIR|CACHEHAMSTER_DATA_DIR" /opt/lancache_ng/tmp/e0081/setup-default-keys.txt'
s 'grep -nwE "CACHE_DIR|KEA_DATA_DIR|CACHEHAMSTER_DATA_DIR" "$B" | cut -c1-170'
s 'grep -nE "env_or_sot_default|get_env_var" "$B" | grep -wE "CACHE_DIR|KEA_DATA_DIR|CACHEHAMSTER_DATA_DIR|\\\$key|\"\\\$1\"|\\\$k\b" | cut -c1-170'
s 'grep -nE "^[a-z_]+\(\) \{" "$B" | awk -F: "\$1<3790 && \$1>3700" '
s 'git -C "$M" grep -nE "^\s*ENV\b" origin/current_dev -- "services/*/Dockerfile" ".github/build-tools/Dockerfile" | grep -E "LOOPBACK_BIND_IP|PROXY_HTTP_PORT|CONFIG_DIR|KEA_DATA_DIR|ANY_BIND_IP|PROXY_HEALTH_PATH|UI_DATA_DIR|STACK_ENV_DIR|CONTAINER_NAME_PREFIX|CACHE_DIR|CACHEHAMSTER_DATA_DIR" | cut -c1-170'
s 'git -C "$M" grep -nE "^\s*ENV\b" origin/current_dev -- "services/*/Dockerfile" | cut -c1-170'
s 'for d in dhcp dns proxy ui watchdog; do f=services/$d/Dockerfile; n=$(git -C "$M" show origin/current_dev:$f | grep -n "^ENV " | cut -d: -f1); git -C "$M" show origin/current_dev:$f | sed -n "${n},$((n+6))p" | sed "s|^|$d: |"; done'
