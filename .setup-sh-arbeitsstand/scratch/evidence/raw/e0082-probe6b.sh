# C008 Probe 6b: wie Probe 6, aber COMPOSE_PROFILES und DNS_REPLICATION_ROLE wie cmd_secondary 10226 über set_compose_profiles (ohne eigene Profile) gesetzt; Kontrollfall LISTEN_IP=10.0.0.20.
# Stub .arbeit/e0082-probe/stub/docker: nur "docker volume ls" leer (kein Daemon), sonst echte CLI.
# jq als Debian-Paket (vorher per apt-get download nach .arbeit/e0082-probe/debs geholt) ohne Netz installiert.
# debian:trixie, --network none, Arbeitskopie .arbeit/e0082-probe (Kopfzeilen 2-4 aus Probe 3 übernommen, Teil (b) gilt dort).
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
sec() { cat <<'S'
PRIMARY_URL=https://10.0.0.10:8443
DNS_SECONDARY_NAME=sec1
DNS_REPLICATION_ROLE=@ROLE@
IP_HTTP=10.0.0.10
IP_HTTPS=
DNS_HTTPS_HOST_PORT=
PDNS_API_KEY=p
SNMP_COMMUNITY=s
DDNS_TSIG_KEY=k
DDNS_TSIG_NAME=n
DNS_SECONDARY_ZONES=lan
DNS_LOCAL_REVERSE_ZONES=
LANCACHE_IMAGE_REGISTRY=ghcr.io
LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
LANCACHE_IMAGE_CHANNEL=
LANCACHE_IMAGE_TAG=v0.0.0
LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0
LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0
LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0
LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0
LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0
S
}
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie timeout 120 bash -c "dpkg -i /r/debs/*.deb >/dev/null 2>&1; export PATH=/r/stub:$PATH; cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1; $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
for v in 'LISTEN_IP=10.0.0.20'; do
  { sec; printf '%s\n' "$v" 'LISTEN_IP_HTTPS=127.0.0.1'; } > "$W/deploy/prod/.env"
  printf '\n=== Secondary-.env mit %s\n' "$v"
  run 'role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY); sed -i "s/@ROLE@/$role/" deploy/prod/.env; set_compose_profiles deploy/prod deploy/prod/.env ""; install_dir_is secondary deploy/prod && echo "install_dir_is secondary: ja ($role)"; grep -E "^(COMPOSE_PROFILES|DNS_REPLICATION_ROLE)=" deploy/prod/.env; cut -d= -f1 deploy/prod/.env | sort > /tmp/vor; r=0; ( migrate_env_for_update deploy/prod 1 ) > /tmp/o 2>&1 || r=$?; grep -E "✗|⚠|✓|▶" /tmp/o | tail -n 6; echo "migrate-rc=$r"; cut -d= -f1 deploy/prod/.env | sort > /tmp/nach; echo "neue Schlüssel: $(comm -13 /tmp/vor /tmp/nach | tr "\n" " ")"; grep -E "^(LISTEN_IP|DNS_REPLICATION_ROLE|COMPOSE_PROFILES|DHCP_MODE)=" deploy/prod/.env'
done
