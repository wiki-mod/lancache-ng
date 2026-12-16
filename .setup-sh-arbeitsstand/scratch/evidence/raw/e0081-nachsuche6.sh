# C007 Nachsuche 6: abgeleitete Defaults (@KEY@) in compose_keys und in setup.sh-Abfragen; Schema-Zeilen zu setup.sh-Prüfungen
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S M
s 'yq -r ".runtime.defaults[]" "$S" | grep -c "@[A-Z][A-Z0-9_]*@"'
s 'for k in $(yq -r ".runtime.compose_keys" "$S"); do yq -r ".runtime.defaults[]" "$S" | grep "^$k=.*@[A-Z]" ; done'
s 'grep -noE "prod_env_default [A-Z_]+|runtime_default_in \"\\\$[a-z]+\" [A-Z_]+|env_or_sot_default [A-Z_]+" "$B" | sed "s/.* //" | sort -u > /opt/lancache_ng/tmp/e0081/setup-default-keys.txt; wc -l < /opt/lancache_ng/tmp/e0081/setup-default-keys.txt'
s 'for k in $(cat /opt/lancache_ng/tmp/e0081/setup-default-keys.txt); do yq -r ".runtime.defaults[]" "$S" | grep "^$k=.*@[A-Z]"; done'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -n "SOT_" | sed -n "1,25p" | cut -c1-160'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -c "SOT_"'
s 'yq -r ".runtime.schema[]" "$S" | grep -E "^(UI_SESSION_TTL_SECONDS|DHCP_PROXY_ROUTER|DHCP_NTP_SERVERS|DHCP_PROXY_DOMAIN|DHCP_PROXY_INTERFACE|LANCACHE_IMAGE_TAG|LANCACHE_IMAGE_REGISTRY|LANCACHE_IMAGE_PREFIX|LANCACHE_IMAGE_CHANNEL)="'
s 'sed -n "2455,2475p" "$B"'
