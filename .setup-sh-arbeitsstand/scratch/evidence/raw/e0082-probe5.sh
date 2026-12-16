# C008 Probe 5: wie Probe 4, zusätzlich openssl+libssl3t64 offline (debs), damit migrate_env_for_update über 5697 hinausläuft; IP_HTTP ohne HTTPS als IPv6 und als Nicht-Adresse.
# Stub .arbeit/e0082-probe/stub/docker: nur "docker volume ls" leer (kein Daemon), sonst echte CLI.
# jq als Debian-Paket (vorher per apt-get download nach .arbeit/e0082-probe/debs geholt) ohne Netz installiert.
# debian:trixie, --network none, Arbeitskopie .arbeit/e0082-probe (Kopfzeilen 2-4 aus Probe 3 übernommen, Teil (b) gilt dort).
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
base() { cat <<'E'
IP_HTTP=10.0.0.10
CACHE_MAX_GB=500
LANCACHE_IMAGE_REGISTRY=ghcr.io
LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
LANCACHE_IMAGE_TAG=v0.0.0
DHCP_MODE=dnsmasq-proxy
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
for v in $'HTTPS_ENABLED=0\nIP_HTTP=2001:db8::10' $'HTTPS_ENABLED=0\nIP_HTTP=kein-ip' $'HTTPS_ENABLED=0\nIP_HTTP=10.0.0.10' $'HTTPS_ENABLED=1\nIP_HTTP=2001:db8::10\nIP_HTTPS=10.0.0.11'; do
  { base | grep -v '^IP_HTTP='; printf '%s\n' "$v"; } > "$W/deploy/prod/.env"
  printf '\n=== %s\n' "${v//$'\n'/, }"
  run 'r=0; ( migrate_env_for_update deploy/prod 1 ) > /tmp/o 2>&1 || r=$?; grep -E "✗|⚠|✓|▶" /tmp/o | tail -n 6; echo "migrate-rc=$r"; grep -E "^(IP_HTTP|UI_BIND_IP)=" deploy/prod/.env'
done
