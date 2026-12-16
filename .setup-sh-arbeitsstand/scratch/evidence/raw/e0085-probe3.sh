# C011 Probe 3 (Advisor zu V-24/B): Volume- und Containernamen aus "setup.sh compose deploy/prod config --format json" (Baseline 37921576),
# A ohne Steuervariable, B COMPOSE_PROJECT_NAME=probe in der Prozessumgebung. Gleiche Umgebung wie Probe 2; JSON wird auf dem Host mit jq ausgewertet.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
O=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0085-probe3
mkdir -p -- "$O"
E="$W/deploy/prod/.env"; cp -p "$E" "$E.probe-e0085c-vorher"
printf '%s\n' IP_HTTP=10.0.0.20 DHCP_MODE=off LANCACHE_IMAGE_REGISTRY=ghcr.io LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_IMAGE_TAG=v0.0.0 \
  LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0 LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0 LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0 \
  LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0 LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0 SNMP_COMMUNITY=s DDNS_TSIG_KEY=k PDNS_API_KEY=p > "$E"
for v in A B; do
  pre=''; [ "$v" = B ] && pre='COMPOSE_PROJECT_NAME=probe '
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie bash -c "cd /r && ${pre}bash setup.sh compose deploy/prod config --format json" > "$O/$v.json" 2> "$O/$v.err"
  printf '\n=== %s: compose-rc=%s\n' "$v" "$?"
  jq -c '{name, volumes: (.volumes|map_values(.name)), networks: (.networks|map_values(.name)), container_name: (.services|map_values(.container_name))}' "$O/$v.json"
done
mv -- "$E.probe-e0085c-vorher" "$E"
