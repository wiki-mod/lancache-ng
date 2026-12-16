#!/usr/bin/env bash
# Fehlerpfade der umgeformten sicherung.sh an einer Kopie mit eigenem B (Testbaum); Optionen wie im Original.
# Der rc jedes Laufs der Kopie ist Ergebnis (Ausgabe "rc n", stderr der Kopie im Protokoll); jeder andere Befehl mit
# unausgewertetem rc != 0 setzt rc >= 1 (pruef-stderr.sh, Log im Testbaum, am Ende geloescht).
set -u
T=/opt/lancache_ng/scratch/setup.sh/.arbeit/tmp/sich-test
K=${T:?}/sicherung-kopie.sh
mkdir -p "${T:?}" || exit 2
PRUEF_AUFRAEUMEN="${T}/lauf-stderr.log"
# shellcheck source=SCRIPTDIR/../evidence/raw/pruef-stderr.sh
source /opt/lancache_ng/scratch/setup.sh/evidence/raw/pruef-stderr.sh "${T}/lauf-stderr.log" || exit 2
neu(){ rm -rf -- "${T:?}/b"; mkdir -p "${T:?}/b/tmp"; }
sed "s|^B=/opt/lancache_ng\$|B=${T}/b|" /opt/lancache_ng/scripts/sicherung.sh >"${K}" || exit 2
grep -n "^B=" "${K}" || exit 2
lauf(){ local rc=0; printf '\n$ %s\n' "$*"; ( cd "${T}" && bash "${K}" "$@" ) 2>&1 || rc=$?; printf 'rc %s\n' "${rc}"; }
gt(){ git -c user.name=t -c user.email=t@localhost "$@"; }
echo "== T1 kein Git-Repo unter B"
neu; lauf sichern t1
echo "== T2 Repo mit Commit: sichern, nochmal sichern (unveraendert), Refs je Lauf"
neu; mkdir -p "${T}/b/r"; gt -C "${T}/b/r" init -q; echo a >"${T}/b/r/a"; gt -C "${T}/b/r" add a; gt -C "${T}/b/r" commit -q -m a
lauf sichern t2a
lauf sichern t2b
git --git-dir="${T}/b/other-files/lancache-sicherung.git" for-each-ref --format='%(refname)' >"${T}/refs.txt" || exit 2
sed 's|/[0-9]\{8\}-[0-9]\{6\}-[0-9]*/|/<lauf>/|' "${T}/refs.txt" >"${T}/refs-norm.txt" || exit 2
sort -o "${T}/refs-norm.txt" "${T}/refs-norm.txt" || exit 2
uniq -c "${T}/refs-norm.txt" || exit 2
rm -f -- "${T:?}/refs.txt" "${T:?}/refs-norm.txt"
lauf pruefen
echo "== T3 unverfolgte Datei nach der Sicherung: ABWEICHUNG bei git status"
echo x >"${T}/b/r/neu"; lauf pruefen; rm -f -- "${T}/b/r/neu"
echo "== T4 Repo ohne Commit: rev-parse HEAD scheitert auf beiden Seiten gleich"
neu; mkdir -p "${T}/b/u"; gt -C "${T}/b/u" init -q
lauf sichern t4; lauf pruefen
echo "== T5 danach Commit im Live-Repo: rc von rev-parse HEAD unterscheidet sich"
echo a >"${T}/b/u/a"; gt -C "${T}/b/u" add a; gt -C "${T}/b/u" commit -q -m a; lauf pruefen
rm -rf -- "${T:?}/b"; rm -f -- "${K:?}"
