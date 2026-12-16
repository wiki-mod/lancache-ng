# C024 Probe 3 zu V-71: Konvergenz nach einem gescheiterten Rückweg, zwei Fronten im Vergleich (echte Funktionen aus kopf.sh).
# A (Form von apply_env_change_gated I-0419, Fall rc 2, 9306/9321): pause_convergence_until_exit, dann die_with_recovery_help.
# B (Form von perform_stack_update_flow I-0366, Fall rc 2, 7872/7928-7931): start_update_convergence_pause, trap - EXIT,
#   UPDATE_CONVERGENCE_COMPLETED=1, die_convergence_kept_paused.
# Jeder Fall läuft als eigener bash-Prozess; den Unit-Zustand liest danach der umgebende Prozess aus den Stub-Dateien.
# Ausgangszustand wie nach dem Install: Converge-Timer aktiv und aktiviert. Nur im Container debian:trixie, --network none, read-only.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
T=$(mktemp -d "${TMPDIR:?}/e0098-probe3.XXXXXX")
cat > "$T/stubs.sh" <<'E'
host_unit_exists() { return 0; }
host_unit_active() { [[ "$(cat "/tmp/st/$1.active")" = 1 ]]; }
host_unit_enabled() { [[ "$(cat "/tmp/st/$1.enabled")" = 1 ]]; }
host_unit_action() {
  case "$2" in
    start) echo 1 > "/tmp/st/$1.active" ;; stop) echo 0 > "/tmp/st/$1.active" ;;
    enable) echo 1 > "/tmp/st/$1.enabled" ;; disable) echo 0 > "/tmp/st/$1.enabled" ;;
  esac
  echo "   ACTION $2 $1"
}
host_unit_command() { printf 'systemctl %s %s\n' "$2" "$1"; }
E
cat > "$T/fall.sh" <<'E'
fall="${1:-}"
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
source /t/stubs.sh
LANCACHE_REPO_URL=https://example.invalid/repo
if [[ "$fall" = A ]]; then
  pause_convergence_until_exit
  die_with_recovery_help "The new external DNS setting failed the health gate, and going back to the previous external DNS setting failed too. Manual recovery required." /r/deploy/prod
else
  start_update_convergence_pause
  trap - EXIT
  UPDATE_CONVERGENCE_COMPLETED=1
  die_convergence_kept_paused "The update failed its health gate, and the rollback to the pre-update backup failed too." /r/deploy/prod
fi
E
cat > "$T/rahmen.sh" <<'E'
mkdir -p /tmp/st
for u in lancache-converge.timer lancache-converge.service; do echo 0 > "/tmp/st/$u.active"; echo 0 > "/tmp/st/$u.enabled"; done
echo 1 > /tmp/st/lancache-converge.timer.active; echo 1 > /tmp/st/lancache-converge.timer.enabled
bash /t/fall.sh "$1"
echo "rc des Falls: $?"
echo "Converge-Timer danach: aktiv=$(cat /tmp/st/lancache-converge.timer.active) aktiviert=$(cat /tmp/st/lancache-converge.timer.enabled)"
E
for fall in A B; do
  printf '\n=== Fall %s, debian:trixie --network none\n' "$fall"
  docker run --rm --network none -v "$W:/r:ro" -v "$T:/t:ro" debian:trixie timeout 120 bash /t/rahmen.sh "$fall" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
done
cd "${T%/*}" && rm -r -- "${T##*/}"
