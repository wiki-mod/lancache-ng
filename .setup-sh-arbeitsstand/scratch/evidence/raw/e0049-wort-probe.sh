#!/usr/bin/env bash
# Probe zu E-0049 R14-F/R15: Wort-Text nach Handbuch 3.1.2 und 3.5 (bash) gegen worttext_jq (codetexte.sh), Optionen wie
# setup.sh Zeile 18. Erwartung = was bash fuer das Wort ausgibt (printf '%s' WORT), nicht die Owner-Logik. Soll NULL: der
# Owner gibt bewusst keinen Text (Byte/Locale-abhaengig, Expansion, Brace/Tilde/Glob), die Verbraucher behandeln das als
# nicht literal. Art MUSTER: jedes Feld, das bash aus dem Wort macht (printf '%s\n' WORT in einem Verzeichnis mit den
# Dateien aa ab b1, HOME gesetzt), muss auf wort_muster passen (Ueber-Approximation darf mehr zulassen).
# Die Woerter sind Daten (Quelltext fuer bash -c und shfmt) und stehen deshalb in der Tabelle am Ende (Heredoc, ohne
# Expansion), Spalten Art<TAB>Wort; Zeilen mit # sind Abschnittsueberschriften.
# Ausgabe je Wort: Ergebnis, Art, Quelltext des Worts, bash-Ausgabe (od -c bzw. Felder). rc 1 bei jeder Abweichung.
# Aufruf: bash e0049-wort-probe.sh
set -euo pipefail
# shellcheck source=SCRIPTDIR/codetexte.sh
source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"
wt_jq=$(worttext_jq)
# Ganze Ausgabe erfassen, dann die erste Zeile: kein Verbraucher, der vor EOF endet (AG-VAL-032)
bv=$(bash --version); sv=$(shfmt --version); jv=$(jq --version)
printf '%s\n' "${bv%%$'\n'*}"
echo "shfmt ${sv}, ${jv}"
T=$(mktemp -d) || exit 2
mkdir "${T}/d" && : >"${T}/d/aa" && : >"${T}/d/ab" && : >"${T}/d/b1" || exit 2
abw=0
pruefe(){ # Soll(TEXT|NULL) Quelltext-des-Worts
  local soll=$1 w=$2 erg anz o
  bash -c "set -euo pipefail; printf '%s' ${w}" >"${T}/bash"
  printf '%s\n' "printf '%s' ${w}" | shfmt -ln bash --to-json >"${T}/ast"
  jq -j "${wt_jq}"'.Stmts[0].Cmd.Args[2] | wort_literal // "\u0000NULL"' "${T}/ast" >"${T}/owner"
  o=$(od -An -c "${T}/owner" | tr -s ' ')
  if [[ "${o}" == " \0 N U L L" ]]; then erg=NULL
  elif cmp -s "${T}/bash" "${T}/owner"; then erg=TEXT
  else o=${o# }; o=${o//$'\n' /$'\n'}; erg="ANDERER-TEXT(${o})"; fi  # je Zeile ein fuehrendes Leerzeichen weg
  if [[ "${erg}" == "${soll}" ]]; then printf 'WIE-ERWARTET'; else printf 'ABWEICHUNG'; abw=1; fi
  if [[ -s "${T}/bash" ]]; then anz=$(od -An -c "${T}/bash" | tr -s ' ' | sed 's/^ //' | paste -sd' '); else anz='(leer)'; fi
  printf '\t%s\t%s\t%s\n' "${soll}" "${w}" "${anz}"
}
muster(){ # Quelltext-des-Worts: jedes bash-Feld muss auf wort_muster passen
  local w=$1 mu f fz ok=1
  (cd "${T}/d" && HOME=/home/probe bash -c "set -euo pipefail; printf '%s\n' ${w}") >"${T}/felder"
  printf '%s\n' "printf '%s' ${w}" | shfmt -ln bash --to-json >"${T}/ast"
  mu=$(jq -r "${wt_jq}"'.Stmts[0].Cmd.Args[2] | wort_muster' "${T}/ast")
  while IFS= read -r f; do jq -e -n --arg f "${f}" --arg m "${mu}" '$f | test($m)' >/dev/null || ok=0; done <"${T}/felder"
  if [[ ${ok} -eq 1 ]]; then printf 'WIE-ERWARTET'; else printf 'ABWEICHUNG'; abw=1; fi
  fz=$(paste -sd' ' "${T}/felder")
  printf '\tmuster\t%s\t%s\t%s\n' "${w}" "${mu}" "${fz}"
}
while IFS=$'\t' read -r art w; do
  case "${art}" in
    '#'*) ;;
    TEXT|NULL) pruefe "${art}" "${w}" ;;
    MUSTER) muster "${w}" ;;
    *) echo "FEHLER: unbekannte Art in der Tabelle: ${art}"; exit 2 ;;
  esac
done <<'FAELLE'
# 3.1.2.1 Escape-Zeichen, 3.1.2.2 einfache, 3.1.2.3 doppelte Anfuehrungszeichen, Verkettung
TEXT	abc
TEXT	a\;b
TEXT	a\\b
TEXT	\"q\"
TEXT	'e'f
TEXT	"c\$d\`\"\\e\k"
TEXT	''
TEXT	""
TEXT	x''y
TEXT	"a"'b'c
# 3.1.2.4 ANSI-C Quoting
TEXT	$'a\tb'
TEXT	$'\n'
TEXT	$'*\n*'
TEXT	$'\x41\x7e'
TEXT	$'\101\7'
TEXT	$'\u0041\U00000042'
TEXT	$'\cA\c?\c['
TEXT	$'\'\"\?\\'
TEXT	$'\e\E\a\b\f\r\v'
TEXT	$'\z\q'
TEXT	$'\xZ'
TEXT	a$'\t'"b"'c'
NULL	$'\x80'
NULL	$'a\0b'
NULL	$'\u00e4'
NULL	$'\c@'
# 3.1.2.5 Locale-Uebersetzung, Parameter
NULL	$"t"
NULL	"$((1+1))"
# 3.5.1 Brace (printf %s verkettet die Felder), 3.5.2 Tilde, 3.5.8 Pfadnamen; gequotet bzw. ohne Komma literal
NULL	x{a,b}
NULL	{1..3}
NULL	{"a",b}
TEXT	"{a,b}"
TEXT	\{a,b}
TEXT	a{b}
NULL	/dev/std[i]n
NULL	/dev/std*
TEXT	[
TEXT	\*
TEXT	"*"
NULL	~
NULL	~/x
NULL	a=~/x
TEXT	a~
TEXT	"~"
TEXT	\~
# Ueber-Approximation: a:~/b ist keine Zuweisungsform, bash laesst es stehen; der Owner gibt trotzdem keinen Text
NULL	a:~/b
# wort_muster: jedes bash-Feld muss passen
MUSTER	x{a,b}
MUSTER	p{a,{b,c}}q
MUSTER	{1..3}
MUSTER	a{0..2..2}z
MUSTER	/dev/std[i]n
MUSTER	/dev/{stdin,null}
MUSTER	a*
MUSTER	?1
MUSTER	[ab]?
MUSTER	~
MUSTER	~/x
MUSTER	a=~/x
MUSTER	"$((1+1))"*
FAELLE
rm -rf "${T}"
exit "${abw}"
