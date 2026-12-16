# C008 Probe 1b: V-24 unter Debians docker-compose 2.26.1-4 (offline per dpkg): gerendertes "setup.sh compose deploy/prod config" mit IP_HTTP aus der Prozessumgebung gegen den .env-Wert; Kontrolle ohne Prozesswert.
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
  docker run --rm --network none -v "$W:/r" -v /opt/lancache_ng/tmp/debs-compose:/c:ro \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro \
    debian:trixie timeout 120 bash -c "dpkg -i /r/debs/*.deb /c/*.deb >/dev/null 2>&1; export PATH=/r/stub:$PATH; cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1; $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
{ base; printf '%s\n' 'HTTPS_ENABLED=0'; } > "$W/deploy/prod/.env"
printf '\n=== .env IP_HTTP=10.0.0.10, Prozess IP_HTTP=10.9.9.9\n'
run 'docker compose version; r=0; IP_HTTP=10.9.9.9 bash setup.sh compose deploy/prod config > /tmp/c 2>&1 || r=$?; echo "config-rc=$r"; grep -m2 -n host_ip /tmp/c || :; [ "$r" = 0 ] || tail -n 3 /tmp/c'
printf '\n=== Kontrolle: .env IP_HTTP=10.0.0.10, kein Prozesswert\n'
run 'r=0; bash setup.sh compose deploy/prod config > /tmp/c 2>&1 || r=$?; echo "config-rc=$r"; grep -m2 -n host_ip /tmp/c || :'
