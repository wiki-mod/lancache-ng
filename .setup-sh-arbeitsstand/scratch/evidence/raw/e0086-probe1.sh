# C012 Probe 1 (H2): Behält ein gestoppter Container mit Healthcheck State.Health.Status? Zeigt, was service_container_state
# (setup.sh 6851-6857: Health-Urteil vor State.Status) und Rust Health::from_inspect (lng.rs 13536-13556: State.Status zuerst) liefern.
# Wegwerf-Container aus debian:trixie, --network none, Name e0086-probe1, am Ende entfernt.
n=e0086-probe1
docker rm -f "$n" >/dev/null 2>&1
docker run -d --name "$n" --network none --health-cmd true --health-interval 1s --health-start-period 0s debian:trixie sleep 300 >/dev/null
for i in $(seq 1 30); do h=$(docker inspect --format '{{.State.Health.Status}}' "$n"); [ "$h" = healthy ] && break; sleep 1; done
printf 'laufend:   Status=%s Health=%s\n' "$(docker inspect --format '{{.State.Status}}' "$n")" "$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$n")"
docker stop -t 1 "$n" >/dev/null
printf 'gestoppt:  Status=%s Health=%s ExitCode=%s\n' "$(docker inspect --format '{{.State.Status}}' "$n")" "$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$n")" "$(docker inspect --format '{{.State.ExitCode}}' "$n")"
docker rm "$n" >/dev/null && echo entfernt
docker version --format 'Docker-Engine {{.Server.Version}}'
