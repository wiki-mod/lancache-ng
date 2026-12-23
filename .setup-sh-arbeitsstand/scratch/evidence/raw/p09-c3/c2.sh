#!/bin/bash
# C-2: secondary/ als Einstellungsordner; ganze Laeufe gegen einen Schein-Primary
. /p/p09-u07/kopf2.sh
mkdir -p /w/shim3; cat > /w/shim3/curl <<'X'
#!/bin/bash
case " $* " in *192.0.2.9*) echo "REG $(grep -o '"[a-z_]*preview[a-z_]*" *: *[a-z]*' <<< "$*$(cat /dev/stdin 2>/dev/null)" | head -1)" >> /w/reg.log
 printf '{"primary_https":"","image_registry":"ghcr.io","image_prefix":"wiki-mod/lancache-ng","image_channel":"%s","image_tag":"%s","pdns_api_key":"k%s","tsig_name":"t1","zones":["lan"],"tsig_secret":"c2VjcmV0","primary":"192.0.2.9","dns_local_reverse_zones":"1"}\n200' "$(cat /w/kanal)" "$(cat /w/kanal)" "$RANDOM"; exit 0;; esac
exec /p/p09-u07/shim2/curl "$@"
X
cat > /w/shim3/docker <<'X'
#!/bin/bash
/p/p09-u07/shim2/docker "$@"; rc=$?
[[ $rc = 0 || " $* " != *" up "* || ! -f /w/einmal ]] || rm -f /w/upfail /w/einmal
exit $rc
X
chmod 755 /w/shim3/curl /w/shim3/docker; cp /p/p09-u07/shim2/arping /w/shim3/ 2>/dev/null; export PATH=/w/shim3:$PATH
bild() { echo "  current=$(readlink $L/current); secondary/: $(ls -A $L/secondary 2>/dev/null | tr '\n' ' '); nightly: $(ls -A $L/nightly/deploy/prod 2>/dev/null | tr '\n' ' '); latest: $(ls -A $L/latest/deploy/prod 2>/dev/null | tr '\n' ' ')"; [[ ! -f $L/secondary/.env ]] || echo "  Rechte $(stat -c %a $L/secondary/.env); $(grep -E '^(DNS_SECONDARY_NAME|DNS_REPLICATION_ROLE|LANCACHE_IMAGE_CHANNEL|LANCACHE_STATE_DIR)=' $L/secondary/.env | tr '\n' ' ')"; }
sek() { local name="$1" ch="$2"; shift 2; echo "=== $name"; echo $ch > /w/kanal; : > /w/docker.log; LANCACHE_IMAGE_CHANNEL=$ch timeout 100 bash ${SS:-$L/current/setup.sh} secondary --primary http://192.0.2.9:8080 --token t --name zwei --listen-ip 192.0.2.20 "$@" > /w/a.txt 2>&1 < /dev/null; echo "  rc=$?"
 sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/a.txt | grep -vE 'names no build|experimental' | grep -E "✗|⚠|running from|removed|env written${MEHR:-}" | cut -c1-220 | head -8; grep -E ' (up|down|stop|pull) ' /w/docker.log | sed 's/^[0-9.]* /    /' | uniq -c; bild; tm | sed 's/;.*//'; }
kurz() { echo "=== $1"; shift; : > /w/docker.log; timeout 90 "$@" > /w/a.txt 2>&1 < /dev/null; echo "  rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/a.txt | grep -E '✗|⚠|Backup written|Included|restored|aside|now in' | cut -c1-200 | head -${K:-8}; grep -E ' (up|down|stop) ' /w/docker.log | sed 's/^[0-9.]* /    /' | uniq -c; bild; }
stack secondary; units; echo 'services: {}' > $L/nightly/deploy/prod/docker-compose.override.yml; bild
sek "s1 alter Aufbau, --rotate" nightly --rotate
sek "s2 noch einmal --rotate" nightly --rotate
kurz "s3 Tick" bash $L/current/setup.sh converge-tick $L/current/deploy/prod
kurz "s4 compose ueber den Ordner secondary" bash $L/current/setup.sh compose $L/secondary up -d
K=20 kurz "s5 Backup" bash $L/current/setup.sh backup --config; A=$(ls /var/backups/lancache-ng/*.tar.* | tail -1)
sed -i 's/^DNS_SECONDARY_ZONES=.*/DNS_SECONDARY_ZONES=kaputt/' $L/secondary/.env
kurz "s6 Restore dieses Archivs" bash $L/current/setup.sh restore "$A"; grep ZONES $L/secondary/.env
touch /w/pullfail; sek "s7 Kanalwechsel, Pull scheitert" latest --rotate; rm /w/pullfail
touch /w/upfail; sek "s8 Kanalwechsel, Start scheitert" latest --rotate; rm /w/upfail
sek "s9 Kanalwechsel" latest --rotate
kurz "s10 Primary-Install daneben" bash $L/current/setup.sh install latest
rm -rf $L/latest $L/nightly $L/current $L/setup.sh; kurz "s11 fremder Name, ohne Code" sh -c "cd /w/leer; cat /v/setup.sh | LANCACHE_IMAGE_CHANNEL=latest bash -s -- secondary --primary http://192.0.2.9:8080 --token t --name drei --listen-ip 192.0.2.20"
rm -rf $L /etc/systemd/system/* /w/units/*; mkdir -p $L; cat /v/setup.sh > /w/leer/s.sh; SS=/w/leer/s.sh sek "s12 frische Secondary" latest; tail -5 /w/a.txt
rm -rf /var/backups/lancache-ng; cp /v/setup.sh /w/neu.sh; stack secondary; units; bash $L/current/setup.sh backup --config > /dev/null 2>&1 < /dev/null; A=$(ls /var/backups/lancache-ng/*.tar.* | tail -1)
sek "s13 Umzug" nightly --rotate; kurz "s14 altes Archiv ueber den neuen Aufbau" bash $L/current/setup.sh restore "$A"
sek "s15 danach wieder --rotate" nightly --rotate
rm -rf $L /etc/systemd/system/* /w/units/*; mkdir -p $L; touch /w/pullfail; SS=/w/leer/s.sh sek "s16 frische Secondary, Pull scheitert" latest; rm /w/pullfail; SS=/w/leer/s.sh sek "s17 danach noch einmal ohne --rotate" latest
stack secondary; units; touch /w/pullfail; sek "s18 Umzug, Pull scheitert" nightly --rotate; rm /w/pullfail
rm -rf $L /etc/systemd/system/* /w/units/*; mkdir -p $L /w/leer/zwei; printf 'services: {}\n' > /w/leer/zwei/docker-compose.yml; printf 'LISTEN_IP=192.0.2.20\nPRIMARY_URL=http://192.0.2.9:8080\n' > /w/leer/zwei/.env; cd /w/leer; SS=/w/leer/s.sh sek "s19 Altaufbau ./zwei" latest --rotate; ls -A /w/leer/zwei
stack secondary; units; echo 'CACHE_MAX_GB=9' > $L/nightly/deploy/prod/.env.local; touch /w/pullfail; sek "s20 Umzug mit .env.local, Pull scheitert" nightly --rotate; rm /w/pullfail
kurz "s20b Tick danach" bash $L/current/setup.sh converge-tick $L/current/deploy/prod
touch /w/upfail /w/einmal; sek "s21 Umzug mit Kanalwechsel, neuer Start scheitert einmal" latest --rotate; rm -f /w/upfail /w/einmal
kurz "s21b Tick danach" bash $L/current/setup.sh converge-tick $L/current/deploy/prod
sek "s22 danach gelingt der Wechsel" latest --rotate; cat $L/secondary/.env.local
rm -rf $L /etc/systemd/system/* /w/units/*; mkdir -p $L; cd /w/leer; touch /w/upfail; SS=/w/leer/s.sh sek "s23 Altaufbau ./zwei, neuer Start scheitert" latest --rotate; rm -f /w/upfail; ls -A /w/leer/zwei
