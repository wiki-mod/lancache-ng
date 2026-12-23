#!/bin/bash
# J-20 Funktionsprobe; $1 = setup.sh unter Test
# setup.sh ohne Hauptteil laden: alle Funktionen, kein Ablauf
S="$1"
export LANCACHE_REPO_URL_X=1
awk '/^[a-z_][a-z_0-9]*\(\) [{(]/{p=1} p{print} /^[})]/{p=0}' "$S" > /w/fns.sh
grep '^[a-z_]*() *{ .* }$' "$S" >> /w/fns.sh
grep -E '^(PROD_STACK_REL|PROD_COMPOSE_REL|LANCACHE_SOT|LANCACHE_REPO_URL|RED|GREEN|YELLOW|BOLD|RESET|CYAN|DIM)=' "$S" > /w/vars.sh
set -uo pipefail
cd /w || exit
source /w/vars.sh; RED='' GREEN='' YELLOW='' BOLD='' RESET='' CYAN='' DIM=''
source /w/fns.sh
LANCACHE_SOT=/p/bm.yml; LANCACHE_SOT_TEXT=$(</p/bm.yml)
t() { echo "== $1"; shift; ( "$@" ) 2>&1 | sed 's/^/   /'; echo "   rc=${PIPESTATUS[0]}"; }
# ask durch feste Antworten ersetzen: erst $BAD, dann $GOOD
n=0; ask() { n=$((n+1)); (( n <= 3 )) || { echo "PROBE: zu viele Fragen"; exit 99; }; if (( n == 1 )); then REPLY="$BAD"; else REPLY="$GOOD"; fi; }
lan() { ask_checked D "LAN domain" x is_lan_domain "$TXT" 0 dns_name_normalized; echo "D=$D"; }
extra() { ask_list --optional E "x" "" "LAN domain" lan_domain_problem lan; echo "E=${E[*]}"; }
TXT=$(grep -oP 'is_lan_domain "\K[^"]*' "$S" | tail -1); DHCP_DOMAIN=lancache.lan; TXT=${TXT//\$\{DHCP_DOMAIN\}/$DHCP_DOMAIN}
GOOD=gut.lan PROD_STACK_REL=deploy/prod PROD_COMPOSE_REL=deploy/prod/docker-compose.yml
for BAD in x.arpa a_b..c x.localhost lab.lan; do t "Haupt-Domain $BAD" lan; t "Weitere Domain $BAD" extra; done
for c in latest nightly stable edge bogus ''; do t "is_offered_channel '$c'" is_offered_channel "$c"; done
mkdir -p s1 s2; : > s1/docker-compose.yml
t "Owner: Compose ohne .env" require_stack_env_file /w/s1
t "Migration: Compose ohne .env" migrate_env_for_update /w/s1
t "Owner: kein Stack" require_stack_env_file /w/s2
t "Migration: kein Stack" migrate_env_for_update /w/s2
PROD_COMPOSE=/nicht/da DEFAULT_INSTALL_DIR=/w/x
hold_operation_lock() { :; }; require_primary_dir() { :; }
t "update einzeln: Compose ohne .env" cmd_update /w/s1
t "update einzeln: kein Stack" cmd_update /w/s2
