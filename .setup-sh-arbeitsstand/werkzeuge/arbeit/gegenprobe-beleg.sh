#!/usr/bin/env bash
# Aufruf: bash .arbeit/gegenprobe-beleg.sh   (im Scratch-Wurzelverzeichnis; Protokoll nach stdout)
# Gegenprobe Spalte 17 (E-0050 §13, §15): gültiger Fall, sechs Negativfälle, Zahlenabgleich calls gegen Spalte 17.
# Der rc jeder Gegenprobe ist Ergebnis (Ausgabe "rc n"); jeder andere Befehl mit unausgewertetem rc != 0 setzt
# rc >= 1 (pruef-stderr.sh, Log unter TMPDIR, am Ende geloescht).
set -u
# pipefail: ein scheiternder Befehl vor dem letzten in einer Pipeline zählt; jede Pipeline prüft ihren rc.
set -o pipefail
D=/opt/lancache_ng/scratch/setup.sh
A=/opt/lancache_ng/scratch/setup.sh/.arbeit/gegenprobe-lauf
N=${A}/neg
export TMPDIR=/opt/lancache_ng/scratch/setup.sh/.arbeit/tmp LC_ALL=C
cd "${D:?}" || exit 2
rm -rf "${A:?}"; mkdir -p "${A:?}" || exit 2
PRUEF_AUFRAEUMEN="${TMPDIR}/gegenprobe-beleg-stderr.log"
# shellcheck source=SCRIPTDIR/../evidence/raw/pruef-stderr.sh
source evidence/raw/pruef-stderr.sh "${TMPDIR}/gegenprobe-beleg-stderr.log" || exit 2
zeit(){ TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z'; }
# frische Kopie der Eingaben der Gegenprobe für jeden Negativfall
neu(){ rm -rf "${N:?}" && mkdir -p "${N:?}/baseline" "${N:?}/evidence/raw" \
  && cp baseline/setup.sh "${N}/baseline/" && cp inventory.tsv "${N}/" \
  && cp evidence/raw/p2-grep-rest-klassen.tsv evidence/raw/p2-dyn-kandidaten.tsv "${N}/evidence/raw/"; }
spalte17(){ # id neuer-Wert
  awk -F'\t' -v OFS='\t' -v id="$1" -v w="$2" '$1==id{$17=w} {print}' inventory.tsv >"${N}/inventory.tsv"; }
fall(){ echo; echo "\$ $1"; local rc=0; bash evidence/raw/e0050-gegenprobe.sh "${N}" "${N}/w" || rc=$?; echo "rc ${rc}"; }
echo "Treiber (.arbeit/gegenprobe-beleg.sh):"; cat "$0"; echo
echo "Skript (evidence/raw/e0050-gegenprobe.sh):"; cat evidence/raw/e0050-gegenprobe.sh; echo
echo "Klassentabelle (evidence/raw/p2-grep-rest-klassen.tsv):"; cat evidence/raw/p2-grep-rest-klassen.tsv; echo
kopf=$(git rev-parse --short HEAD) || { echo "FEHLER: git rev-parse HEAD"; exit 2; }
stz=$(git status --short | wc -l) || { echo "FEHLER: git status"; exit 2; }
jetzt=$(zeit) || { echo "FEHLER: date"; exit 2; }
echo "HEAD ${kopf}, git status --short: ${stz} Zeilen, ${jetzt}"
echo; echo '$ gültiger Fall'
rc=0; bash evidence/raw/e0050-gegenprobe.sh "${D}" "${A}/w" || rc=$?; echo "rc ${rc}"
neu || exit 2; spalte17 I-0372 '-' || exit 2
fall 'Negativfall 1: Spalte 17 von I-0372 auf - (Kante I-0444@10420 fehlt), Soll rc 1'
neu || exit 2; spalte17 I-0043 '&I-0447@10568' || exit 2
fall 'Negativfall 2: Spalte 17 von I-0043 auf &I-0447@10568 (Kante ohne AST-Wort), Soll rc 1'
neu || exit 2
awk -F'\t' -v OFS='\t' '$1=="I-0012"{ $17=$17 ";"; sub(/I-0318@6215;/, "I-0317@6215;", $17); sub(/;$/, "", $17) } {print}' inventory.tsv >"${N}/inventory.tsv" || exit 2
grep -c 'I-0317@6215' "${N}/inventory.tsv" || exit 2
fall 'Negativfall 3: Kante I-0318@6215 an I-0012 auf die äußere Funktion I-0317 verschoben (Fehlerklasse aus §13), Soll rc 1'
neu || exit 2; printf '%s\n' "trap 'true; is_valid_ipv6' EXIT" >>"${N}/baseline/setup.sh" || exit 2
fall 'Negativfall 4: Aufruf nur in einem Trap-Text (Zeile ans Ende der Baseline-Kopie angehängt), Soll rc 1 UNERKLAERT'
neu || exit 2
awk -F'\t' -v OFS='\t' '$2=="2604"{$3="ausgabetext"} {print}' evidence/raw/p2-grep-rest-klassen.tsv >"${N}/evidence/raw/p2-grep-rest-klassen.tsv" || exit 2
fall 'Negativfall 5: Klasse von 2604 auf ausgabetext (falsch), Soll rc 1 KLASSE-FALSCH'
neu || exit 2; printf 'I-0043\t464\thilfetext\tNegativkontrolle\n' >>"${N}/evidence/raw/p2-grep-rest-klassen.tsv" || exit 2
fall 'Negativfall 6: überzählige Zeile in der Klassentabelle, Soll rc 1 UEBERZAEHLIG'
echo; echo '$ Zahlenabgleich Spalte 10 (calls) gegen Spalte 17'
awk -F'\t' '
 NR==FNR { if (FNR>1 && ($2=="FUNC"||$2=="NFUNC")) f[$5]=1; next }
 FNR>1 { n=split($10,a,";"); for(i=1;i<=n;i++){ x=a[i]; if(x=="") continue
   if (x ~ /^\?/) { q++; continue }
   amp=(x ~ /^&/); if(amp) x=substr(x,2)
   split(x,b,"@"); nm=b[1]
   if (amp) { at++; if (nm in f) { af++; ua[nm SUBSEP $1 SUBSEP b[2]]=1 } else print "& an Nicht-Funktion:", $1, a[i] }
   else { dt++; if (nm in f) { df++; c[$1 " " x]++ } else dx++
          if (x !~ /^[A-Za-z_][A-Za-z0-9_]*@[0-9]+$/) print "direkt, Name kein Bezeichner:", $1, a[i] } } }
 END { nd=0; for(k in c) { nd++; if (c[k]>1) print "mehrfach in einer Zeile:", k, c[k] }
   na=0; for(k in ua) na++
   print "direkt gesamt", dt, "an Funktion", df, "an Befehl/Builtin", dx, "eindeutig (Ziel,Einheit,Zeile)", nd
   print "& gesamt", at, "an Funktion", af, "eindeutig", na
   print "? gesamt", q }' inventory.tsv inventory.tsv | sort || { echo "FEHLER: Zahlenabgleich"; exit 2; }
echo; echo '$ ?-Paare: Kandidatentabelle (Kandidat I-NNNN, ?Stelle@Zeile) gegen Spalte 17'
awk -F'\t' 'NR>1 && $8 ~ /^I-/ {print $8, "?"$1"@"$2}' evidence/raw/p2-dyn-kandidaten.tsv | sort -u >"${A}/q-tab" || { echo "FEHLER: q-tab"; exit 2; }
awk -F'\t' 'NR>1{n=split($17,a,";"); for(i=1;i<=n;i++) if(a[i] ~ /^\?I-/) print $1, a[i]}' inventory.tsv | sort -u >"${A}/q-17" || { echo "FEHLER: q-17"; exit 2; }
nt=$(wc -l <"${A}/q-tab") || { echo "FEHLER: wc q-tab"; exit 2; }
n17=$(wc -l <"${A}/q-17") || { echo "FEHLER: wc q-17"; exit 2; }
printf 'Tabelle %s, Spalte 17 %s, ' "${nt}" "${n17}"
if cmp -s "${A}/q-tab" "${A}/q-17"; then echo "cmp gleich"; else echo "cmp ABWEICHUNG"; fi
echo; echo '$ Stichprobe I-0043: Vorkommen von is_valid_ipv6 in der Baseline und in Spalte 10'
rc=0; grep -n 'is_valid_ipv6' baseline/setup.sh || rc=$?; echo "rc ${rc}"
awk -F'\t' 'NR>1{print $10}' inventory.tsv >"${A}/sp10" || exit 2
tr ';' '\n' <"${A}/sp10" >"${A}/sp10-zeilen" || exit 2
rc=0; grep -c 'is_valid_ipv6@' "${A}/sp10-zeilen" || rc=$?; echo "rc ${rc} (grep -c ohne Treffer: rc 1)"
awk -F'\t' '$1=="I-0447"{print $10}' inventory.tsv >"${A}/i0447" || exit 2
tr ';' '\n' <"${A}/i0447" >"${A}/i0447-zeilen" || exit 2
rc=0; grep '@10568$' "${A}/i0447-zeilen" || rc=$?; echo "rc ${rc}"
jetzt=$(zeit) || { echo "FEHLER: date"; exit 2; }
echo "Ende Treiber ${jetzt}"
