# Probe J-50: Migration gelingt, Gesundheitsprüfung scheitert, .env kommt aus der Sicherung zurück, zweiter Versuch
. /funktionen.sh /w/setup.sh
eval "$(grep -E '^readonly (-a )?LEGACY_' /w/setup.sh)"
P=/i/deploy/prod; C=/i/config/prod; V=/v; mkdir -p $P $C $V /st; cp /w/deploy/prod/docker-compose.yml $P/
printf 'IP_STANDARD=192.0.2.5\nLANCACHE_STATE_DIR=/st\n' > $P/.env; cp $P/.env /sicherung
for f in resolve_lancache_image_registry resolve_lancache_image_prefix; do eval "$f() { echo x; }"; done; resolve_lancache_image_channel() { echo nightly; }; resolve_lancache_image_tag() { echo nightly; }
for f in lancache_image_refs_for_tag lancache_image_refs_in_env write_lancache_image_refs migrate_legacy_ca image_refs_for_update verify_lancache_image_platform assert_resolved_image_tag_platform_supported set_compose_profiles docker_volume_exists; do eval "$f() { :; }"; done
command_available() { [[ $1 = docker ]] || command -v "$1" >/dev/null; }; compose_config_value() { echo ui-data; }; volume_dir() { echo $V; }; volume_file() { [ ! -e $V/$2 ] || cat $V/$2; }
N=$(prod_env_default UI_SETTINGS_FILE_RETIRED); N=${N##*/}; echo UI_LANGUAGE=de > $V/$N; echo CACHE_MIN_FREE=5g > $C/proxy.local.env
z() { echo "$1: CACHE_MIN_FREE=$(sed -n 's/^CACHE_MIN_FREE=//p' $P/.env) UI_LANGUAGE=$(sed -n 's/^UI_LANGUAGE=//p' $P/.env) Altdatei=$([ -e $C/proxy.local.env ] && echo da || echo weg) markiert=$([ -e $V/$N.merged ] && echo ja || echo nein)"; }
u() { ( migrate_env_for_update $P ) > /log 2>&1 || { echo "PROBE UNGÜLTIG"; tail -5 /log; exit 1; }; }
u; z "nach Migration 1"; grep -q '^CACHE_MIN_FREE=5g' $P/.env || echo "PROBE UNGÜLTIG"
cp /sicherung $P/.env; z "nach Rückweg"
u; z "nach Migration 2"
if declare -F retire_old_settings >/dev/null; then ( retire_old_settings $P $P/.env ) >/dev/null 2>&1 || echo "Abschluss rc $?"; z "nach Abschluss"; fi
