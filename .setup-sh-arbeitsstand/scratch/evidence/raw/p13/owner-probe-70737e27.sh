#!/bin/bash
# Lädt alle Funktionen einer Fassung (ohne Befehlsteil) und prüft die geänderten Stellen.
v="$1"; cd /w || exit 9
n=$(grep -n '^# What: maps old command spellings' "setup_$v.sh" | cut -d: -f1)
head -n $((n-1)) "setup_$v.sh" > /tmp/setup.sh
source /tmp/setup.sh
SCRIPT_DIR=/w; load_script_dir_sot; ensure_default_install_dir
grep -oE '^(CHANNEL|DEFAULT)_[A-Z_]*' /dev/null
echo "== Adressen"
rows=$'10.77.0.2 24 eth0\n10.78.0.3 16 eth1'
if [[ $v = alt ]]; then awk '{ print "    " $1 "/" $2 " dev " $3 }' <<< "$rows"; else print_host_addresses "$rows"; fi
echo "== LAN-Zonen"
for e in "" "a.lan" "a.lan,b.lan,c.lan"; do
  if [[ $v = alt ]]; then lan=home.lan; lan="${lan}${e:+ ${e//,/ }}"; else list_items_into z "home.lan $e"; lan="${z[*]}"; fi; echo "[$lan]"; done
echo "== NTP-Liste"
for l in "" "192.0.2.1" "192.0.2.1, ntp.example.org" ",,192.0.2.1 ,," "a b" $'x\t,y' "bad_name" "192.0.2.1,-x" "300.1.1.1,ok" ", ,"; do if is_valid_dhcp_ntp_list "$l"; then echo "ok [$l]"; else echo "nein [$l]"; fi; done
echo "== OS-Name"
for os_name in "Debian GNU/Linux 13" " x" "x " " "; do
  if [[ $v = alt ]]; then os_name="${os_name# }"; os_name="${os_name% }"; else trim_blanks os_name; fi; echo "[$os_name]"; done
echo "== Zustandsordner"
mkdir -p /tmp/i; for t in "" "SYSLOG_NG_LOG_DIR=" "SYSLOG_NG_LOG_DIR=/x/y"; do
  printf 'LANCACHE_STATE_DIR=/srv/s\n%s\n' "$t" > /tmp/i/.env; LANCACHE_STATE_DIR=/srv/s ENV_FILE=/tmp/i/.env
  if [[ $v = alt ]]; then
    ns=$(prod_env_default STATE_SUBDIR_NTP); ntp="$LANCACHE_STATE_DIR/$ns"
    ss=$(prod_env_default STATE_SUBDIR_SYSLOG_NG); sl=$(get_env_var SYSLOG_NG_LOG_DIR "$ENV_FILE" nonempty); [[ -n $sl ]] || sl="$LANCACHE_STATE_DIR/$ss"
  else ntp=$(prod_state_dir_for_key NTP_DATA_DIR "" "$LANCACHE_STATE_DIR"); sl=$(prod_state_dir_for_key SYSLOG_NG_LOG_DIR "$ENV_FILE" "$LANCACHE_STATE_DIR"); fi
  echo "[$ntp] [$sl]"; done
echo "== Kea-Snapshots"
kea_dir=/tmp/kea; for id in 100 200 300; do mkdir -p $kea_dir/config-snapshots/$id; done; mkdir -p $kea_dir/config-snapshots/.staging
echo '{"n":1}' > $kea_dir/config-snapshots/100/dhcp4.json; echo '{"n":2}' > $kea_dir/config-snapshots/200/dhcp4.json
if [[ $v = alt ]]; then
  # ui-Mount laut deploy/prod/docker-compose.yml: SOT_KEA_DATA_DIR
  compose_config_value() { prod_env_default KEA_DATA_DIR; }
  root=$(kea_snapshot_host_dir /tmp/i /tmp/i/.env $kea_dir); file=dhcp4.json; list_kea_snapshot_ids "$root"
else root="$kea_dir/$(sot_dir_below KEA_CONFIG_SNAPSHOT_DIR KEA_DATA_DIR)"; file=$(prod_env_default KEA_CONFIG_SNAPSHOT_FILE); list_kea_snapshot_ids "$root" "$file"; fi
echo "$root"; cat "$root/200/$file"
echo "== ui-Snapshots"
for k in DNS_SNAPSHOT_DIR STACK_SNAPSHOT_DIR; do
  if [[ $v = alt ]]; then u=$(prod_env_default UI_DATA_DIR); d=$(prod_env_default $k); echo "${d#"$u"/}"; else sot_dir_below $k UI_DATA_DIR; fi; done
echo "== falsche Basis"
if [[ $v = neu ]]; then ( sot_dir_below DNS_SNAPSHOT_DIR KEA_DATA_DIR ) >&2; echo "rc=$?" >&2; fi
