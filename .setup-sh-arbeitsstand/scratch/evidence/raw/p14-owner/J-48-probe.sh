# Probe J-48: Migration bricht am Ende ab, die Admin UI hat inzwischen eigene Schlüssel geschrieben. $1 = alt|neu
. /funktionen.sh /w/setup.sh
eval "$(grep -E '^readonly (-a )?LEGACY_' /w/setup.sh)"
P=/i/deploy/prod; mkdir -p $P /st; cp /w/deploy/prod/docker-compose.yml $P/
printf 'IP_STANDARD=192.0.2.5\n# Notiz\nDHCP_ENABLED=1\nLOGGING_ENABLED=1\nUI_LANGUAGE=de\nLANCACHE_STATE_DIR=/st\nCACHE_DIR=/c' > $P/.env; echo IP_STANDARD=192.0.2.7 > $P/.env.local; cp $P/.env /v; cp $P/.env.local /vl
for f in resolve_lancache_image_registry resolve_lancache_image_prefix; do eval "$f() { echo x; }"; done; resolve_lancache_image_channel() { echo nightly; }; resolve_lancache_image_tag() { echo nightly; }
lancache_image_refs_for_tag() { :; }; lancache_image_refs_in_env() { :; }; write_lancache_image_refs() { :; }; merge_retired_ui_settings() { :; }; migrate_legacy_ca() { :; }; image_refs_for_update() { :; }; verify_lancache_image_platform() { :; }
for f in assert_resolved_image_tag_platform_supported ; do eval "$f() { :; }"; done
set_compose_profiles() { sed -i 's/UI_LANGUAGE=de/UI_LANGUAGE=en/' $P/.env; echo UI_THEME=dark >> $P/.env; echo "davor geschrieben: $(grep -cE '^(IP_HTTP|DHCP_MODE|KEA_CTRL_TOKEN)=' $P/.env) von 3 neuen Schlüsseln"; die "Probe: Abbruch der Migration"; }
( migrate_env_for_update $P ) 2>&1 | grep -E 'davor|✗|⚠|Restored|Put' | cut -c1-170
echo "--- .env danach gegen vorher"; diff <(sort /v; echo) <(sort $P/.env; echo) ; echo "--- .env.local"; diff /vl $P/.env.local && echo gleich; ls -A $P
