# C013 Probe 3 (Advisor-Runde 5): Welches working_dir-Label und welche Bind-Quelle setzt Compose beim Anlegen über einen
# Symlink-Pfad, und was passiert beim folgenden "up" über den realen Pfad? Echter Daemon, nur "create" (kein Start), lokales
# Image debian:trixie (kein Pull), eigener Projektname probe-e0087, Aufräumen mit "down" und Leerprüfung.
set -u
O=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0087-probe3
mkdir -p -- "$O/real/stack/x"
ln -sfn real "$O/link"
printf '%s\n' 'name: probe-e0087' 'services:' '  a:' '    image: debian:trixie' '    pull_policy: never' '    command: ["true"]' \
  '    volumes:' '      - ./x:/x:ro' > "$O/real/stack/docker-compose.yml"
docker compose version
lab() { docker ps -a --filter label=com.docker.compose.project=probe-e0087 \
  --format '{{.ID}} {{.Label "com.docker.compose.project.working_dir"}} {{.Label "com.docker.compose.config-hash"}}'; }
src() { for c in $(docker ps -aq --filter label=com.docker.compose.project=probe-e0087); do
  docker inspect --format '{{range .Mounts}}{{.Source}}{{end}}' "$c"; done; }
echo "=== 1 create ueber Link"; docker compose -f "$O/link/stack/docker-compose.yml" create 2>&1; echo "rc=$?"; lab; src
echo "=== 2 create ueber realen Pfad"; docker compose -f "$O/real/stack/docker-compose.yml" create 2>&1; echo "rc=$?"; lab; src
echo "=== 3 Filter exakt auf realen Pfad"; docker ps -aq --filter "label=com.docker.compose.project.working_dir=$O/real/stack" | wc -l
echo "=== 3b Filter exakt auf Link-Pfad"; docker ps -aq --filter "label=com.docker.compose.project.working_dir=$O/link/stack" | wc -l
echo "=== Aufraeumen"; docker compose -f "$O/real/stack/docker-compose.yml" down 2>&1; echo "rc=$?"
echo "Rest Container: $(docker ps -aq --filter label=com.docker.compose.project=probe-e0087 | wc -l)"
echo "Rest Netze: $(docker network ls -q --filter name=probe-e0087 | wc -l)"
