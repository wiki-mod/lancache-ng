#!/bin/bash
# D7: Beginn einer Änderung der .env, Kopie und Rückweg am Ausgang; nur neue Fassung hat den Owner
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh; set --; source /tmp/kopf.sh
fall() { echo "== $1"; shift; ( on_exit settings_exit; "$@" ); echo "rc $?"; for f in /d/.env*; do [[ -e $f ]] && echo "$(sed -E 's/before\.[A-Za-z0-9]+/before.X/' <<< "$f"): $(cat "$f") $(stat -c %a "$f")"; done; rm -f /d/.env* /d/.env.lock; }
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml); mkdir /d
a() { local c=""; [[ ! -f /d/.env ]] || work_path c /d/.env.before.XXXXXX; begin_settings_change /d/.env "$c"; echo NEU > /d/.env; [[ $1 != ende ]] || SETTINGS_COMPLETE=1; [[ $1 != term ]] || kill -TERM $BASHPID; [[ $1 != fehler ]] || die "gewollt"; }
echo ALT > /d/.env; chmod 640 /d/.env; fall "Bestand, fertig" a ende
echo ALT > /d/.env; chmod 640 /d/.env; fall "Bestand, Fehler" a fehler
echo ALT > /d/.env; chmod 640 /d/.env; fall "Bestand, TERM" a term
fall "neu, fertig" a ende
fall "neu, Fehler" a fehler
echo ALT > /d/.env; fall "Kopie scheitert" begin_settings_change /d/.env /fehlt/kopie
