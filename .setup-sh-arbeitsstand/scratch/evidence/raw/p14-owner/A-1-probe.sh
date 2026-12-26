#!/bin/bash
# U-06: Rolle, Umschaltzeitpunkt, oberer Einstieg, Pfad, fremder Checkout
set -uo pipefail
G() { /usr/bin/git -c user.name=p -c user.email=p@p -c safe.directory='*' "$@" ; }
export GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z
mkdir -p /w/o && cd /w/o && G init -q -b master .
mkdir -p .github/yaml deploy/prod services/dns
cp /b/.github/yaml/build-manifest.yml .github/yaml/build-manifest.yml; mkdir -p /v; sed "s|^LANCACHE_REPO_URL=.*|LANCACHE_REPO_URL=/w/o|" /b/setup.sh > /v/setup.sh; cp /v/setup.sh .; chmod 755 setup.sh; cp /b/deploy/prod/docker-compose.yml deploy/prod/docker-compose.yml
sed -i "s/SETUP_HEALTH_WAIT_SERVICES_SECONDS=180/SETUP_HEALTH_WAIT_SERVICES_SECONDS=6/; s/SETUP_HEALTH_WAIT_UI_SECONDS=120/SETUP_HEALTH_WAIT_UI_SECONDS=6/" .github/yaml/build-manifest.yml; mkdir -p services/ui/nginx; echo x > services/ui/nginx/keep; printf 'deploy/prod/.env\n' > .gitignore; echo 1 > services/dns/cdn-domains.txt
G add -A; G commit -qm m1; G checkout -q -b current_dev; echo 2 > services/dns/cdn-domains.txt; G commit -qam d1; G checkout -q master
ln -s /w/o /w/o.git
mkdir -p /etc/docker && echo '{"userland-proxy": false}' > /etc/docker/daemon.json
export PATH=/shim:$PATH PROBE_REPO_URL=/w/o LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_CHANNEL_CONFIRMED=1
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
stack secondary; run "r1 Primary-Install auf einem Secondary (Pipe, latest)" "sh -c '$PIPE install latest'"
stack secondary; run "r2 Primary-Install auf einem Secondary (nightly/setup.sh)" "bash $L/current/setup.sh install nightly"
stack primary; run "r3 Secondary auf einem Primary" "sh -c '$PIPE secondary --primary http://192.0.2.9:8080 --token t --name zwei'"
stack primary; N=200 T=240 PAT='✗|Moving|Pulling|rolled|healthy' run "w1 Kanalwechsel latest, Pull gelingt" "env LANCACHE_IMAGE_CHANNEL=latest bash $L/current/setup.sh update" 
stack primary; touch /w/pullfail; N=200 T=200 PAT='✗|Moving|Pulling|olling' run "w2 Kanalwechsel latest, Pull scheitert" "env LANCACHE_IMAGE_CHANNEL=latest bash $L/current/setup.sh update"
PAT='Usage|✗|unlink|cannot' K=2 run "e1 oberer Einstieg nach fehlgeschlagenem Wechsel" "bash $L/setup.sh update --help"
rm -rf $L; PAT='Installing into|✗' run "e2 Bootstrap" "sh -c '$PIPE install latest'"
PAT='Usage|✗|cannot' K=2 run "e3 oberer Einstieg nach Bootstrap" "bash $L/setup.sh update --help"
( cd $L && PAT='Usage|✗|cannot' K=2 run "e4 relativ aufgerufen" "./setup.sh update --help" )

rm -rf $L /w/alt; mkdir -p /w/alt/zwei; printf 'DNS_REPLICATION_ROLE=secondary\nDNS_SECONDARY_NAME=zwei\nLISTEN_IP=192.0.2.20\n' > /w/alt/zwei/.env; cp $PWD/deploy/prod/docker-compose.yml /w/alt/zwei/ 2>/dev/null || cp /b/deploy/prod/docker-compose.yml /w/alt/zwei/
echo "c1|/w/alt/zwei" > /w/ps; run "r4 Primary-Install, Secondary läuft in altem Ordner" "sh -c '$PIPE install latest'"; rm -f /w/ps
stack primary; PAT='Existing|✗' run "r5 Install auf bestehendem Primary fragt wie bisher" "bash $L/current/setup.sh install nightly"
rm -rf $L; mkdir -p $L; echo eigen > $L/setup.sh; PAT='✗' run "e5 echte Datei bleibt" "sh -c '$PIPE install latest'"; cat $L/setup.sh | head -1
