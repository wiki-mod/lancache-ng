# C024 Probe 2 zu H1: die ganze Übergabe mit den echten Funktionen der Baseline (kopf.sh, Präfix bis 10358).
# Eltern: start_update_convergence_pause (wie 7872) -> export_update_resume_state (wie 7715) -> exec_setup_sh (wie 7716).
# Kind (neuer Prozess, lädt kopf.sh neu): update_resume_handoff (wie 7839) -> resume_lancache_convergence_after_update (wie 7948).
# Units sind Stubs mit Zustand in Dateien (aktiv/aktiviert), damit der Zustand die Prozessgrenze übersteht.
# Ausgangszustand wie nach dem Install (enable_stack_units 11345, start_stack_units 11357): Timer aktiv und aktiviert, Dienst inaktiv.
# Kontrolle: derselbe Ablauf ohne exec (Pause und Wiederaufnahme im selben Prozess).
# Nur im Container debian:trixie, --network none, Wegwerfkopie read-only.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
T=$(mktemp -d "${TMPDIR:?}/e0098-probe2.XXXXXX")
cat > "$T/stubs.sh" <<'E'
host_unit_exists() { return 0; }
host_unit_active() { [[ "$(cat "/tmp/st/$1.active")" = 1 ]]; }
host_unit_enabled() { [[ "$(cat "/tmp/st/$1.enabled")" = 1 ]]; }
host_unit_action() {
  case "$2" in
    start) echo 1 > "/tmp/st/$1.active" ;; stop) echo 0 > "/tmp/st/$1.active" ;;
    enable) echo 1 > "/tmp/st/$1.enabled" ;; disable) echo 0 > "/tmp/st/$1.enabled" ;;
  esac
  echo "   [pid $$] ACTION $2 $1"
}
host_unit_command() { printf 'systemctl %s %s\n' "$2" "$1"; }
zustand() {
  local u
  for u in lancache-converge.timer lancache-converge.service; do
    printf '   %s: aktiv=%s aktiviert=%s\n' "$u" "$(cat "/tmp/st/$u.active")" "$(cat "/tmp/st/$u.enabled")"
  done
}
E
cat > "$T/kind.sh" <<'E'
#!/bin/bash
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
source /t/stubs.sh
echo "Kind [pid $$] nach dem Laden: TIMER_WAS_ACTIVE=$CONVERGENCE_TIMER_WAS_ACTIVE TIMER_WAS_ENABLED=$CONVERGENCE_TIMER_WAS_ENABLED SERVICE_WAS_ACTIVE=$CONVERGENCE_SERVICE_WAS_ACTIVE"
update_resume_handoff
resume_lancache_convergence_after_update
echo "Kind: Zustand nach der Wiederaufnahme (wie 7948):"
zustand
E
cat > "$T/eltern.sh" <<'E'
fall="${1:-}"  # vor "set -- help" sichern, das die Positionsparameter ersetzt
mkdir -p /tmp/st
for u in lancache-converge.timer lancache-converge.service; do echo 0 > "/tmp/st/$u.active"; echo 0 > "/tmp/st/$u.enabled"; done
echo 1 > /tmp/st/lancache-converge.timer.active; echo 1 > /tmp/st/lancache-converge.timer.enabled
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
source /t/stubs.sh
echo "Eltern [pid $$] Ausgangszustand:"; zustand
start_update_convergence_pause
echo "Eltern nach der Pause: TIMER_WAS_ACTIVE=$CONVERGENCE_TIMER_WAS_ACTIVE TIMER_WAS_ENABLED=$CONVERGENCE_TIMER_WAS_ENABLED SERVICE_WAS_ACTIVE=$CONVERGENCE_SERVICE_WAS_ACTIVE"
zustand
if [[ "$fall" = ohne-exec ]]; then
  resume_lancache_convergence_after_update
  echo "Kontrolle ohne exec: Zustand nach der Wiederaufnahme:"; zustand
  trap - EXIT
  exit 0
fi
export_update_resume_state /r main 0000000
cp /t/kind.sh /tmp/kind.sh
exec_setup_sh /tmp/kind.sh "the stack was not changed." update /r/deploy/prod
E
for fall in mit-exec ohne-exec; do
  printf '\n=== %s, debian:trixie --network none\n' "$fall"
  docker run --rm --network none -v "$W:/r:ro" -v "$T:/t:ro" debian:trixie timeout 120 bash /t/eltern.sh "$fall" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
done
cd "${T%/*}" && rm -r -- "${T##*/}"
