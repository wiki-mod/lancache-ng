# C020 Probe 1: migrate_env_for_update der Baseline (Argument 1 wie Restore 6466; der Prüfblock 5389-5401 ist für 0 und 1 gleich)
# mit HTTPS_ENABLED=1 und leerem IP_HTTPS, dazu zwei Kontrollen. Aufbau wie E-0082 Probe 3: debian:trixie, --network none,
# Arbeitskopie .arbeit/e0082-probe (kopf.sh = Baseline-Kopf mit set -euo pipefail), Stub nur für "docker volume ls".
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
base() { cat <<'E'
IP_HTTP=10.0.0.10
CACHE_MAX_GB=500
LANCACHE_IMAGE_REGISTRY=ghcr.io
LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
LANCACHE_IMAGE_TAG=v0.0.0
DHCP_MODE=off
LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0
LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0
LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0
LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0
LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0
SNMP_COMMUNITY=s
DDNS_TSIG_KEY=k
PDNS_API_KEY=p
E
}
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie timeout 120 bash -c "dpkg -i /r/debs/*.deb >/dev/null 2>&1; export PATH=/r/stub:$PATH; cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1; $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
for v in $'HTTPS_ENABLED=1\nIP_HTTPS=' $'HTTPS_ENABLED=1\nIP_HTTPS=10.0.0.11' $'HTTPS_ENABLED=0\nIP_HTTPS='; do
  { base; printf '%s\n' "$v"; } > "$W/deploy/prod/.env"
  printf '\n=== %s\n' "${v//$'\n'/, }"
  run 'migrate_env_for_update deploy/prod 1 2>&1 | grep -E "✗|⚠|✓|▶" | tail -n 4'
  printf -- '--- .env danach: %s\n' "$(grep -E '^(HTTPS_ENABLED|IP_HTTPS)=' "$W/deploy/prod/.env" | tr '\n' ' ')"
done
