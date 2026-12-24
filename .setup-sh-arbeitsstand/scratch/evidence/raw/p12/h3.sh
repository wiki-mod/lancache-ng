#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; DEFAULT_INSTALL_DIR=/d; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }

cat > /t/s.sh <<'Y'
. /t/repo/lib.sh
SETTINGS_FILE=/t/x/.env; keep_convergence_paused() { :; }
put_settings_back() { sleep "${WARTE}"; mv -f -- "${SETTINGS_COPY}" "${SETTINGS_FILE}"; }
on_exit settings_exit; work_path SETTINGS_COPY /t/x/.env.before.XXXXXX; echo alt > "${SETTINGS_COPY}"; echo neu > /t/x/.env; SETTINGS_COMPLETE=0
trap > /t/x/traps; exit 4
Y
cat > /t/lauf.py <<'Y'
import subprocess,sys,time,os,signal
ziel,sig,w=sys.argv[1],getattr(signal,'SIG'+sys.argv[2]),sys.argv[3]
p=subprocess.Popen(['bash','/t/s.sh'],start_new_session=True,env=dict(os.environ,WARTE=w),stdin=subprocess.DEVNULL)
time.sleep(1)
if ziel=='gruppe': os.killpg(p.pid,sig)
elif ziel=='eltern': os.kill(p.pid,sig)
print('rc',p.wait(),flush=True)
Y
mkdir /t/x; which python3 >/dev/null || echo KEIN PYTHON
for z in "gruppe INT" "gruppe TERM" "gruppe HUP" "eltern TERM" "eltern INT" "ohne INT"; do rm -rf /t/x; mkdir /t/x; echo "-- $z"; python3 /t/lauf.py $z 2 2>&1 | sed 's/\x1b\[[0-9;]*m//g'; echo "   .env=$(cat /t/x/.env) Kopien: $(grep -l alt /t/x/.env* | tr '\n' ' ')"; done
echo "== H15"; lib <<'X'
runtime_env_file_for_install_dir() { echo $1/.env; }; compose_stack_available() { :; }; stack_compose() { shift 2; case "$*" in "ps -q") [[ $L != fehler ]] || return 3; [[ $L = nein ]] || echo c1;; stop) echo "STOP" >&2; [[ $L != stopfehler ]] || return 5;; esac; }
for L in ja nein fehler stopfehler; do ( stack_was_running=0 stack_stopped=0; stop_stack_noting_state /d; echo "$L lief=$stack_was_running gestoppt=$stack_stopped" ); echo "noting $L rc $?"; for w in 0 1; do ( stack_stopped=1; restore_run_state_after_migration /d 0 $w; echo "gestoppt=$stack_stopped" ); echo "nach Umzug $L lief=$w rc $?"; done; done
X
echo "== H15b Volumes, Quickstart"; lib <<'X'
runtime_env_file_for_install_dir() { echo $1/.env; }; compose_stack_available() { :; }; compose_config_value() { echo proj; }; compose_project_volumes() { echo v2; }
docker() { [[ $1 = inspect ]] && echo "v1-${!#}"; }
stack_compose() { local d=$1; shift 2; case "$*" in *ps*) echo "ARGS $*" >&2; [[ $L != fehler ]] || return 3; echo c1;; stop) echo "STOP $d" >&2; [[ $L != fehler ]] || return 5;; *) echo "SONST $*" >&2; return 7;; esac; }
for L in gut fehler; do ( compose_volume_names /d ); echo "volumes $L rc $?"; touch /t/rec; ( rollback_quickstart_migration /old /t/rec /neu /neu/.env; echo "Rueckweg $L Status $?" ); echo "rollback $L rc $?"; done
X
