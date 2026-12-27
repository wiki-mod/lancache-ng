#!/bin/bash
# Lädt die echten Funktionen aus $1 und ruft sie mit Ersatz für Docker, SOT und Netz auf.
set -uo pipefail
S="$1"
f() { awk -v f="$2" '$0 ~ "^"f"\\(\\) *[{(]"{p=1} p{print} p&&/^[})]/{exit}' "$1"; }
for n in list_items_into lines_joined list_has foreign_binds_into free_bind_ip_into compose_profiles_for \
  assert_prebuilt_image_platform_supported assert_resolved_image_tag_platform_supported lancache_channel_image_refs \
  restore_move_unarchived_files_aside env_key_is_secret; do
  t=$(f "$S" "$n"); [[ -n "$t" ]] || { echo "FEHLT $n"; exit 9; }; eval "$t"
done
print_ok() { echo "ok: $*"; }; print_warn() { echo "warn: $*"; }; print_step() { :; }; print_error() { echo "err: $*"; }
die() { echo "die: $*"; exit 1; }
utc_stamp() { echo STAMP; }
yes_no_or_die() { shift; "$@"; }
echo "== foreign_binds_into"
fb() { local -a out=(); foreign_binds_into out "$@"; printf '[%s]' "${out[@]}"; echo; }
O=$'10.0.0.2 53/udp\n10.0.0.2 80/tcp\n'
fb "" "$O" "10.0.0.2 53/udp" "10.0.0.2 8/tcp" "10.0.0.2 80/tcp"
fb "" "" "10.0.0.2 53/udp"
fb 10.0.0.3 "$O" "10.0.0.2 53/udp" "10.0.0.2 80/tcp"
fb 10.0.0.2 $'10.0.0.2 53/udp\n' "10.0.0.9 53/udp" "10.0.0.9 53/tcp"
fb "" "10.0.0.2 53/udp" "10.0.0.2 53/udp" "0.0.0.2 53/udp"
echo "== free_bind_ip_into"
host_ipv4_addresses() { printf '10.0.0.2 eth0\n10.0.0.3 eth0\n10.0.0.4 eth0\n'; }
port_holders_into() { local -n r="$1"; shift; r=""; local b; for b in "$@"; do [[ "$b" != "10.0.0.3 "* || "${H:-0}" = 0 ]] || r="held"; done; }
prod_env_default() { case "$1" in LOOPBACK_BIND_IP) echo 127.0.0.1;; SECONDARY_LOOPBACK_CANDIDATES) echo 3;; DNS_REPLICATION_ROLE) echo primary;; DNS_REPLICATION_ROLE_SECONDARY) echo secondary;; *) echo x;; esac; }
fr() { local r=""; free_bind_ip_into r "$@"; echo "[$r]"; }
alle=("10.0.0.2 53/udp" "10.0.0.3 53/udp" "10.0.0.4 80/tcp"); mv1=("10.0.0.2 53/udp")
fr 10.0.0.2 alle mv1 ""
mv2=("10.0.0.2 80/tcp"); fr 10.0.0.2 alle mv2 ""; H=1 fr 10.0.0.2 alle mv2 ""
alle=("10.0.0.2 53/udp" "10.0.0.3 53/udp" "10.0.0.4 53/udp"); fr 10.0.0.2 alle mv1 "" 1
fr 10.0.0.2 alle mv1 "" 0
echo "== compose_profiles_for"
stack_role_name() { [[ "$1" = sec ]] && echo secondary || echo primary; }
for e in "" "a" "a,a,b" "a, b a" "primary,x" "dhcp-kea,logging,mon,monitor,mon" "secondary,ssl" ",,"; do
  for d in pri sec; do printf '%s|%s -> ' "$d" "$e"; compose_profiles_for "$d" "$e"; done; done
echo "== platform"
for P in "[linux/amd64, linux/arm64]" "[linux/amd64]" "[linux/amd64,linux/arm64]" "linux/amd64 linux/arm64" "[linux/arm64/v8]"; do
  for h in linux/amd64 linux/arm64 linux/arm; do
    lancache_sot_value() { echo "$P"; }
    host_arch_and_platform() { printf -v "$1" %s "${h#*/}"; printf -v "$2" %s "$h"; }
    printf '%s in %s: ' "$h" "$P"; ( assert_prebuilt_image_platform_supported ); done; done
echo "== tag platform"
require_docker_buildx() { :; }; lancache_image_name() { echo "$1/$2/$3:$4"; }
docker() { [[ "$*" = *--format* ]] && { echo "Name: x"; return; }; printf 'Platform: %s\n' $Q; }
for Q in "linux/amd64 linux/arm64/v8" "linux/amd64" "linux/s390x unknown/unknown linux/ppc64le" "linux/armv7"; do
  for h in linux/amd64 linux/arm64; do host_arch_and_platform() { printf -v "$1" %s "${h#*/}"; printf -v "$2" %s "$h"; }
  printf '%s in %s: ' "$h" "$Q"; ( assert_resolved_image_tag_platform_supported r p v1; echo "rc $?" ); done; done
echo "== kanal"
lancache_stack_pointer_channel_for() { echo "$1"; }; resolve_lancache_image_registry() { echo r; }; resolve_lancache_image_prefix() { echo p; }
lancache_image_ref_vars() { echo v; }; is_experimental_channel() { return 1; }; lancache_promote_lock_held() { return 1; }; sleep() { :; }
C=/tmp/c; lancache_sot_value() { case "$1" in install_lock_tries) echo 2;; install_lock_poll_seconds) echo 0;; *) echo ref;; esac; }
lancache_channel_ref_pass() { local n; n=$(cat $C); echo $((n+1)) > $C; if (( n % 2 )); then printf '%b' "$B2"; else printf '%b' "$B1"; fi; }
for paar in 'A=1\nB=2|A=1\nB=2' 'A=1\nB=2|A=1\nB=3' 'A=1\nB=22|A=1\nB=2' 'A=1|A=2' 'A=1\nB=2|B=2\nA=1'; do
  echo 0 > $C; B1="${paar%%|*}" B2="${paar#*|}"; echo "- $paar"; ( lancache_channel_image_refs "" latest 2>&1 ); done
echo "== restore aside"
CHANNEL_STACK_FILES=(.env .env.local docker-compose.override.yml compose.override.yml)
for M in "/o/docker-compose.override.yml" "/o/docker-compose.override.yml.x" $'/o/.env\n/o/compose.override.yml\n/o/docker-compose.override.yml' "/x/o/docker-compose.override.yml" ""; do
  w=$(mktemp -d); mkdir -p $w/arch $w/inst; touch $w/arch/.env $w/inst/{.env,.env.local,docker-compose.override.yml,compose.override.yml}
  stack_settings_dir() { echo "$1"; }; printf '%s\n' "$M" > $w/m
  echo "- $M"; ( restore_move_unarchived_files_aside $w/arch $w/inst /o $w/m ) | sed "s#$w#W#g"; ls -A $w/inst; done
echo "== DHCP-Weg"
is_valid_dhcp_mode() { [[ "$1" =~ ^(off|kea|dnsmasq-proxy|dnsmasq-relay)$ ]]; }
block=$(sed -n '/^    if \[\[ "\${dhcp_mode}" = "1" \]\]; then/,/^    fi/p' "$S"); [[ -n "$block" ]] || exit 9
for p in "" dhcp-proxy "a,dhcp-kea" "dhcp-kea,dhcp-proxy" "xdhcp-kea" "dhcp-kea-x" "a, dhcp-kea"; do for en in 0 1; do for m in "" 1 kea quatsch; do
  dhcp_mode="$m" compose_profiles="$p" dhcp_enabled="$en"; profile_list=(); eval "$block"; echo "[$p] $en [$m] -> $dhcp_mode"; done; done; done
