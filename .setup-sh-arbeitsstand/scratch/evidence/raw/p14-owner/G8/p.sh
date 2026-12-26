# laedt die Funktionen von $1 ohne Hauptteil
n=$(grep -n '^case "${setup_command}" in' $1 | head -1 | cut -d: -f1); cp $1 /r/x.sh 2>/dev/null; sed "$((n)),\$d" $1 | sed '/^on_exit ""/d' > /tmp/l.sh; cp -r /b/.github /tmp/; cd /tmp; mkdir -p /tmp/deploy/prod; cp /b/deploy/prod/docker-compose.yml deploy/prod/
sed -n '/^set -uo/,/^setup_command=/p' /tmp/l.sh | sed '$d' > /tmp/setup.sh; . /tmp/setup.sh; load_script_dir_sot 2>/dev/null
W=("" latest nightly stable edge v0.4.0 v0.3.2 sha-abc1234 sha-0123456789abcdef0123456789abcdef01234567 unsinn beta)
for ec in "${W[@]}"; do for et in "${W[@]}"; do for fc in "${W[@]}"; do for ft in "${W[@]}"; do
 printf 'LANCACHE_IMAGE_CHANNEL=%s\nLANCACHE_IMAGE_TAG=%s\n' "$fc" "$ft" > /tmp/e
 o=$(LANCACHE_IMAGE_CHANNEL="$ec" LANCACHE_IMAGE_TAG="$et" resolve_lancache_image_tag /tmp/e 2>&1); echo "$ec|$et|$fc|$ft|$?|${o//$'\n'/ }"
done; done; done; done
