#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# ganzer Umzug von einem 0.3.2-Quickstart; /src = Baum, /alt = Dateien aus v0.3.2, /p7 = curl-Nachbau
L=/opt/lancache-ng; mkdir -p /b; cp /umzug/shim/docker /b/docker; cp /p7/curl /p7/arping /b/; cp /p12/systemctl /b/; printf '%s\n' '#!/bin/bash' '/bin/cp "$@" || exit' 'if [[ -e /w/int && "$*" == *quickstart-copy* ]]; then rm /w/int; kill -INT 0; sleep 3; fi' > /b/cp; chmod 755 /b/*; export PATH=/b:$PATH TMPDIR=/tmp
ip link add dummy0 type dummy; ip addr add 192.0.2.20/24 dev dummy0; ip link set dummy0 up; ip route add default via 192.0.2.1 dev dummy0
python3 -I /umzug/dienst.py >/tmp/dienst.log 2>&1 &
G=(git -c user.name=p -c user.email=p@p)
neu() { # $1 = Image-Pin
  rm -rf /w $L /var/backups/lancache-ng; mkdir -p /w/vol/lancache-ng_ui-data/_data /w/vol/lancache-ng_pdns-data-standard/_data /w/vol/lancache-ng_pdns-filter-state/_data /w/vol/lancache-ng_logs-syslog-ng/_data /etc/docker; echo '{"userland-proxy": false}' > /etc/docker/daemon.json
  cp -r /src $L; rm -rf $L/.git; cd $L; "${G[@]}" init -q -b probe .; "${G[@]}" add -A; "${G[@]}" commit -qm c1; rm -rf /o.git; git init -q --bare /o.git; git remote add origin /o.git; git push -q origin probe:master probe:current_dev; git fetch -q origin
  cp -r /alt/. $L/; mkdir -p $L/cache/e/be; echo objekt > $L/cache/e/be/213c3b6316a872d7e69c20f5a7834bee
  sed -E "s|^IP_STANDARD=.*|IP_STANDARD=192.0.2.20|; s|^IP_SSL=.*|IP_SSL=|; /^SSL_ENABLED=/d; /^LANCACHE_IMAGE_/d; /^CACHE_DIR=/d; /^UI_AUTH_PASSWORD=/d" /alt/.env > $L/.env
  printf 'LANCACHE_IMAGE_REGISTRY=ghcr.io\nLANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng\nLANCACHE_IMAGE_CHANNEL=latest\nLANCACHE_IMAGE_TAG=%s\nCACHE_DIR=/opt/lancache-ng/cache\n' "$1" >> $L/.env
  grep -q '^IP_STANDARD=192' $L/.env || echo IP_STANDARD=192.0.2.20 >> $L/.env
  echo zone > /w/vol/lancache-ng_pdns-data-standard/_data/pdns.sqlite3
  printf '# ==== lancache-ng: entries added via the Admin UI are appended below this exact line ====\n.eigene.example\n' > /w/vol/lancache-ng_ui-data/_data/cdn-domains.txt
  sha256sum $L/.env > /w/env.sum; }
u() { : > /w/docker.log; echo "== $1"; shift; timeout 1500 "$@" bash $L/setup.sh update $L </dev/null > /w/out 2>&1; echo "   rc=$?"
  sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/out | grep -E '✗|⚠|▶ (Migr|Pull|Start|Verif|Stop)|migrated|Took|rolled|Stopped by|runs again|Stack updated' | uniq | cut -c1-420 | sed 's/^/   /'
  echo "   -- Compose-Aufrufe"; uniq /w/docker.log | sed 's/^/   /'
  if [ -e $L/.env ]; then sha256sum -c --quiet /w/env.sum >/dev/null 2>&1 && echo "   alte .env unverändert" || echo "   ALTE .env GEÄNDERT"; else echo "   alte .env entfernt (Umzug fertig)"; fi
  echo "   neue .env: $(grep -hE '^(CDN_CUSTOM_DOMAINS|LANCACHE_IMAGE_TAG)=' $L/deploy/prod/.env 2>/dev/null | tr '\n' ' ')"; echo "   Cache: $(cat $L/cache/e/be/* 2>&1)  Zone: $(cat $L/pdns/primary/pdns.sqlite3 2>&1)"; }
if [ "${1:-}" = eins ]; then neu v0.3.2; u "Pin v0.3.2" env; tail -30 /w/out; tail -3 /w/alles.log; exit; fi
if [ "${1:-}" = teil3 ]; then
neu v0.3.2; touch /w/intgate; u "M: Strg-C bei der Prüfung des neuen Stacks" env LANCACHE_IMAGE_TAG=latest
echo zone2 > /w/vol/lancache-ng_pdns-data-standard/_data/pdns.sqlite3; u "N: neuer Versuch, Zone inzwischen geändert" env LANCACHE_IMAGE_TAG=latest
neu v0.3.2; touch /w/krank /w/intback; u "O: Strg-C während des Rückwegs" env LANCACHE_IMAGE_TAG=latest
exit; fi
if [ "${1:-}" = teil4 ]; then
neu v0.3.2; touch /w/killgate; u "P: harter Abbruch (kill -9) bei der Prüfung" env LANCACHE_IMAGE_TAG=latest
sleep 8; echo zone2 > /w/vol/lancache-ng_pdns-data-standard/_data/pdns.sqlite3; u "Q: neuer Versuch danach, Zone geändert" env LANCACHE_IMAGE_TAG=latest
neu v0.3.2; cp $L/docker-compose.yml /w/alt.yml; cp $L/.env /w/alt.env; u "R1: Umzug" env LANCACHE_IMAGE_TAG=latest
cp /w/alt.yml $L/docker-compose.yml; cp /w/alt.env $L/.env; mv $L/.quickstart-migration.done $L/.quickstart-migration; u "R2: Abbruch beim Aufräumen, neuer Lauf" env LANCACHE_IMAGE_TAG=latest
ls -A $L | grep quickstart
cp /w/alt.yml $L/docker-compose.yml; cp /w/alt.env $L/.env; cp -r /alt/scripts/. $L/scripts/; printf 'envlocal|x\ncopied|v|/d|0|1\ncompleted|x\n' > $L/.quickstart-migration; h=$(sha256sum < $L/deploy/prod/.env); u "S: altes Protokoll ohne Prüfsumme, neue .env in Betrieb" env LANCACHE_IMAGE_TAG=latest
[[ $(sha256sum < $L/deploy/prod/.env) = "$h" ]] && echo "   neue .env unverändert" || echo "   NEUE .env GEÄNDERT"
exit; fi
if [ "${1:-}" = teil1 ]; then
neu v0.3.2; u "A: fester Pin v0.3.2" env
u "B: Befehl aus dem Hinweis" env LANCACHE_IMAGE_TAG=latest
neu v0.3.2; sed -i 's/^LANCACHE_IMAGE_CHANNEL=.*/LANCACHE_IMAGE_CHANNEL=nightly/' $L/.env; sha256sum $L/.env > /w/env.sum; u "F: Pin v0.3.2, Kanal nightly" env
b=$(grep -o 'LANCACHE_IMAGE_TAG=[a-z]* ' /w/out | tail -1); u "G: Befehl aus dem Hinweis von F (${b% })" env ${b}
neu sha-abc1234; u "C: üblicher kurzer Pin" env
exit; fi
neu v0.3.2; touch /w/krank; u "D: neuer Stack wird nicht gesund" env LANCACHE_IMAGE_TAG=latest
rm /w/krank; u "E: neuer Versuch danach" env LANCACHE_IMAGE_TAG=latest
neu v0.3.2; mkdir $L/syslog-ng; echo fremd > $L/syslog-ng/x; u "H: Kopieren scheitert nach dem Stopp" env LANCACHE_IMAGE_TAG=latest
rm -r $L/syslog-ng; u "I: neuer Versuch danach" env LANCACHE_IMAGE_TAG=latest
neu v0.3.2; touch /w/int; u "J: Strg-C beim Kopieren" env LANCACHE_IMAGE_TAG=latest
u "K: neuer Versuch danach" env LANCACHE_IMAGE_TAG=latest
neu v0.3.2; mkdir -p $L/pdns/.primary.quickstart-copy; echo halb > $L/pdns/.primary.quickstart-copy/pdns.sqlite3; u "L: Rest eines hart abgebrochenen Laufs" env LANCACHE_IMAGE_TAG=latest
find $L/pdns -maxdepth 2 | sort
