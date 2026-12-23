#!/bin/bash
# systemd-Dateien alt/neu im Normalfall und neu mit Leer- und Prozentzeichen; Pruefung mit systemd-analyze
set -uo pipefail
bau() { # $1 Fassung
  { echo 'die() { echo "die: $*" >&2; exit 1; }; systemctl() { :; }; runtime_defaults_list() { :; }'
    echo 'runtime_default_in() { case $2 in SYSTEMD_UNIT_DIR) echo $OUT;; *CALENDAR) echo daily;; *SPREAD) echo 1h;; *) echo 5;; esac; }; prod_env_default() { runtime_default_in "" "$1"; }'
    echo 'PROD_STACK_REL=deploy/prod'
    grep -aE '^(readonly )?(STACK_UNIT|CONVERGE_[A-Z]*_UNIT|AUTO_UPDATE_[A-Z]*_UNIT|DOCKER_UNIT)=' $1
    for f in systemd_word unit_setup_sh write_lancache_systemd_units stack_unit_install_dir host_service_manager_x; do awk -v f="$f() {" '$0==f{p=1} p{print} p&&/<<EOF/{h=1} p&&$0=="EOF"{h=0} p&&!h&&/^}$/{exit}' $1; done; } ; }
bau /q/alt/setup.sh > /tmp/alt.sh; bau /q/neu-e2/setup.sh > /tmp/neu.sh
P=/opt/lancache-ng/current/deploy/prod; mkdir -p $P /tmp/a /tmp/n; SRC=/opt/lancache-ng/current; touch $SRC/setup.sh; chmod 755 $SRC/setup.sh
(SCRIPT_DIR=$SRC; OUT=/tmp/a; . /tmp/alt.sh; write_lancache_systemd_units $P); (SCRIPT_DIR=$SRC; OUT=/tmp/n; . /tmp/neu.sh; write_lancache_systemd_units $P)
echo "== Normalpfad alt gegen neu"; diff -r /tmp/a /tmp/n
printf '[Service]\nExecStart=/bin/true\n' > /etc/systemd/system/docker.service
for W in "/opt/mit leer/ng" "/opt/hundert%i/ng" '/opt/geld$HOME/ng'; do
  mkdir -p "$W/deploy/prod"; printf '#!/bin/bash\nprintf "%%s|" "$@" > /tmp/arg\n' > "$W/setup.sh"; chmod 755 "$W/setup.sh"
  (SCRIPT_DIR="$W"; OUT=/etc/systemd/system; . /tmp/neu.sh; write_lancache_systemd_units "$W/deploy/prod")
  echo "== $W"; grep -h '^ExecStart\|^Working' /etc/systemd/system/lancache.service
  systemd-analyze verify /etc/systemd/system/lancache.service /etc/systemd/system/lancache-converge.service 2>&1 | grep -i lancache; echo "verify rc=${PIPESTATUS[0]}"
done
