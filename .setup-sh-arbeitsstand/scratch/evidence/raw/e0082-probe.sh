# C008 Probe V-24: echter "setup.sh compose deploy/prod config --environment" (Baseline = origin/current_dev 3792157),
# einmal ohne, einmal mit exportiertem IP_HTTP bzw. CACHE_MAX_GB in der Prozessumgebung; daneben get_env_var-Sicht.
# Lauf in debian:trixie, --network none, Docker-CLI, Compose-Plugin und musl-Lader des Hosts (Alpine) nur lesend eingehängt, kein Socket.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
cat > "$W/deploy/prod/.env" <<'E'
IP_HTTP=10.0.0.10
CACHE_MAX_GB=500
DHCP_MODE=off
LANCACHE_IMAGE_REGISTRY=ghcr.io
LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
LANCACHE_IMAGE_TAG=v0.0.0
LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0
LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0
LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0
LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0
LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0
SNMP_COMMUNITY=s
DDNS_TSIG_KEY=k
PDNS_API_KEY=p
E
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie bash -c "cd /r && $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
printf '\n=== A: ohne Prozesswert\n'
run 'bash setup.sh compose deploy/prod config --environment | grep -E "^(IP_HTTP|CACHE_MAX_GB)="'
printf '\n=== B: IP_HTTP=10.9.9.9 CACHE_MAX_GB=7 exportiert\n'
run 'IP_HTTP=10.9.9.9 CACHE_MAX_GB=7 bash setup.sh compose deploy/prod config --environment | grep -E "^(IP_HTTP|CACHE_MAX_GB)="'
printf '\n=== C: B, Wirkung im gerenderten Compose (Ports/Umgebung mit IP_HTTP bzw. CACHE_MAX_GB)\n'
run 'IP_HTTP=10.9.9.9 CACHE_MAX_GB=7 bash setup.sh compose deploy/prod config | grep -nE "10\.9\.9\.9|10\.0\.0\.10|CACHE_MAX_GB"'
printf '\n=== D: setup.sh-Sicht get_env_var bei exportiertem Prozesswert\n'
run 'IP_HTTP=10.9.9.9 bash -c "set -- help; source ./kopf.sh >/dev/null 2>&1; get_env_var IP_HTTP deploy/prod/.env; echo"'
