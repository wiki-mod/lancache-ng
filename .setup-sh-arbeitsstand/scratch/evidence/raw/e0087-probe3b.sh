# C013 Probe 3b (Gegenprobe zu Probe 3): Dienst ohne relative Bind-Quelle. Legt ein "create" über den realen Pfad einen über den
# Link angelegten Container neu an, und welches working_dir-Label bleibt? Sonst wie Probe 3.
set -u
O=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0087-probe3b
mkdir -p -- "$O/real/stack"
ln -sfn real "$O/link"
printf '%s\n' 'name: probe-e0087' 'services:' '  a:' '    image: debian:trixie' '    pull_policy: never' '    command: ["true"]' > "$O/real/stack/docker-compose.yml"
lab() { docker ps -a --filter label=com.docker.compose.project=probe-e0087 \
  --format '{{.ID}} {{.Label "com.docker.compose.project.working_dir"}} {{.Label "com.docker.compose.config-hash"}}'; }
echo "=== 1 create ueber Link"; docker compose -f "$O/link/stack/docker-compose.yml" create 2>&1; echo "rc=$?"; lab
echo "=== 2 create ueber realen Pfad"; docker compose -f "$O/real/stack/docker-compose.yml" create 2>&1; echo "rc=$?"; lab
echo "=== 3 Filter exakt auf realen Pfad"; docker ps -aq --filter "label=com.docker.compose.project.working_dir=$O/real/stack" | wc -l
echo "=== Aufraeumen"; docker compose -f "$O/real/stack/docker-compose.yml" down 2>&1; echo "rc=$?"
echo "Rest Container: $(docker ps -aq --filter label=com.docker.compose.project=probe-e0087 | wc -l)"
echo "Rest Netze: $(docker network ls -q --filter name=probe-e0087 | wc -l)"
