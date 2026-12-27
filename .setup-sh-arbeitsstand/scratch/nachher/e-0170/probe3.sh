#!/bin/bash
# Alles bis zur Befehlsauswahl laden, dann die Geheimnissammlung mit einer Probe-.env aufrufen.
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh
set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml)
keys=$(managed_secret_env_keys); echo "verwaltet: $(wc -l <<< "$keys")"
{ i=0; while read -r k; do i=$((i+1)); echo "$k=wert${i}xyz"; done <<< "$keys"
  printf '%s\n' "IP_HTTP=10.0.0.2" "MY_TOKEN='ein\$wort'" 'export FOO_PASSWORD="zwei woerter"' "UI_SESSION_TTL_SECONDS=5" "X_KEY_MODE=none" "PDNS_API_KEY=doppelt" "LEER_TOKEN="; } > /tmp/a.env
printf 'KAPUTT="offen\nSNMP_COMMUNITY=ausdatei2\n' > /tmp/b.env
logbundle_collect_secret_values /tmp/a.env /tmp/b.env; echo "rc $?"
UMGEBUNG_TOKEN=x KEA_CTRL_TOKEN=ausumgebung bash -c 'source /tmp/kopf.sh; LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml); logbundle_collect_secret_values /tmp/a.env' | command grep -c ausumgebung
