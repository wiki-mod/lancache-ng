#!/bin/bash
# U-07 J-39: Sperre, Konvergenzpause, Unit-Start; A = Code in nightly, B = Code in latest
set -uo pipefail
G() { /usr/bin/git -c user.name=p -c user.email=p@p -c safe.directory='*' "$@" ; }
export GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z
mkdir -p /w/o && cd /w/o && G init -q -b master .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/p09-u05/j31/bm.yml .github/yaml/build-manifest.yml; cp ${B:?} setup.sh; chmod 755 setup.sh; cp /p/p09-u05/j31/prod-compose.yml deploy/prod/docker-compose.yml
sed -i "s/SETUP_HEALTH_WAIT_SERVICES_SECONDS=180/SETUP_HEALTH_WAIT_SERVICES_SECONDS=6/; s/SETUP_HEALTH_WAIT_UI_SECONDS=120/SETUP_HEALTH_WAIT_UI_SECONDS=6/" .github/yaml/build-manifest.yml; mkdir -p services/ui/nginx; echo x > services/ui/nginx/keep; printf 'deploy/prod/.env\n' > .gitignore; echo 1 > services/dns/cdn-domains.txt
G add -A; G commit -qm m1; G checkout -q -b current_dev; cp ${A:?} setup.sh; chmod 755 setup.sh; echo 2 > services/dns/cdn-domains.txt; G commit -qam d1; G checkout -q master
ln -s /w/o /w/o.git
mkdir -p /run/systemd/system /etc/systemd/system /w/units /etc/docker && echo '{"userland-proxy": false}' > /etc/docker/daemon.json
export PATH=/p/p09-u07/shim2:$PATH PROBE_REPO_URL=/w/o LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_CHANNEL_CONFIRMED=1
ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0
L=/opt/lancache-ng
stack() { # $1 Rolle; Installation in nightly
  rm -rf $L /w/units /w/leerstack /w/krank /w/langsam /etc/systemd/system/* /w/pullfail /w/upfail /w/ps /w/src /var/backups/lancache-ng; mkdir -p $L
  G clone -q -b current_dev /w/o $L/nightly; G -C $L/nightly remote set-url origin /w/o.git; ln -s nightly $L/current; [[ "$V" = alt ]] || ln -s current/setup.sh $L/setup.sh
  printf 'DNS_REPLICATION_ROLE=%s\nCOMPOSE_PROFILES=%s\nDNS_SECONDARY_NAME=zwei\nLANCACHE_IMAGE_CHANNEL=nightly\nIP_HTTP=192.0.2.20\nLANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng\nLISTEN_IP=192.0.2.20\n' "$1" "$1" > $L/nightly/deploy/prod/.env
}
st() { echo "  current=$(readlink $L/current 2>/dev/null) oben=$(readlink $L/setup.sh 2>/dev/null) env=$(cat $L/*/deploy/prod/.env 2>/dev/null | sha256sum | cut -c1-12) ordner=$(ls $L 2>/dev/null | tr '\n' ' ')"; }
run() { local name="$1"; shift; echo "=== $name"; st; : > /w/docker.log; : > /w/git.log
  (for i in $(seq 1 ${N:-14}); do sleep 0.4; printf '\n'; done) | timeout ${T:-40} script -qfec "$*" /w/ts > /dev/null 2>&1; echo "  rc=$?"
  sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -E "${PAT:-✗}" | cut -c1-300 | head -${K:-6}; st
  echo "  docker: $(grep "^pull\|^up\|^stop" /w/docker.log | uniq -c | tr -s ' ' | tr '\n' ';' | cut -c1-1500)"; }
PIPE="cd /w/leer && cat /v/setup.sh | bash -s --"; mkdir -p /w/leer

units() { # Host-Dienste wie nach einer Installation: an und eingeschaltet
  mkdir -p /w/units; local d=/etc/systemd/system
  printf '[Service]\nWorkingDirectory=%s\nExecStart=%s/setup.sh compose %s up -d\n' $L/current/deploy/prod $L/current $L/current/deploy/prod > $d/lancache.service
  printf '[Service]\nExecStart=x\n' | tee $d/lancache-converge.service $d/lancache-converge.timer > /dev/null
  touch /w/units/{lancache.service,lancache-converge.timer}.{active,enabled}; }
tm() { echo "  Timer: aktiv=$([[ -f /w/units/lancache-converge.timer.active ]] && echo ja || echo nein) eingeschaltet=$([[ -f /w/units/lancache-converge.timer.enabled ]] && echo ja || echo nein); current=$(readlink $L/current) Sperre=[$(cat /run/lancache-ng/operation.lock 2>/dev/null | sed 's/ (pid.*)//')]"; }
lauf() { local name="$1"; shift; echo "=== $name"; : > /w/docker.log; : > /w/unit.log
  (for i in $(seq 1 ${N:-40}); do sleep 0.4; printf '\n'; done) | timeout ${T:-120} script -qfec "$*" /w/ts > /dev/null 2>&1; local rc=$?
  echo "  rc=$rc"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | tr '\r' '\n' | grep -E "${PAT:-✗|⚠|updated|rolled|Waiting|paused}" | cut -c1-230 | head -${K:-9}
  tail -1 /w/ts | grep -o 'EXIT_CODE="[0-9]*"' | sed 's/^/  /'
  grep -E ' (up|down|stop|pull|systemctl) ' /w/docker.log | sed 's/^[0-9.]* /    /' | uniq -c | cut -c1-150; tm; }
