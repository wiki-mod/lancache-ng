#!/bin/bash
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; DEFAULT_INSTALL_DIR=/d; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }
echo "== 002 Zeichen"; lib <<'X'
for v in ok 'a$b' 'a`b' 'a"b' "a'b" 'a\b' 'a#b' 'a*b?[x]' $'a\nb' '' 'a b' 'a]b'; do env_value_is_safe "$v"; echo "[${v@Q}] $?"; done
X
echo "== 008 SOT"; lib <<'X'
for k in channel release ref source former retired; do echo "-- $k"; lancache_release_rows $k; done
for l in defaults state_dir_keys managed_secrets archive_compressors quickstart_volume_keys quickstart_path_keys quickstart_bundle_copies quickstart_volumes_kept secret_generators; do echo "-- $l"; lancache_sot_list $l runtime | sha256sum; done
for k in registry install_channel promote_lock_ref tag_final tag_prerelease tag_commit install_lock_tries; do ( lancache_sot_value $k release ); done; ( lancache_sot_value compose_file runtime ); ( lancache_sot_value defaults runtime ); echo $?; ( lancache_sot_list gibts runtime ); echo $?; ( lancache_sot_list registry release ); echo $?
prod_state_keys; managed_secret_env_keys; for k in $(prod_state_keys); do prod_state_subdir $k; done; runtime_defaults_list | sha256sum
X
echo "== 009 Geheimnis"; lib <<'X'
managed_secret_rows primary | head -3; ( generate_managed_secret GIBTS primary ); echo $?; r=$(lancache_sot_list managed_secrets runtime | head -1); set -- $r; v=$(generate_managed_secret $1 $3); echo "$? ${#v}"
X
echo "== 010 028"; lib <<'X'
for m in off kea dnsmasq-proxy dnsmasq-relay Kea x "" "off kea"; do is_valid_dhcp_mode "$m"; echo "[$m] $?"; done
for v in "a,b c" $'a\tb\nc' "" " , ," $'a\r,b'; do list_items_into q "$v"; printf '%s:' "${#q[@]}" "${q[@]@Q}"; echo; done
for v in "1.1.1.1, 2.2.2.2" "" "x y!" "pool.ntp.org"; do is_valid_dhcp_ntp_list "$v"; echo $?; done
mkdir -p /t/s/deploy/prod /t/p/deploy/prod; printf 'DNS_REPLICATION_ROLE=secondary\nDNS_SECONDARY_NAME=zwei\n' > /t/s/deploy/prod/.env; touch /t/p/deploy/prod/.env
for d in /t/s /t/p; do for e in "" "ssl,eigen, x" "primary,secondary" "eigen,eigen"; do compose_profiles_for $d/deploy/prod "$e"; done; for k in $(prod_state_keys); do ( prod_state_role_sub $k $d/deploy/prod/.env ); done; done; prod_state_role_sub PDNS_DATA_DIR ""; echo $?
sot_compose_env /t/p/deploy/prod/.env /srv/x | sort | sha256sum; sot_compose_env /t/s/deploy/prod/.env /srv/x | sort | sha256sum
X
echo "== 018 081 145"; lib <<'X'
for m in systemd openrc ""; do host_service_manager() { [[ -z $m ]] || echo $m; }; echo "-- [$m]"
for a in enable disable start stop restart status; do for u in "$STACK_UNIT" "$CONVERGE_TIMER_UNIT" "$AUTO_UPDATE_TIMER_UNIT" "$DOCKER_UNIT"; do host_unit_command $u $a; done; done
timeout() { shift; echo "RUN $*" >> /t/run; return ${RC:-0}; }; rc-update() { echo "RUN rc-update $*" >> /t/run; return ${RC:-0}; }; export -f timeout; run_without_operation_lock() { "$@"; }; let_units_start() { echo LUS >> /t/run; "$@"; }
for a in enable start disable stop; do : > /t/run; ( host_unit_action "$STACK_UNIT" $a ); echo "$a $?"; cat /t/run; done; ( RC=5; host_unit_action "$CONVERGE_TIMER_UNIT" start ); echo $?; ( RC=124; host_unit_action "$CONVERGE_TIMER_UNIT" start ); echo $?
: > /t/run; ( enable_stack_units; start_stack_units ); cat /t/run; unset -f timeout; done
X
echo "== 034 Dienstdateien"; lib <<'X'
prod_env_default() { case $1 in OPENRC_INIT_DIR) echo /t/init;; OPENRC_LOG_DIR) echo /t/log;; SYSTEMD_UNIT_DIR) echo /t/sys;; *) runtime_default_in "$(runtime_defaults_list)" $1;; esac; }
runtime_defaults_list() { printf '%s\n' "${RUNTIME_DEFAULTS_ROWS}" | sed 's|^OPENRC_INIT_DIR=.*|OPENRC_INIT_DIR=/t/init|;s|^SYSTEMD_UNIT_DIR=.*|SYSTEMD_UNIT_DIR=/t/sys|'; }
unit_setup_sh() { echo "/opt/x y/setup.sh"; }; systemctl() { :; }; mkdir -p /t/init /t/sys; umask 022
write_lancache_openrc_services "/opt/x y/dp"; write_lancache_systemd_units "/opt/x y/dp%"; cd /t; for f in init/* sys/*; do stat -c '%a %n' $f; sha256sum < $f; done; ls -A init sys | sort
host_service_manager() { echo openrc; }; stack_unit_install_dir; host_unit_exists "$STACK_UNIT"; echo $?; rm init/lancache; host_unit_exists "$STACK_UNIT"; echo $?; stack_unit_install_dir
X
echo "== 187 .env.local"; lib <<'X'
mkdir -p /t/l; echo A=1 > /t/l/.env.local; chmod 640 /t/l/.env.local; rename_lone_env_local /t/l; ls -A /t/l | grep -v lock; stat -c %a /t/l/.env; rename_lone_env_local /t/l; echo B=1 > /t/l/.env.local; rename_lone_env_local /t/l; cat /t/l/.env
X
echo "== 019 020 026"; lib <<'X'
host_package_manager() { echo $M; }; apt-get() { echo "apt-get $*"; [[ "$1" != update || ! ${U:-} ]]; }; dnf() { echo "dnf $*"; }; yum() { echo "yum $*"; }; yum-config-manager() { echo "ycm $*"; }; os_release_field() { echo fedora; }; rpm_installed_package_list() { :; }
for M in apt-get dnf yum; do ( install_packages grund a b ); echo $?; done; M=apt-get; ( U=1; install_packages grund a ) ; echo $?
for m in dnf yum; do ( install_docker_rpm $m ); echo $?; ( install_docker_rpm $m docker-compose-plugin ); done
for x in 0 1; do apt_package_available() { [[ $x = 1 ]]; }; package_name_for_tool dig; done
X
echo "== 024 DNS-Zonen"; lib <<'X'
for z in fritz.box a.fritz.box fritz.boxx lan x.lan firma.local 'bad name' _m.lan; do for f in "" "fritz.box firma.local"; do echo "$z [$f]: $(dns_upstream_zone_problem "$z" "lan home.arpa" "$f")"; done; done
X
echo "== 039 041 042 086 088"; lib <<'X'
for c in edge dev nightly latest stable x ""; do ( is_offered_channel "$c" ); echo $?; ( validate_lancache_image_channel "$c" ); echo $?; done
for t in v1.2.3 v1.2.3-rc.1 v1 sha-abc sha-$(printf 'a%.0s' {1..40}) latest ""; do ( validate_lancache_image_tag "$t" ); echo $?; done
DEFAULT_INSTALL_DIR=/t/i; mkdir -p /t/i/nightly/deploy/prod; touch /t/i/nightly/deploy/prod/docker-compose.yml; set_active_channel_dir /t/i/nightly; readlink /t/i/current /t/i/setup.sh; resolve_stack_dir /t/i; channel_active_stack; host_stack_dirs
for d in /t/i /t/i/nightly /t/i/x /t/i/nightly/x /t; do is_channel_layout_repo $d; echo "$d $?"; is_channel_root_dir $d; echo $?; done
confirm() { echo "FRAGE $*"; return ${NEIN:-0}; }
for c in latest nightly stable; do for ro in install secondary; do for NEIN in 0 1; do for k in "" 1; do echo "-- $c $ro nein=$NEIN bestaetigt=$k"; ( LANCACHE_IMAGE_CHANNEL=$c; LANCACHE_CHANNEL_CONFIRMED=$k; choose_lancache_channel latest $ro; echo "$LANCACHE_IMAGE_CHANNEL [$LANCACHE_CHANNEL_CONFIRMED]" ); echo $?; done; done; done; done
X
echo "== 059"; lib <<'X'
for rc in 0 1 2 3; do http_post_json() { local -n a=$1 b=$2; a=ANTWORT b=403; return $rc; }; ( kea_ctrl_send http://k/ u t '{}' ); echo "kea $?"; ( k=""; secondary_register_post k http://p tok n 1.1.1.1 false; echo "$k" ); echo "sec $?"; done
X
echo "== 063 163"; lib <<'X'
require_stack_env_file() { echo /t/x.env; }; resolve_stack_dir() { echo "D:$1"; }; for f in stack kea dns; do eval "reset_${f}_to_last_known_good_config() { echo $f; printf '<%s>' \"\$@\"; echo; }"; done
for a in "stack" "stack s1 --yes" "kea /x 5" "dhcp 5 -y" "dns /x lan 7" "pdns lan 7 --yes" "dns lan" "-y stack" "" "quatsch"; do echo "-- $a"; ( cmd_reset_to_last_known_good_config $a ) | cut -c1-90 | head -6; done
require_primary_dir() { echo "P $*"; }; die_if_env_local_sets() { :; }; begin_stack_change() { echo change; }; remove_env_key() { echo rm; }; set_env_key() { echo "set $1=$2"; }; stack_compose() { :; }; confirm() { echo "FRAGE $1"; return 1; }
for a in "" "/x" "/x --yes" "-y"; do echo "-- signin $a"; ( cmd_reset_sign_in $a ); echo $?; done
X
echo "== 072 090 091"; lib <<'X'
D=sha256:$(printf 'a%.0s' {1..64}); vars=$'V1 dns\nV2 ui'
for fall in gut text fehlt netz krumm; do for ch in latest nightly; do echo "-- $fall $ch"; ( docker() { case $fall in gut) echo $D;; text) printf 'Name: x\nMediaType: y\nDigest:    %s\n' $D;; fehlt) echo "ERROR: x: not found" >&2; return 1;; netz) echo "ERROR: timeout" >&2; return 1;; krumm) echo quatsch;; esac; }; lancache_channel_ref_pass ghcr.io:5000 w/l $ch "$vars" ); echo "$?"; done; done
host_arch_and_platform() { printf -v $1 x86_64; printf -v $2 linux/amd64; }; require_docker_buildx() { :; }
for f in gut fremd leer nov text textfremd; do docker() { local fmt=0; [[ "$*" != *--format* ]] || fmt=1; case $f:$fmt in gut:1) echo linux/amd64;; fremd:1) echo linux/arm64;; leer:1) echo;; nov:1) echo '<no value>/<no value>';; text*) printf 'Name: a\nManifests:\n  Platform:    linux/%s\n  Platform: unknown/unknown\n' $([[ $f = text ]] && echo amd64 || echo arm64);; *) printf '  Platform:    linux/amd64\n';; esac; }; echo "-- $f"; ( assert_resolved_image_tag_platform_supported r p v1 ); echo $?; done
printf 'LANCACHE_IMAGE_REGISTRY=r.io\n' > /t/y.env; lancache_image_refs_for_tag /t/y.env v1.2.3
X
echo "== 049 139 171"; lib <<'X'
for rc in 0 1 2 3; do ( stack_up() { return $rc; }; with_env_lock() { :; }; rollback_env_keys /d /d/.env IPs x ); echo "keys $rc -> $?"; ( stack_up() { return $rc; }; stack_compose() { :; }; echo "copied|v|/t/nix|x|1" > /t/rec; rollback_quickstart_migration /old /t/rec /neu /neu/.env ); echo "qs $rc -> $?"; done
resume_convergence() { echo resume; }; keep_convergence_paused() { echo behalten; }; print_recovery_help() { echo hilfe; }; dest=/t/dest install_dir=/d CONVERGENCE_PAUSED_BY="" CONVERGENCE_HINT=""
for rc in 0 1 2 3; do compose_stack_start() { echo "start wait=$2"; exit $rc; }; for st in 0 1; do for wr in 0 1; do for co in 0 1; do for up in 0 1; do stack_stopped=$st stack_was_running=$wr backup_in_update=$up; echo "-- rc$rc gestoppt$st lief$wr fertig$co update$up"; backup_cleanup 0 $co; echo $?; [[ $up = 1 ]] || { restore_cleanup 0 $co; echo $?; }; done; done; done; done; done
X
echo "== 165 080 076"; lib <<'X'
ask() { REPLY=${A[I]}; I=$((I+1)); echo "F: $1 [$2]"; }; ok() { [[ $1 != schlecht ]] || echo schlecht; }
for t in "a,b" none NONE "" "a a" "schlecht"; do A=("$t" x) I=0; ask_list --none none L "P" d lab ok; echo "= ${L[*]} (${#L[@]})"; A=("$t" y) I=0; ask_list L "P" d lab ok; echo "= ${L[*]}"; done
for t in y YES n No j; do A=("$t" n) I=0; if confirm Frage N; then echo ja; else echo nein; fi; A=("$t" n) I=0; Z=7; confirm_flag Z Frage Y; echo "Z=$Z"; done
dns_upstream_answers() { :; }; dns_upstream_server_problem() { :; }; for sc in all ALL Domains quatsch; do A=(y 9.9.9.9 $sc fritz.box fritz.box none none) I=0; prompt_dns_upstream "" "" "" "" lan; echo "$DNS_UPSTREAM_SERVERS|$DNS_UPSTREAM_ZONES|$DNS_UPSTREAM_UNSIGNED_ZONES"; done
X
echo "== 172 180 030"; lib <<'X'
mkdir -p /t/a/ein; echo hallo > /t/a/ein/f; mkdir -p /t/k; if declare -F archive_path > /dev/null; then a=$(archive_path /t/k/n); write_compressed_tar $a /t/a ein; else e=$(archive_compressor best); a=/t/k/n.tar.$e; write_compressed_tar $e $a /t/a ein; fi; echo $? $a; stat -c %a $a; tar -tf $a
( set -- https://gibts; _verify_healthz_endpoint proxy 127.0.0.1 ); echo $?
X
