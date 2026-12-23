#!/bin/bash
# Echtes OpenRC: Dienste schreiben, Docker-Stopp, Tick, Stopp von Hand, Pfad mit Leerzeichen, Zeitplan
set -uo pipefail
mkdir -p /w /run/openrc /run/lancache-ng; touch /run/openrc/softlevel; printf 'default\n' > /run/openrc/softlevel
S=/n/setup.sh
F='systemd_word unit_setup_sh write_lancache_openrc_services stack_stopped_by_hand cmd_converge_tick daily_run_file daily_run_mark daily_run_delay host_unit_active host_unit_exists openrc_service_for_unit stack_unit_install_dir'
{
  echo 'die() { echo "die: $*" >&2; exit 1; }; print_skip() { echo "    ↷ $*"; }; print_error() { echo "    ✗ $*"; }; print_warn() { echo "    ⚠ $*"; }'
  echo 'host_service_manager() { echo openrc; }; runtime_defaults_list() { :; }; prod_env_default() { case $1 in OPENRC_INIT_DIR) echo /etc/init.d;; OPENRC_LOG_DIR) echo /var/log;; *) echo 5;; esac; }; runtime_default_in() { prod_env_default "$2"; }'
  echo 'try_operation_lock() { :; }; resolve_stack_dir() { echo "$1"; }; runtime_env_file_for_install_dir() { echo "$1/.env"; }; cmd_converge_reconcile() { :; }; host_unit_command() { echo "rc-service lancache $2"; }; host_unit_name() { echo lancache; }'
  echo 'host_unit_action() { echo "    Dienst: $1 $2"; rc-service lancache "$2" > /dev/null 2>&1; }; stack_compose() { cat /w/container 2>/dev/null; :; }; cmd_compose() { echo "    compose ${*:2}"; echo c1 > /w/container; }'
  echo 'PROD_STACK_REL=deploy/prod'
  grep -E '^(readonly )?(STACK_UNIT|CONVERGE_[A-Z]*_UNIT|AUTO_UPDATE_[A-Z]*_UNIT|DOCKER_UNIT|OPENRC_[A-Z_]*SERVICE|STACK_STOPPED_BY_DOCKER)=' $S
  for f in $F; do awk -v f="$f() {" '$0==f{p=1} p{print} p&&/<<EOF/{h=1} p&&$0=="EOF"{h=0} p&&!h&&/^}$/{exit}' $S; done
} > /w/fn.sh
bash -n /w/fn.sh || exit 1; . /w/fn.sh
printf '#!/sbin/openrc-run\nstart() { ebegin docker; eend 0; }\nstop() { ebegin docker; eend 0; }\n' > /etc/init.d/docker; chmod 755 /etc/init.d/docker
st() { echo "  $1: docker=$(rc-service docker status 2>&1 | sed 's/.*: //') lancache=$(rc-service lancache status 2>&1 | sed 's/.*: //') marke=$([[ -e /run/lancache-ng/stopped-by-docker ]] && echo ja || echo nein) container=$([[ -s /w/container ]] && echo ja || echo nein)"; }
for wo in "/opt/lancache-ng/current" "/opt/mit leer/ng"; do
  D="$wo/deploy/prod"; mkdir -p "$D"; touch "$D/.env" "$D/docker-compose.yml"; rm -f /w/container /w/aufruf
  cat > "$wo/setup.sh" <<'X'
#!/bin/bash
printf '%s|' "$@" >> /w/aufruf; echo >> /w/aufruf
case "$3" in up) echo c1 > /w/container;; down) rm -f /w/container;; esac
X
  chmod 755 "$wo/setup.sh"; SCRIPT_DIR="$wo"
  write_lancache_openrc_services "$D"
  echo "== $wo; zurueckgelesen: [$(stack_unit_install_dir)]"
  rc-service docker start > /dev/null 2>&1; rc-service lancache start > /dev/null 2>&1; st "gestartet"
  cat /w/aufruf | sed 's/^/    Aufruf /'
  rc-service docker stop > /dev/null 2>&1; st "docker stop"
  cmd_converge_tick "$D"; st "Tick bei gestopptem Docker"
  rc-service docker start > /dev/null 2>&1; st "docker start"
  cmd_converge_tick "$D"; st "Tick danach"
  rc-service lancache stop > /dev/null 2>&1; st "lancache stop von Hand"
  cmd_converge_tick "$D"; st "Tick danach"
  rc-service lancache start > /dev/null 2>&1; rc-service docker restart > /dev/null 2>&1; sleep 2; st "docker restart"
done
echo "== Zeitplan"; rm -f /var/log/lancache-auto-update.stamp
echo "  erster Start: $(daily_run_delay) s, Mitternacht in $(( $(date -d "$(date -d "@$(( $(date +%s) + 86400 ))" +%Y-%m-%d) 00:00" +%s) - $(date +%s) )) s"
touch -d "$(date -d "@$(( $(date +%s) - 90000 ))" +'%Y-%m-%d %H:%M:%S')" /var/log/lancache-auto-update.stamp; echo "  Lauf verpasst: $(daily_run_delay) s"
daily_run_mark; a=$(daily_run_delay); echo "  nach dem Lauf: $( ((a > 0)) && echo 'wartet bis Mitternacht' || echo "$a")"
grep -n 'depend' -A1 /etc/init.d/lancache-converge | sed 's/^/  /'
