#!/usr/bin/env bash
# Fuehrt e0050e-err-trap-probe.sh fuer jeden Fall aus und gibt je Fall rc, stdout und Logdatei aus.
# Aufruf: bash e0050e-err-trap-lauf.sh   (schreibt nach stdout; Arbeitsverzeichnis per mktemp unter TMPDIR)
# rc 0; rc >= 1 bei unausgewertetem rc != 0 eines eigenen Befehls oder stderr-Zeile (pruef-stderr.sh, Log im
# Arbeitsverzeichnis, das am Ende geloescht wird). Der rc jedes Falls ist Ergebnis und steht in der Ausgabe.
w=$(mktemp -d) || exit 2
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw
PRUEF_AUFRAEUMEN=${w}
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "${R}/pruef-stderr.sh" "${w}/lauf-stderr.log" || exit 2
echo "bash ${BASH_VERSION}; Probe ${R}/e0050e-err-trap-probe.sh; Helfer ${R}/pruef-stderr.sh"
for fall in gueltig ohneinfo cmp pipe subst arg funk erwartet bedingung; do
  rc=0; bash "${R}/e0050e-err-trap-probe.sh" "${w}/${fall}.log" "${fall}" "${w}" > "${w}/${fall}.out" || rc=$?
  echo "== ${fall}: rc ${rc}"; echo "-- stdout:"; cat "${w}/${fall}.out"; echo "-- log:"; cat "${w}/${fall}.log"
done
