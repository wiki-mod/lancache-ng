# C011 Probe 2 (H2): Projektname bei "setup.sh compose deploy/prod config --format json" (Baseline 37921576):
# A ohne Steuervariable, B COMPOSE_PROJECT_NAME=probe in der Prozessumgebung, C COMPOSE_PROJECT_NAME=probe in .env.local, D in .env.
# debian:trixie, --network none, Docker-CLI/Compose-Plugin/musl-Lader des Hosts nur lesend, kein Socket. .env wird gesichert und zurückgesetzt, .env.local danach entfernt.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
E="$W/deploy/prod/.env"; cp -p "$E" "$E.probe-e0085b-vorher"
basis() { printf '%s\n' IP_HTTP=10.0.0.20 DHCP_MODE=off LANCACHE_IMAGE_REGISTRY=ghcr.io LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_IMAGE_TAG=v0.0.0 \
  LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0 LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0 LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0 \
  LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0 LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0 SNMP_COMMUNITY=s DDNS_TSIG_KEY=k PDNS_API_KEY=p; }
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie bash -c "cd /r && $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
q='bash setup.sh compose deploy/prod config --format json > /tmp/o.json 2>/tmp/e.txt; rc=$?; grep -m1 -E "^  \"name\"" /tmp/o.json; grep -m1 -oE "\"COMPOSE_PROJECT\": \"[^\"]*\"" /tmp/o.json; echo compose-rc=$rc'
basis > "$E"
printf '\n=== A: ohne Steuervariable\n'; run "$q"
printf '\n=== B: COMPOSE_PROJECT_NAME=probe in der Prozessumgebung\n'; run "COMPOSE_PROJECT_NAME=probe $q"
printf '\n=== C: COMPOSE_PROJECT_NAME=probe in .env.local\n'; printf 'COMPOSE_PROJECT_NAME=probe\n' > "$W/deploy/prod/.env.local"; run "$q"; rm -f -- "$W/deploy/prod/.env.local"
printf '\n=== D: COMPOSE_PROJECT_NAME=probe in .env\n'; { basis; echo COMPOSE_PROJECT_NAME=probe; } > "$E"; run "$q"
mv -- "$E.probe-e0085b-vorher" "$E"
