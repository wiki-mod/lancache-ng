. /p/lib.sh; net; F=$1; Q=/opt/quick
STUB='lancache_expected_image_pins() { local r="" k; for k in DHCP DNS PROXY SERVICES UI; do r+="LANCACHE_IMAGE_REF_$k=ghcr.io/wiki-mod/lancache-ng/${k,,}@sha256:$(printf %064d 1)"$'"'\\\\n'"'; done; printf -v "$1" nightly; printf -v "$2" %s "$r"; }; assert_resolved_image_tag_platform_supported() { :; }; ensure_public_suffix_list() { :; }; write_lancache_host_services() { :; }; ensure_docker_userland_proxy() { :; }; lancache_channel_source_branches() { echo nightly current_dev; };'
OK='apply_stack_update_ordered() { stack_compose "$1" "$1/.env" up -d; };'
BAD='apply_stack_update_ordered() { stack_compose "$1" "$1/.env" up -d; rollback_quickstart_migration "$3" "$4" "$5" "$6"; return 1; }; stack_up() { local d=$1 e=$2; shift 2; stack_compose "$d" "$e" up -d; };'
STUB=${STUB//\\\\n/\\n}
for lief in 1 0; do for gate in OK BAD; do
 lab_new $F; rm -rf $Q; mkdir -p $Q/scripts/untracked; cp /p/qs/docker-compose.yml $Q/; sed 's/192.168.234.1/192.0.2.2/; s/^LANCACHE_IMAGE_TAG=.*/LANCACHE_IMAGE_TAG=nightly/' /p/qs/env > $Q/.env; touch $Q/scripts/shared-secret-bootstrap.sh $Q/scripts/untracked/docker-socket-proxy.sh; mkdir -p $Q/kea; echo k > $Q/kea/leases
 [[ $lief = 0 ]] || touch /w/running
 f "cmd_backup $Q" > /w/b.txt; A=$(ls /var/backups/lancache-ng/*.tar.*) || tail -5 /w/b.txt; echo "=== $F lief=$lief Gate=$gate"
 rm -f /w/stop.log /w/running; [[ $lief = 0 ]] || touch /w/running
 f "$STUB ${!gate} compose_stack_start() { stack_compose \"\$1\" \"\$1/.env\" up -d; }; cmd_restore $A $Q" > /w/r.txt; echo "   rc=$? laeuft: $([[ -e /w/running ]] && echo ja || echo nein) stop: $(cat /w/stop.log 2>/dev/null | wc -l)"
 grep -E '✗|leaving|stopped|runs again|migrated' /w/r.txt | cut -c1-260 | sed 's/^/   /'; ls -A $Q | tr '\n' ' '; echo; [[ ! -f $D/.env ]] || schl $D/.env | grep -E 'IP_|_DIR|CACHE_M|UI_BIND|DHCP_MODE|CUSTOM'
done; done
