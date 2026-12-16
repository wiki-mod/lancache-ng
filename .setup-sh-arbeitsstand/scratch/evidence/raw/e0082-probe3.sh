# C008 Probe 3: (a) echter Update-Pfad migrate_env_for_update der Baseline mit DHCP_MODE=dnsmasq-proxy und schemagültigen Werten;
# Stub .arbeit/e0082-probe/stub/docker: nur "docker volume ls" leer (kein Daemon), sonst echte CLI.
# jq als Debian-Paket (vorher per apt-get download nach .arbeit/e0082-probe/debs geholt) ohne Netz installiert.
# (b) TTL-Prüfer bei in der .env angehobenem UI_SESSION_TTL_MAX_SECONDS. debian:trixie, --network none, Arbeitskopie .arbeit/e0082-probe.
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
for v in 'DHCP_NTP_SERVERS=pool.ntp.org:123' 'DHCP_NTP_SERVERS=2001:db8::1' 'DHCP_PROXY_INTERFACE=eth0 eth1' 'DHCP_SUBNET_START=10.0.0.5' 'DHCP_NTP_SERVERS=pool.ntp.org' $'DHCP_MODE=dnsmasq-relay\nUPSTREAM_DHCP_IP=2001:db8::1' $'DHCP_MODE=dnsmasq-relay\nUPSTREAM_DHCP_IP=192.0.2.1'; do
  { base; printf '%s\n' "$v"; } > "$W/deploy/prod/.env"
  printf '\n=== (a) %s\n' "$v"
  run 'migrate_env_for_update deploy/prod 1 2>&1 | grep -E "✗|⚠|✓|▶" | tail -n 4'
done
{ base; printf '%s\n' 'UI_SESSION_TTL_MAX_SECONDS=63072000' 'UI_SESSION_TTL_SECONDS=40000000'; } > "$W/deploy/prod/.env"
printf '\n=== (b) .env: MAX=63072000, TTL=40000000\n'
run 'validate_ui_session_ttl_seconds 40000000 deploy/prod/.env; echo "rc=$?"'
