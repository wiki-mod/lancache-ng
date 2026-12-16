# shellcheck shell=bash
# Gemeinsam fuer die Pruefskripte (cmpclosure, cmpcalls, cmpstate, cmpeffects, p1check, e0047-belege, e0047-negcontrol).
# Leitet stderr in eine Datei. Am Ende: INFO-Zeilen auf stdout; jede andere stderr-Zeile wird ausgegeben und setzt rc auf mindestens 1.
# Jeder Befehl mit rc != 0, dessen rc das Skript nicht auswertet (if, while, until, &&, ||, !), schreibt ueber den ERR-Trap
# "FEHLER rc <n> <datei>:<zeile>: <befehl>" nach stderr. -E: auch in Funktionen, $(...) und Subshells; pipefail: auch fuer
# jeden Befehl einer Pipeline. Ein erwarteter rc != 0 wird daher ausdruecklich ausgewertet, z. B. rc=0; befehl || rc=$?
# Nutzung: source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" <logdatei>; optional PRUEF_AUFRAEUMEN="pfad ..." (Dateien/Verzeichnisse, am Ende geloescht)
set -E -o pipefail
PRUEF_ERRLOG=$1
exec 2>"${PRUEF_ERRLOG}"
pruef_fehler(){ printf 'FEHLER rc %s %s:%s: %s\n' "$1" "$2" "$3" "$4" >&2; }
trap 'pruef_fehler "$?" "${BASH_SOURCE[0]##*/}" "${LINENO}" "${BASH_COMMAND}"' ERR
pruef_stderr_ende(){
  local rc=$? f
  trap - ERR
  awk '/^INFO\t/' "${PRUEF_ERRLOG}"
  f=$(awk '!/^INFO\t/' "${PRUEF_ERRLOG}")
  if [[ -n "${f}" ]]; then
    echo "FEHLER Werkzeugmeldungen auf stderr:"; printf '%s\n' "${f}"
    if [[ ${rc} -eq 0 ]]; then rc=1; fi
  fi
  if [[ -n "${PRUEF_AUFRAEUMEN:-}" ]]; then
    local -a weg; read -r -a weg <<<"${PRUEF_AUFRAEUMEN}"; rm -rf -- "${weg[@]}"
  fi
  exit "${rc}"
}
trap pruef_stderr_ende EXIT
