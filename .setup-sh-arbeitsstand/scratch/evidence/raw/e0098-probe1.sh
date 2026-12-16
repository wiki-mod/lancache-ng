# C024 Probe 1 zu H1 (I-0363, Manöverkritik 5.13).
# (a) Minimal: exportierte Variable, EXIT-Trap, exec wie exec_setup_sh (execfail, set +e), Kind weist auf oberster Ebene 0 zu.
# (b) Echte Datei: kopf.sh der Wegwerfkopie (Baseline-Präfix bis 10358, enthält 4352-4354) mit geerbten CONVERGENCE_*=1,
#     dann update_resume_handoff, resume_lancache_convergence_after_update true und convergence_resume_command.
#     host_unit_* sind überschrieben und geben nur aus. Kontrolle: dieselben Aufrufe mit nach dem Laden wieder gesetzten Werten.
# Ausführung: (a) debian:trixie mit --network none und lokal, (b) nur im Container (Wegwerfkopie read-only). Keine Datei der Wegwerfkopie wird geschrieben.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
T=$(mktemp -d "${TMPDIR:?}/e0098-probe1.XXXXXX")
cat > "$T/parent.sh" <<'E'
set -euo pipefail
export X=1
trap 'echo "PARENT-EXIT-TRAP lief"' EXIT
shopt -s execfail
set +e
exec bash "$(dirname "$0")/child.sh"
echo "exec fehlgeschlagen"
E
cat > "$T/child.sh" <<'E'
set -euo pipefail
echo "Kind vor der Zuweisung: X=${X-<unset>}"
X=0
echo "Kind nach X=0: X=$X; $(declare -p X)"
bash -c 'echo "Enkel sieht: X=${X-<unset>}"'
E
cat > "$T/b.sh" <<'E'
export LANCACHE_UPDATE_RESUMED=1 LANCACHE_UPDATE_REPO=/r CONVERGENCE_TIMER_WAS_ACTIVE=1 CONVERGENCE_TIMER_WAS_ENABLED=1 \
  CONVERGENCE_SERVICE_WAS_ACTIVE=1 LANCACHE_UPDATE_BASELINE="ui=1 dns=1"
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
echo "nach dem Laden: TIMER_WAS_ACTIVE=$CONVERGENCE_TIMER_WAS_ACTIVE TIMER_WAS_ENABLED=$CONVERGENCE_TIMER_WAS_ENABLED SERVICE_WAS_ACTIVE=$CONVERGENCE_SERVICE_WAS_ACTIVE"
host_unit_exists() { return 0; }
host_unit_action() { echo "ACTION $2 $1"; }
host_unit_command() { printf 'systemctl %s %s\n' "$2" "$1"; }
fall() {
  echo "-- $1"
  update_resume_handoff 2>&1 | sed 's/^/   handoff: /'
  resume_lancache_convergence_after_update true
  echo "   Wiederaufnahme-Befehl fuer den Bediener: [$(convergence_resume_command)]"
}
fall "wie geladen"
CONVERGENCE_TIMER_WAS_ACTIVE=1 CONVERGENCE_TIMER_WAS_ENABLED=1 CONVERGENCE_SERVICE_WAS_ACTIVE=1
fall "Kontrolle: Werte nach dem Laden wieder 1"
E
run_both() {
  local what="$1"; shift
  printf '\n=== %s, debian:trixie --network none\n' "$what"
  docker run --rm --network none -v "$W:/r:ro" -v "$T:/t:ro" debian:trixie timeout 120 bash "$@" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
  # (b) nur im Container: dort ist die Wegwerfkopie read-only eingebunden, lokal liefe der Top-Level-Code von kopf.sh schreibbar.
  [[ "$1" = /t/parent.sh ]] || return 0
  printf '\n=== %s, lokal %s\n' "$what" "$(bash -c 'echo $BASH_VERSION')"
  bash "$T/parent.sh" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
run_both "(a) minimal" /t/parent.sh
run_both "(b) kopf.sh" /t/b.sh
cd "${T%/*}" && rm -r -- "${T##*/}"
