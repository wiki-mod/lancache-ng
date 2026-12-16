#!/usr/bin/env bash
# Fehlerinjektion fuer den ERR-Trap von evidence/raw/pruef-stderr.sh; je Fall ein Lauf.
# Aufruf: bash e0050e-err-trap-probe.sh <logdatei> <fall> <arbeitsverzeichnis>
set -u
source /opt/lancache_ng/scratch/setup.sh/evidence/raw/pruef-stderr.sh "${1:?}"
w=${3:?}
f(){ cat /nicht/da >/dev/null 2>&1; echo "f weiter"; }
case ${2:?} in
  gueltig) echo ok; printf 'INFO\tx\n' >&2 ;;
  ohneinfo) echo ok ;;
  cmp) printf a >"${w}/a"; printf b >"${w}/b"; cmp -s "${w}/a" "${w}/b"; echo "nach cmp" ;;
  pipe) false | cat; echo "nach pipe" ;;
  subst) x=$(false); echo "nach subst x=${x}" ;;
  arg) y=$(false; echo y); printf '%s\n' "${y}"; echo "nach arg" ;;
  funk) f; echo "nach funk" ;;
  erwartet) printf a >"${w}/a"; printf b >"${w}/b"; rc=0; cmp -s "${w}/a" "${w}/b" || rc=$?; echo "rc ${rc}" ;;
  bedingung) if false | cat; then echo ja; else echo nein; fi ;;
  *) echo "FEHLER: unbekannter Fall ${2}"; exit 2 ;;
esac
