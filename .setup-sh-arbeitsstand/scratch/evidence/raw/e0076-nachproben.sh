#!/bin/bash
# Nachproben zu E-0076: Prozessumgebung bei Compose, Subnetzstart, Profil-Doppellesung in stack_compose.
set -euo pipefail
B=/opt/lancache_ng/scratch/setup.sh/baseline/setup.sh
D=/opt/lancache_ng/scratch/setup.sh/.arbeit/p76
die() { printf 'DIE: %s\n' "$*" >&2; exit 1; }
fn() { local s; s=$(grep -n "^$1() *{" "$B" | cut -d: -f1); sed -n "${s},/^}/p" "$B"; }
for f in _compose_parse_env_value env_raw_assignments get_env_var is_valid_ipv4 is_dnsmasq_subnet_start; do eval "$(fn "$f")"; done
printf '%s\n' '--- 1 Compose mit Prozesswert K_PLAIN=x (env-file sagt abc)'
rc=0; out=$(env -i PATH="$PATH" HOME="$HOME" K_PLAIN=x docker compose --env-file "$D/e" -f "$D/c.yml" config --environment 2>&1) || rc=$?
printf 'compose rc=%s\n' "$rc"; [[ "$rc" -eq 0 ]] || { printf '%s\n' "$out"; exit 1; }
printf '%s\n' "$out" | grep -E '^K_(PLAIN|REF)='
printf '%s\n' '--- 2 is_dnsmasq_subnet_start'
for v in 10.0.0.0 10.0.0.128 192.168.1.64; do rc=0; is_dnsmasq_subnet_start "$v" || rc=$?; printf '%s rc=%s\n' "$v" "$rc"; done
printf '%s\n' '--- 3 stack_compose 2628-2632: Ergebnis mit und ohne zweiten Block'
d="$D/prof"; mkdir -p "$d"
for basis in absent empty set; do for lokal in absent empty set; do
  : > "$d/e"; rm -f -- "$d/e.local"
  case "$basis" in empty) echo 'COMPOSE_PROFILES=' > "$d/e";; set) echo 'COMPOSE_PROFILES=a' > "$d/e";; esac
  case "$lokal" in empty) echo 'COMPOSE_PROFILES=' > "$d/e.local";; set) echo 'COMPOSE_PROFILES=b' > "$d/e.local";; absent) : ;; esac
  existing=$(get_env_var COMPOSE_PROFILES "$d/e"); ohne="$existing"
  if [[ -f "$d/e.local" ]]; then local_profiles=$(get_env_var COMPOSE_PROFILES "$d/e.local"); [[ -z "$local_profiles" ]] || existing="$local_profiles"; fi
  printf 'basis=%-6s lokal=%-6s ohne=[%s] mit=[%s] %s\n' "$basis" "$lokal" "$ohne" "$existing" "$([[ "$ohne" == "$existing" ]] && echo gleich || echo VERSCHIEDEN)"
done; done
printf '%s\n' '--- 4 compose config --variables --format json (v.yml nutzt K_TAG mit Default, K_PLAIN)'
printf 'services:\n  x:\n    image: alpine:${K_TAG:-3}\n    environment:\n      A: ${K_PLAIN}\n' > "$D/v.yml"
rc=0; out=$(env -i PATH="$PATH" HOME="$HOME" docker compose --env-file "$D/e" -f "$D/v.yml" config --variables --format json 2>&1) || rc=$?
printf 'compose rc=%s\n%s\n' "$rc" "$out"
printf '%s\n' '--- 5 cache_size_gb_from_env'
eval "$(fn uint_in_range)"; eval "$(fn cache_size_gb_from_env)"
for v in 50 50g 50G 0 x; do rc=0; r=$(cache_size_gb_from_env "$v") || rc=$?; printf '%s -> [%s] rc=%s\n' "$v" "$r" "$rc"; done
printf '%s\n' '--- 6 rewrite_env_key_locked set auf Datei ohne den Schlüssel (Schlüssel zwischen Prüfung und Sperre entfernt)'
s=$(grep -n '^write_file_atomically() *(' "$B" | cut -d: -f1); eval "$(sed -n "${s},/^)/p" "$B")"
eval "$(fn rewrite_env_key_locked)"
w="$D/v5"; mkdir -p "$w"; printf 'A=1\nB=2\n' > "$w/e"
rc=0; rewrite_env_key_locked "$w/e" K_NEU wert set || rc=$?
printf 'rc=%s Datei danach:\n' "$rc"; cat "$w/e"
