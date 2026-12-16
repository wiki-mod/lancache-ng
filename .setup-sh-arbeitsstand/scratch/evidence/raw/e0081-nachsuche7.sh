# C007 Nachsuche 7: Sind die von abgeleiteten Defaults genannten Schlüssel vom Betreiber setzbar (Schema), und wo nutzt setup.sh die abgeleiteten Schlüssel?
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S
s 'yq -r ".runtime.schema[]" "$S" | grep -E "^(CONTAINER_NAME_PREFIX|CONFIG_DIR|STACK_ENV_DIR|KEA_DATA_DIR|ANY_BIND_IP|LOOPBACK_BIND_IP|PROXY_HTTP_PORT|PROXY_HEALTH_PATH|UI_DATA_DIR)="'
s 'yq -r ".runtime.schema[]" "$S" | grep -cE "^(CONTAINER_NAME_PREFIX|CONFIG_DIR|STACK_ENV_DIR|KEA_DATA_DIR|ANY_BIND_IP|LOOPBACK_BIND_IP|PROXY_HTTP_PORT|PROXY_HEALTH_PATH|UI_DATA_DIR)="'
s 'sed -n "/^  schema:/,/^  [a-z_]*:/p" "$S" | grep -n "^ *#" | sed -n "1,12p"'
s 'grep -n "CONTAINER_NAME_DNS\|KEA_CONFIG_SNAPSHOT_DIR\|KEA_CTRL_ADDRESS\|PROXY_HEALTH_URL\|RECURSOR_CONF_FILE\|UI_SETTINGS_FILE_RETIRED" "$B" | cut -c1-170'
s 'grep -n "CONTAINER_NAME_PREFIX\|PROXY_HTTP_PORT\|LOOPBACK_BIND_IP\|KEA_DATA_DIR\|UI_DATA_DIR\|CONFIG_DIR\b" "$B" | cut -c1-170'
