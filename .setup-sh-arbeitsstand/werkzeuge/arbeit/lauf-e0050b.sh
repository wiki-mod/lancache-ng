#!/usr/bin/env bash
# Aufruf: bash .arbeit/lauf-e0050b.sh   (im Scratch-Wurzelverzeichnis; schreibt das Protokoll nach stdout)
# Sechs Pruefskripte, e0049-formen, die Gegenprobe (E-0050 §13) und die Negativkontrolle auf dem aktuellen HEAD; Ausgaben in .arbeit/lauf-e0050b,
# danach cmp gegen die committeten Belege. Gibt jeden Befehl, Start-/Endzeit und rc aus.
# rc 0: alle Laeufe rc 0, alle Vergleiche gleich, keine stderr-Zeile ausser INFO; sonst rc 1. Jeder eigene Befehl mit
# unausgewertetem rc != 0 setzt rc >= 1 (pruef-stderr.sh, Log unter TMPDIR, am Ende geloescht).
set -u
D=/opt/lancache_ng/scratch/setup.sh
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
O=/opt/lancache_ng/scratch/setup.sh/.arbeit/lauf-e0050b
export TMPDIR=/opt/lancache_ng/scratch/setup.sh/.arbeit/tmp
cd "${D:?}" || exit 2
rm -rf "${O:?}"; mkdir -p "${O:?}"
PRUEF_AUFRAEUMEN="${TMPDIR}/lauf-e0050b-stderr.log"
# shellcheck source=SCRIPTDIR/../evidence/raw/pruef-stderr.sh
source evidence/raw/pruef-stderr.sh "${TMPDIR}/lauf-e0050b-stderr.log" || exit 2
fehl=0
zeit(){ TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z'; }
lauf(){ # Name Befehl...: stdout nach $O/Name.out, stderr nach $O/Name.err; rc = rc des Befehls
  local n=$1 t rc=0; shift
  printf '\n$ %s >%s.out 2>%s.err\n' "$*" "${n}" "${n}" || return 2
  t=$(zeit) || exit 2
  printf 'Start %s\n' "${t}" || return 2
  "$@" >"${O}/${n}.out" 2>"${O}/${n}.err" || rc=$?
  t=$(zeit) || exit 2
  printf 'Ende %s, rc %s\n' "${t}" "${rc}" || return 2
  return "${rc}"
}
vergleich(){ # Name Beleg
  printf '$ cmp %s.out %s: ' "$1" "$2"
  if cmp -s "${O}/$1.out" "$2"; then echo gleich; else echo ABWEICHUNG; fehl=1; fi
}
echo "Treiber (.arbeit/lauf-e0050b.sh):"
cat "$0"
echo
kopf=$(git rev-parse --short HEAD) || exit 2
git status --short >"${O}/git-status.txt" || exit 2
n_st=$(awk 'END{print NR}' "${O}/git-status.txt")
t=$(zeit) || exit 2
echo "HEAD ${kopf}, git status --short: ${n_st} Zeilen, ${t}"
np=$(nproc) || exit 2
echo "nproc ${np}"
lauf negcontrol bash evidence/raw/e0047-negcontrol.sh "${D}" "${O}/neg-w" "${M}" &
lauf_neg=$!
{
  lauf p1check bash evidence/raw/p1check.sh "${D}" "${M}" || fehl=1
  lauf cmpclosure bash evidence/raw/cmpclosure.sh "${D}" "${O}/w-closure" || fehl=1
  lauf cmpcalls bash evidence/raw/cmpcalls.sh "${D}" "${O}/w-calls" || fehl=1
  lauf cmpstate bash evidence/raw/cmpstate.sh "${D}" "${O}/w-state" || fehl=1
  lauf cmpeffects bash evidence/raw/cmpeffects.sh "${D}" || fehl=1
  lauf belege bash evidence/raw/e0047-belege.sh "${D}" "${O}/w-belege" "${M}" || fehl=1
  lauf formen bash evidence/raw/e0049-formen.sh "${D}" || fehl=1
  lauf gegenprobe bash evidence/raw/e0050-gegenprobe.sh "${D}" "${O}/w-gegen" || fehl=1
} >"${O}/sechs.log"
rc_neg=0; wait "${lauf_neg}" || rc_neg=$?
cat "${O}/sechs.log"
if [[ ${rc_neg} -ne 0 ]]; then echo "FEHLER: Lauf negcontrol rc ${rc_neg}"; fehl=1; fi
echo
vergleich p1check evidence/raw/p1check-after-e0050.out
vergleich cmpclosure evidence/raw/cmpclosure-after-e0049.out
vergleich cmpcalls evidence/raw/cmpcalls-after-e0050c.out
vergleich cmpstate evidence/raw/cmpstate-after-e0049.out
vergleich cmpeffects evidence/raw/cmpeffects-after-e0049.out
vergleich belege evidence/raw/e0047-belege-after-e0050c.out
vergleich formen evidence/raw/e0049-formen.out
vergleich negcontrol evidence/raw/e0050c-negcontrol.out
# Der Beleg ist das Protokoll von .arbeit/gegenprobe-beleg.sh; das Skript allein gibt nur dessen Block "gültiger Fall" aus
sed -n '/^\$ gültiger Fall$/,/^rc /p' evidence/raw/e0050-gegenprobe.out >"${O}/gegenprobe-block.txt" || exit 2
sed '1d;$d' "${O}/gegenprobe-block.txt" >"${O}/gegenprobe-soll.txt" || exit 2
vergleich gegenprobe "${O}/gegenprobe-soll.txt"
for n in p1check cmpclosure cmpcalls cmpstate cmpeffects belege formen gegenprobe negcontrol; do
  z_err=$(awk 'END{print NR}' "${O}/${n}.err")
  z_ohne=$(awk '!/^INFO/{n++} END{print n+0}' "${O}/${n}.err")
  printf '%s.err: %s Zeilen, davon ohne INFO: %s\n' "${n}" "${z_err}" "${z_ohne}"
  if [[ ${z_ohne} -ne 0 ]]; then fehl=1; fi
done
t=$(zeit) || exit 2
echo "Ende Treiber ${t}"
exit "${fehl}"
