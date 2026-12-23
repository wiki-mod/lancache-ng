#!/bin/bash
. /p/p09-u07/kopf2.sh
P=$L/current/deploy/prod
z() { echo "== $1"; : > /w/docker.log; ( cd /w/leer; ANT="$2" SIG="${3:-}" timeout 300 python3 -I /p/p09-u08b/ant.py bash -c "cat /v/setup.sh > /w/s.sh; bash /w/s.sh install latest" ) > /w/a.txt 2>&1; echo "  rc=$?"; grep -E '✗|Previous settings|Not a|Pausing|Stopped' /w/a.txt | cut -c1-200 | head -8
  grep -E ' (up|down|stop|pull|systemctl) ' /w/docker.log | sed 's/^[0-9.]* /    /' | uniq -c | cut -c1-140; tm
  echo "  Kopien: $(ls $P/.env.pre-* 2>/dev/null | wc -l) Rechte: $(stat -c %a $P/.env $P/.env.pre-* 2>/dev/null | tr '\n' ' ') .env: $(grep -v '^#' $P/.env | grep -v '^$' | sha256sum | cut -c1-10) UI: $(grep -E '^(ALLOW_INSECURE_UI|UI_AUTH_USER)=' $P/.env | tr '\n' ' ') Hash: $(grep -c '^UI_AUTH_PASSWORD_HASH=.' $P/.env)"; }
rm -rf $L; mkdir -p $L
z "erster Install" ""
echo NUR_UI=wert >> $P/.env
z "zweiter Install, gleiche Antworten" "Overwrite=y"; echo "  alter Zusatzschluessel in der Kopie: $(grep -c '^NUR_UI=wert' $P/.env.pre-*)"
cp $P/.env /w/env.vor; echo "CACHE_MAX_GB=9" > $P/.env.local
vgl() { cmp -s $P/.env /w/env.vor && echo "  .env ist die vorige" || echo "  .env ist NICHT die vorige"; echo "  Override: $(cat $P/.env.local 2>/dev/null || echo fehlt)"; }
touch /w/pullfail; z "Passwort gewaehlt, Pull scheitert" "Overwrite=y;Protect Admin=y"; rm -f /w/pullfail; vgl
z "Passwort gewaehlt, SIGTERM beim Pull" "Overwrite=y;Protect Admin=y" "Pulling images:TERM"; vgl
tick() { : > /w/docker.log; bash $L/current/setup.sh converge-tick $P > /w/t.txt 2>&1; echo "  -> naechster Timer-Lauf nur, wenn aktiv: $([[ -f /w/units/lancache-converge.timer.active ]] && { echo "up-Aufrufe=$(grep -c ' up ' /w/docker.log)"; } || echo "Timer steht")"; }
[[ -f /w/units/lancache-converge.timer.active ]] && tick || echo "  -> Timer steht, kein Lauf"
z "erneuter Install nach dem Abbruch" "Overwrite=y;Allow Admin=y"; tick
z "Overwrite nein" ""
