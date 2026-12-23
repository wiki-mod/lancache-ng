#!/bin/bash
# Units: Lauf aus current (alt/neu gleich) und aus einem Kanalordner
set -uo pipefail
for v in alt neu; do for wo in current latest; do
  r=/w/$v-$wo; mkdir -p $r
  {
    echo 'die() { echo "$*" >&2; exit 1; }; systemctl() { :; }; runtime_defaults_list() { :; }'
    echo "runtime_default_in() { case \$2 in SYSTEMD_UNIT_DIR|OPENRC_INIT_DIR) echo $r ;; *) echo 5 ;; esac; }"
    echo 'PROD_STACK_REL=deploy/prod DOCKER_UNIT=docker.service OPENRC_DOCKER_SERVICE=docker'
    grep -E '^(readonly )?(STACK_UNIT|CONVERGE_[A-Z]*_UNIT|AUTO_UPDATE_[A-Z]*_UNIT|OPENRC_[A-Z_]*SERVICE)=' /$v/setup.sh
    awk '/^(unit_setup_sh|write_lancache_openrc_services|write_lancache_systemd_units)\(\)/{p=1} p{print} /^}$/{ if(p && prev!="") {n++}; if(p && !h) p=0} {if($0 ~ /<<EOF/)h=1; if($0=="EOF")h=0; prev=$0}' /$v/setup.sh
    echo "SCRIPT_DIR=/opt/lancache-ng/$wo; write_lancache_systemd_units /opt/lancache-ng/current/deploy/prod; write_lancache_openrc_services /opt/lancache-ng/current/deploy/prod"
  } > /w/$v-$wo.sh
  bash /w/$v-$wo.sh || echo "rc=$? $v $wo"
  echo "$v aus $wo: $(ls $r | wc -l) Dateien, setup.sh-Pfade: $(grep -rhoE '/opt/lancache-ng/[a-z]+/setup.sh' $r | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
done; done
diff -r /w/alt-current /w/neu-current && echo "alt und neu aus current: byte-gleich"
diff -r /w/neu-current /w/neu-latest && echo "neu: aus current und aus latest byte-gleich"
