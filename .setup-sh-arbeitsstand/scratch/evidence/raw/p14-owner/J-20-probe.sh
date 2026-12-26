# Probe J-20: Meldungen für LAN-Domain, früheren Kanal, fehlende .env. $1 = alt|neu
. /funktionen.sh /w/setup.sh
f="Invalid LAN domain"; [ "$1" = neu ] || f="Not a usable LAN domain (like lancache.lan or lan; no .arpa, .localhost or .invalid)"
for d in "a b" 10.in-addr.arpa x.localhost LAN; do r=$(is_lan_domain "$d") && echo "$d: ok" || echo "$d: $f: ${r:-$d} | weitere Domain: $(lan_domain_problem "$d")"; done
alt=$(lancache_release_rows retired | head -1 | cut -d' ' -f1); echo "früherer Kanal: $alt"
is_offered_channel "$alt"; is_offered_channel foo; ( validate_lancache_image_channel "$alt" ) 2>&1; ( validate_lancache_image_channel foo ) 2>&1
mkdir -p /i/deploy/prod /leer; touch /i/deploy/prod/docker-compose.yml
( require_stack_env_file /i/deploy/prod ) 2>&1; ( migrate_env_for_update /i/deploy/prod ) 2>&1 | cut -c1-200
PROD_COMPOSE=/fehlt; ( cmd_update /i/deploy/prod ) 2>&1 | cut -c1-120; ( cmd_update /leer ) 2>&1 | cut -c1-120
