#!/bin/bash
# U-06: Rolle, Umschaltzeitpunkt, oberer Einstieg, Pfad, fremder Checkout
set -uo pipefail
G() { /usr/bin/git -c user.name=p -c user.email=p@p -c safe.directory='*' "$@" ; }
export GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z
mkdir -p /w/o && cd /w/o && G init -q -b master .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/p09-u05/j31/bm.yml .github/yaml/build-manifest.yml; cp /v/setup.sh .; chmod 755 setup.sh; cp /p/p09-u05/j31/prod-compose.yml deploy/prod/docker-compose.yml
sed -i "s/SETUP_HEALTH_WAIT_SERVICES_SECONDS=180/SETUP_HEALTH_WAIT_SERVICES_SECONDS=6/; s/SETUP_HEALTH_WAIT_UI_SECONDS=120/SETUP_HEALTH_WAIT_UI_SECONDS=6/" .github/yaml/build-manifest.yml; mkdir -p services/ui/nginx; echo x > services/ui/nginx/keep; printf 'deploy/prod/.env\n' > .gitignore; echo 1 > services/dns/cdn-domains.txt
G add -A; G commit -qm m1; G checkout -q -b current_dev; echo 2 > services/dns/cdn-domains.txt; G commit -qam d1; G checkout -q master; cp /p/p09-u06/alt/setup.sh setup.sh; G commit -qam alt
ln -s /w/o /w/o.git
mkdir -p /etc/docker && echo '{"userland-proxy": false}' > /etc/docker/daemon.json
export PATH=/p/p09-u06/shim:$PATH PROBE_REPO_URL=/w/o LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_CHANNEL_CONFIRMED=1
ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0
L=/opt/lancache-ng
stack() { # $1 Rolle; Installation in nightly
  rm -rf $L /w/pullfail /w/upfail /w/ps /w/src /var/backups/lancache-ng; mkdir -p $L
  G clone -q -b current_dev /w/o $L/nightly; G -C $L/nightly remote set-url origin /w/o.git; ln -s nightly $L/current; [[ "$V" = alt ]] || ln -s current/setup.sh $L/setup.sh
  printf 'DNS_REPLICATION_ROLE=%s\nCOMPOSE_PROFILES=%s\nDNS_SECONDARY_NAME=zwei\nLANCACHE_IMAGE_CHANNEL=nightly\nIP_HTTP=192.0.2.20\nLANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng\nLISTEN_IP=192.0.2.20\n' "$1" "$1" > $L/nightly/deploy/prod/.env
}
st() { echo "  current=$(readlink $L/current 2>/dev/null) oben=$(readlink $L/setup.sh 2>/dev/null) env=$(cat $L/*/deploy/prod/.env 2>/dev/null | sha256sum | cut -c1-12) ordner=$(ls $L 2>/dev/null | tr '\n' ' ')"; }
run() { local name="$1"; shift; echo "=== $name"; st; : > /w/docker.log; : > /w/git.log
  (for i in $(seq 1 ${N:-14}); do sleep 0.4; printf '\n'; done) | timeout ${T:-40} script -qfec "$*" /w/ts > /dev/null 2>&1; echo "  rc=$?"
  sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -E "${PAT:-✗}" | cut -c1-300 | head -${K:-6}; st
  echo "  docker: $(grep "^pull\|^up\|^stop" /w/docker.log | uniq -c | tr -s ' ' | tr '\n' ';' | cut -c1-1500)"; }
PIPE="cd /w/leer && cat /v/setup.sh | bash -s --"; mkdir -p /w/leer
stack primary; N=200 T=240 PAT='✗|Moving|Pulling|rolled|healthy|updated' run "w3 Wechsel nightly (neu) auf latest (alter Code), Pull gelingt" "env LANCACHE_IMAGE_CHANNEL=latest bash $L/current/setup.sh update"
stack primary; touch /w/pullfail; N=200 T=200 PAT='✗|Moving|Pulling|olling' run "w4 derselbe Wechsel, Pull scheitert" "env LANCACHE_IMAGE_CHANNEL=latest bash $L/current/setup.sh update"
