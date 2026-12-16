# C022 Probe 2: Bool-Schlüssel der .env in anderer Schreibform als 1 (Rust parse_bool: true/yes/on gelten als an).
# Aufbau wie E-0094 Probe 3: debian:trixie, --network none, Arbeitskopie .arbeit/e0082-probe (kopf.sh = Baseline-Kopf, set -euo pipefail).
# A/B: reconcile_auto_update_timer_state 8293 mit Stubs für host_unit_* (nur Ausgabe der Aktion).
# C/D: lancache_auto_update_should_proceed 8133 (Entscheidung des Auto-Update-Laufs).
# E/F: prompt_dns_local_reverse_zones 762 im list-prompts-Modus (Vorgabe wird übernommen, kein Terminal nötig).
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie timeout 120 bash -c "dpkg -i /r/debs/*.deb >/dev/null 2>&1; export PATH=/r/stub:$PATH; cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1; $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
stubs='host_unit_exists() { return 0; }; host_unit_name() { printf "%s\n" "$1"; }; host_unit_enabled() { return 0; }; host_unit_active() { return 0; }; host_unit_action() { echo "AKTION: $2 $1"; };'
for v in true 1; do
  printf 'IP_HTTP=10.0.0.10\nAUTO_UPDATE_ENABLED=%s\n' "$v" > "$W/deploy/prod/.env"
  printf '\n=== A/B Timer-Abgleich, AUTO_UPDATE_ENABLED=%s (Timer ist aktiv und eingeschaltet)\n' "$v"
  run "$stubs reconcile_auto_update_timer_state deploy/prod/.env"
  printf '\n=== C/D Auto-Update-Entscheidung, Wert %s\n' "$v"
  run "lancache_auto_update_should_proceed $v latest v1 v1 ''"
done
for v in true 1; do
  printf '\n=== E/F PTR-Frage (configure-upstream-dns), gespeicherter Wert %s, DHCP_MODE=off\n' "$v"
  run "WIZARD_INTROSPECT_MODE=1; prompt_dns_local_reverse_zones $v off; echo \"Ergebnis DNS_LOCAL_REVERSE_ZONES=\$DNS_LOCAL_REVERSE_ZONES\"; echo \"Anzeige 9562: \$([[ $v = 1 ]] && echo on || echo off)\""
done
# Berichtigt nach dem ersten Lauf (E-0096 §3.8): die Proben-.env bestand vorher; zurückspielen statt löschen.
cp -p -- /opt/lancache_ng/scratch/setup.sh/.arbeit/e0094-probe3-env-vorher "$W/deploy/prod/.env" && cmp "$W/deploy/prod/.env" /opt/lancache_ng/scratch/setup.sh/.arbeit/e0094-probe3-env-vorher && echo "Proben-.env zurückgespielt, cmp gleich"
