# C007 Nachsuche 9: Rust Effect::writable, Compose env_file/environment für KEA_DATA_DIR (Host- vs. Containerpfad gleichen Namens)
RS=/opt/lancache_ng/tmp/lng.rs
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export RS S M
s 'grep -n "fn writable" -A12 "$RS"'
s 'grep -n "enum Effect" -A14 "$RS"'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -n "env_file\|environment:\|<<: \*\|KEA_DATA_DIR" | cut -c1-160'
s 'comm -12 <(yq -r ".runtime.state_dir_keys[]" "$S" | sort) <(yq -r ".runtime.compose_keys" "$S" | tr " " "\n" | sort)'
s 'comm -12 <(yq -r ".runtime.state_dir_keys[]" "$S" | cut -d" " -f1 | sort) <(yq -r ".runtime.compose_keys" "$S" | tr " " "\n" | sort)'
s 'yq -r ".runtime.state_dir_keys[]" "$S" | sed -n "1,12p"'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | sed -n "47,60p;136,145p;363,372p;403,412p"'
s 'yq -r ".runtime.schema[]" "$S" | grep -E "^(CACHE_DIR|CACHEHAMSTER_DATA_DIR|KEA_DATA_DIR)="'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -nE "^\s+(CACHE_DIR|CACHEHAMSTER_DATA_DIR|KEA_DATA_DIR):|\\\$\{(CACHE_DIR|CACHEHAMSTER_DATA_DIR|KEA_DATA_DIR)[:}]" | cut -c1-160'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -nE "ANY_BIND_IP|PROXY_HEALTH_PATH|UI_DATA_DIR|STACK_ENV_DIR|CONTAINER_NAME_PREFIX" | grep -v "SOT_" | cut -c1-160'
s 'yq -r ".runtime.schema[]" "$S" | grep -cE "^(ANY_BIND_IP|PROXY_HEALTH_PATH|UI_DATA_DIR|STACK_ENV_DIR|CONTAINER_NAME_PREFIX)="'
