#!/bin/bash
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }
echo "== B4 Pfade"
lib <<'X'
DEFAULT_INSTALL_DIR=/opt/lancache-ng; : > /t/leer.env; mkdir -p /t/q /t/s/deploy/prod; printf 'LISTEN_IP=1\n' > /t/q/.env; printf 'DNS_REPLICATION_ROLE=secondary\n' > /t/s/deploy/prod/.env
for d in deploy/prod deploy/prod/ /a/deploy/prod /a/xdeploy/prod /a/deploy/prod/x /t/q /t/s/deploy/prod "" . /; do for r in prod secondary quickstart; do install_dir_is $r "$d"; printf '%s %s %s; ' "$d" $r $?; done; ( secondary_name_of "$d" ); printf '%s\n' "$?"; (install_state_root "$d" /t/leer.env); done 2>&1
X

echo "== B3 C13 DHCP beim Update"
i=0; while IFS= read -r z; do i=$((i+1)); d=/t/st$i/deploy/prod; mkdir -p $d; printf 'IP_HTTP=192.0.2.5\nLANCACHE_STATE_DIR=/t/state\nLANCACHE_IMAGE_TAG=v1.2.3\n%b\n' "${z%%#*}" > $d/.env; [[ "$z" != *#* ]] || printf '%b\n' "${z#*#}" > $d/.env.local
echo "-- $z"; echo "D=$d" > /t/d; lib <<'X'
. /t/d; DEFAULT_INSTALL_DIR=/opt/lancache-ng
lancache_expected_image_pins() { printf -v "$1" %s v1.2.3; printf -v "$2" %s ""; }; write_lancache_image_refs() { :; }; assert_resolved_image_tag_platform_supported() { :; }; adopt_moved_config_prod_keys() { :; }; merge_retired_ui_settings() { :; }; migrate_legacy_ca() { :; }; set_compose_profiles() { :; }; ensure_secret_env_key() { :; }; require_lan_ip() { :; }; install_missing_tools() { :; }
eval "$(declare -f lancache_sot_value | sed '1s/lancache_sot_value/orig_sot/')"; lancache_sot_value() { [[ $1 != setup_required_repairs ]] || { echo IP_HTTP; return; }; orig_sot "$@"; }; note_strict_proxy_networks() { :; }
migrate_env_for_update "$D" 0
X
grep -E 'DHCP|UI_BIND' $d/.env | sort | sed 's/^/     /'; done <<'Z'
DHCP_MODE=disabled
DHCP_MODE=KEA
DHCP_MODE=1
DHCP_MODE=quatsch\nCOMPOSE_PROFILES=dhcp-proxy
DHCP_ENABLED=1
DHCP_MODE=dnsmasq-proxy\nDHCP_SUBNET_START=192.0.2.0\nDHCP_DNS_PRIMARY=192.0.2.9\nDHCP_PROXY_INTERFACE=eth0\nDHCP_NTP_SERVERS=1.2.3.4
DHCP_MODE=dnsmasq-proxy\nDHCP_SUBNET_START=192.0.2.7
DHCP_MODE=dnsmasq-proxy\nDHCP_DNS_SECONDARY=x
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_INTERFACE=a/b
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_ROUTER=x
DHCP_MODE=dnsmasq-proxy\nDHCP_NTP_SERVERS=a b
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_DOMAIN=-x
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_BOOT_FILENAME=a,b
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_BOOT_SERVER=x
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_PXE_BOOT_SERVER=1.2.3.4
DHCP_MODE=dnsmasq-proxy\nDHCP_PROXY_PXE_BOOT_SERVER=1.2.3.4\nDHCP_PROXY_PXE_BOOT_FILENAME_BIOS=a.pxe\nDHCP_PROXY_PXE_BOOT_FILENAME_UEFI=b.efi
DHCP_MODE=dnsmasq-relay
DHCP_MODE=dnsmasq-relay\nUPSTREAM_DHCP_IP=1.2.3.4\nDHCP_RELAY_LOCAL_ADDR=x
DHCP_MODE=Dnsmasq-Relay\nUPSTREAM_DHCP_IP=1.2.3.4\nDHCP_RELAY_LOCAL_ADDR=192.0.2.5
DHCP_MODE=kea\nDHCP_SUBNET_START=Muell\nUPSTREAM_DHCP_IP=1.2.3.4\nDHCP_NTP_SERVERS=a b
DHCP_MODE=off\nDHCP_SUBNET_START=1.2.3.0#DHCP_MODE=dnsmasq-relay\nUPSTREAM_DHCP_IP=9.9.9.9
Z
echo "== B6"; ( cd /t/repo; timeout 60 bash setup.sh restore < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | head -4; timeout 60 bash setup.sh restore </dev/null > /dev/null 2>&1; echo rc=$? )
echo "== B7"
for on in 0 1; do echo "AUTO_UPDATE_ENABLED=$on" > /t/au.env; for lage in frisch lief; do echo "-- on=$on $lage"; echo "L=$lage" > /t/l; lib <<'X'
. /t/l; ENV_FILE=/t/au.env; . /t/au.env; host_unit_exists() { :; }; host_unit_enabled() { [[ $L = lief ]]; }; host_unit_active() { [[ $L = lief ]]; }; host_unit_action() { echo "unit $*"; }; host_unit_name() { echo "$1"; }
if declare -f choose_snapshot > /dev/null; then reconcile_auto_update_timer_state "$ENV_FILE"; elif [[ $AUTO_UPDATE_ENABLED = 1 ]]; then host_unit_action "$AUTO_UPDATE_TIMER_UNIT" enable; host_unit_action "$AUTO_UPDATE_TIMER_UNIT" start; fi
X
done; done
