# Jede Kombination aus Health, Status, Neustartregel, Exit-Code; der Nachbau wertet beide Formate aus
. /w/$1.fn; print_error() { echo "ERR $*"; }; service_container_id() { echo c1; }
docker() { local f="$3"; [[ -z "${KAPUTT:-}" ]] || return 1
  f="${f//'{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}'/${H:--}}"; f="${f//'{{if .State.Health}}{{.State.Health.Status}}{{end}}'/$H}"
  f="${f//'{{.State.Status}}'/$S}"; f="${f//'{{.State.ExitCode}}'/$E}"; f="${f//'{{.HostConfig.RestartPolicy.Name}}'/$R}"; printf '%s\n' "$f"; }
for H in "" healthy unhealthy starting; do for S in created running paused restarting removing exited dead; do for R in no on-failure always unless-stopped ""; do for E in 0 1 137; do echo "[$H|$S|$R|$E] $(service_container_state x)"; done; done; done; done
KAPUTT=1; service_container_state x
