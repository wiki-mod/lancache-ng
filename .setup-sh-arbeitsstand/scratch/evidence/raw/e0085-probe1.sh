# C011 Probe 1 (DK-3): direkter "docker compose -f deploy/prod/docker-compose.yml config" (Doku-Anweisung docs/README.md 697,
# CONTRIBUTING.md 184/226) gegenüber "setup.sh compose deploy/prod config" auf derselben .env (Baseline 37921576).
# debian:trixie, --network none, Docker-CLI/Compose-Plugin/musl-Lader des Hosts nur lesend, kein Socket. .env der Arbeitskopie wird danach zurückgesetzt.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
E="$W/deploy/prod/.env"; cp -p "$E" "$E.probe-e0085-vorher"
printf '%s\n' IP_HTTP=10.0.0.20 DHCP_MODE=off LANCACHE_IMAGE_REGISTRY=ghcr.io LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_IMAGE_TAG=v0.0.0 \
  LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0 LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0 LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0 \
  LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0 LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0 SNMP_COMMUNITY=s DDNS_TSIG_KEY=k PDNS_API_KEY=p > "$E"
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie bash -c "cd /r && $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
printf '\n=== A: docker compose -f deploy/prod/docker-compose.yml config -q (wie Doku)\n'
run 'docker compose -f deploy/prod/docker-compose.yml config -q > /tmp/a.txt 2>&1; rc=$?; grep -c "variable is not set" /tmp/a.txt; grep -v "variable is not set" /tmp/a.txt | head -3; echo compose-rc=$rc'
printf '\n=== B: setup.sh compose deploy/prod config -q\n'
run 'bash setup.sh compose deploy/prod config -q > /tmp/b.txt 2>&1; rc=$?; head -3 /tmp/b.txt; echo compose-rc=$rc'
mv -- "$E.probe-e0085-vorher" "$E"
