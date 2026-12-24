#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; DEFAULT_INSTALL_DIR=/d; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }

echo "== H1 Automatik mit .env.local"; lib <<'X'
mkdir /t/a; cd /t/a; echo DHCP_MODE=kea > .env; echo DHCP_MODE=off > .env.local
( set_env_key_unless_default DHCP_MODE dnsmasq-proxy off /t/a/.env ); echo "rc $?"; cat .env
echo "PW=__X" > .env; echo "PDNS_API_KEY=" > .env.local; ( ensure_secret_env_key PDNS_API_KEY /t/a/.env stack ); echo "Geheimnis rc $?"
X
echo "== H2 update-ip"; lib <<'X'
mkdir -p /t/b; cd /t/b; echo IP_HTTP=192.168.1.1 > .env; echo IP_HTTP=192.168.1.2 > .env.local
for v in 192.168.1.1 192.168.1.2 192.168.1.3; do ( require_env_changes_apply /t/b/.env IP_HTTP=$v ); echo "Eingabe $v rc $?"; done
X
echo "== H3 Quickstart"; lib <<'X'
mkdir -p /t/q /t/ziel; echo IP_HTTP=192.168.1.1 > /t/q/.env; echo CACHE_MEM_MB=5 > /t/q/.env.local; PROD_STACK_DIR=/t/ziel
restore_quickstart_mounts() { echo "WEITER ohne Meldung"; exit 9; }; begin_stack_change() { :; }
( migrate_quickstart_install /t/q ); echo "rc $?"
X
echo "== H4 Bündel"; lib <<'X'
mkdir -p /t/l; printf 'IP_HTTP=1.2.3.4\nUI_AUTH/PASSWORD=geheim1\nPDNS_API_KEY="geheim2" # k\nexport KEA_CTRL_TOKEN=geheim3 # kommentar\nDDNS_TSIG_KEY='"'"'geheim4'"'"'\n' > /t/l/.env
echo "-- Datei"; logbundle_redact_env_file /t/l/.env; echo "-- Liste"; logbundle_collect_secret_values /t/l/.env
X
echo "== H5 Rückweg"; lib <<'X'
rollback_unstarted_update() { echo "RUECKWEG"; return 1; }; resume_convergence_at_exit() { echo "nur Timer"; return $1; }; stack_services_into() { return 1; }; _UPDATE_ENV_FILE=/x
( on_exit rollback_unstarted_update; [[ $(type perform_stack_update_flow) != *'on_exit resume_convergence_at_exit;
    turn_current'* ]] || on_exit resume_convergence_at_exit; apply_stack_update_ordered /d ); echo "rc $?"
( stack_services_into() { all_services=(ui dns); }; stack_update_step() { return 1; }; run_rollback() { echo "Rollback einmal"; }; on_exit rollback_unstarted_update; apply_stack_update_ordered /d || exit 5 ); echo "rc $?"
X
echo "== H6 Signal im Rückweg"; lib <<'X'
cat > /t/s.sh <<'Y'
. /t/repo/lib.sh
h() { sleep 1.5; echo "Rueckweg fertig"; return $1; }
on_exit h; work_path F /t/arbeit.XXXX; exit 4
Y
for sig in TERM INT; do bash /t/s.sh & p=$!; sleep 0.8; kill -$sig $p; wait $p; echo "$sig rc $?"; ls /t | grep arbeit; rm -f /t/arbeit*; done; bash /t/s.sh; echo "ohne Signal rc $?"; ls /t | grep arbeit
X
echo "== H7 Secondary"; lib <<'X'
is_prod_stack_path() { return 1; }; N=dns; R=true; docker() { case "$1" in ps) echo "c1|/t/alt";; inspect) echo "$(cat /t/r) /$(cat /t/n)";; stop) echo "stop $2" >&2; [[ ! -e /t/abbruch ]] || { rm /t/abbruch; return 137; }; echo false > /t/r;; rename) echo "rename $3" >&2; echo "$3" > /t/n;; start) echo start >&2; echo true > /t/r;; esac; }
echo true > /t/r; echo dns > /t/n; old_secondary_act stop /t/alt; echo "rc $? $(cat /t/n) laeuft=$(cat /t/r)"
echo true > /t/r; echo dns > /t/n; touch /t/abbruch; old_secondary_act stop /t/alt; echo "Abbruch rc $? $(cat /t/n) laeuft=$(cat /t/r)"; old_secondary_act stop /t/alt; echo "2. Lauf rc $? $(cat /t/n) laeuft=$(cat /t/r)"; old_secondary_act start /t/alt; echo "zurueck rc $? $(cat /t/n) laeuft=$(cat /t/r)"
X
echo "== H8 Hilfe"; for a in "install --help" "openrc-loop --help" "frei --help"; do for z in /t/o /dev/full; do ( cd $T/repo; timeout 20 bash ./setup.sh $a > $z 2>$T/e < /dev/null; echo "$a > $z rc $?; Zeilen $(wc -l < $T/o)"; head -c 300 $T/e ); done; done
echo "== H9 Tageslauf"; lib <<'X'
date() { case "$*" in +%s) echo $JETZT;; +%Y-%m-%d) command date -d @$JETZT +%Y-%m-%d;; *) command date "$@";; esac; }; daily_run_file() { echo /t/stamp; }
p() { export TZ=$1; JETZT=$2; touch -d @$3 /t/stamp; d=$( daily_run_delay ) || { echo "$1 rc $?"; return; }; echo "$1 jetzt $(command date -d @$2 '+%F %T') letzter $(command date -d @$3 '+%F %T') -> $d s = $(command date -d @$(($2+d)) '+%F %T')"; }
p America/Santiago 1788652800 1788652800; p America/Santiago 1788667200 1788652800; p America/Santiago 1788680000 1788680000; p Europe/Berlin 1798150000 1798150000; p Europe/Berlin 1774746000 1774746000; p Europe/Berlin 1792886400 1792886400; p Asia/Kathmandu 1798150000 1798150000; p UTC 1798150000 1798000000
X
echo "== H10 compose up"; lib <<'X'
resolve_stack_dir_checked() { echo /d; }; runtime_env_file_for_install_dir() { echo /d/.env; }; hold_operation_lock_for_start() { printf 'SPERRE '; }; stack_up() { echo "stack_up $*"; }; stack_compose() { echo "compose $*"; }
for a in "up -d" "up -d --timeout 30" "up -dt 30" "up --pull always -d" "up -d dns" "up -d --timeout 30 dns" "up --timeout" "up --timeout=5" "ps -a" "up"; do printf '%-26s ' "$a"; cmd_compose /d $a; done
X
echo "== H11 IPs"; lib <<'X'
choose_bind_ip() { [[ $1 != A ]] || A=10.0.0.2; echo "gefragt $1"; }; require_lan_ip() { :; }; require_free_binds() { :; }; A=10.0.0.1 B=10.0.0.2; L=(x)
( choose_lan_binds A B L o ); echo "rc $?"
X
echo "== H12 Meldung und Vorlage"; lib <<'X'
mkdir /t/e; keep_convergence_paused() { :; }; SETTINGS_FILE=/t/e/.env SETTINGS_COPY=/t/e/kopie SETTINGS_OVERRIDE_COPY=/t/e/over SETTINGS_COMPLETE=0; touch /t/e/over; mkdir -p /t/e/.env.local/x; echo a > /t/e/kopie; settings_exit 1; echo "rc $?"
mkdir -p /t/g/deploy/prod /t/z; cd /t/g; echo A=1 > deploy/prod/.env; git init -q .; git config user.email a@b; git config user.name a; git add -f .; git commit -qm a; git_tracks_env() { :; }
for i in "A=1" "A=2"; do echo $i > /t/z/.env; echo B=1 > /t/z/.env.local; ( keep_tracked_env /t/z /t/g/deploy/prod ); echo "$i rc $? $(ls -A /t/z | tr '\n' ' ')"; done
git() { return 128; }; echo A=1 > /t/z/.env; ( keep_tracked_env /t/z /t/g/deploy/prod ); echo "git kaputt rc $?"
X
