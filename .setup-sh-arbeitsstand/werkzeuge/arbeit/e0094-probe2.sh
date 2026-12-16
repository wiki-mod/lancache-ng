# C020 Probe 2: Host-Bindung der HTTPS-Ports in Compose (docker compose config, keine Container).
# Fälle: Secondary ohne HTTPS heute (LISTEN_IP_HTTPS=127.0.0.1, wie cmd_secondary 10194), Secondary mit leerem LISTEN_IP_HTTPS
# (Zielbild EG-158), Secondary mit eigener HTTPS-IP (Kontrolle), Primary mit HTTPS_ENABLED=1 und leerem IP_HTTPS (V-64).
# Nachtrag Advisor-Runde 2: E = leeres LISTEN_IP_HTTPS mit gesetztem IP_HTTPS (HTTPS-IP der Primary), F = Loopback mit gesetztem IP_HTTPS.
# Gerendert wird nur die Portzuordnung (compose config); kein Daemon bindet.
# Aufbau wie E-0082 Probe 7b: debian:trixie, --network none, Debians docker-compose 2.26.1-4 und jq offline per dpkg,
# Stub .arbeit/e0082-probe/stub/docker (nur "docker volume ls" leer), Arbeitskopie .arbeit/e0082-probe; .env vorher gesichert.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
sec() { cat <<'S'
PRIMARY_URL=https://10.0.0.10:8443
DNS_SECONDARY_NAME=sec1
DNS_REPLICATION_ROLE=@ROLE@
IP_HTTP=10.0.0.10
LISTEN_IP=10.0.0.20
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
prim() { cat <<'E'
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
HTTPS_ENABLED=1
IP_HTTPS=
E
}
run() {
  docker run --rm --network none -v "$W:/r" -v /opt/lancache_ng/tmp/debs-compose:/c:ro \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro \
    debian:trixie timeout 120 bash -c "dpkg -i /r/debs/*.deb /c/*.deb >/dev/null 2>&1; export PATH=/r/stub:$PATH; cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1; $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
show='r=0; bash setup.sh compose deploy/prod config --format json > /tmp/c 2>&1 || r=$?; echo "config-rc=$r"; if [ "$r" = 0 ]; then for s in dns proxy; do jq -r --arg s "$s" '"'"'.services[$s].ports // [] | .[] | "\($s) \(.host_ip):\(.published) -> \(.target)/\(.protocol)"'"'"' /tmp/c; done; else tail -n 3 /tmp/c; fi'
for c in 'A|LISTEN_IP_HTTPS=127.0.0.1|DNS_HTTPS_HOST_PORT=|IP_HTTPS=' 'B|LISTEN_IP_HTTPS=|DNS_HTTPS_HOST_PORT=|IP_HTTPS=' 'C|LISTEN_IP_HTTPS=10.0.0.21|DNS_HTTPS_HOST_PORT=53|IP_HTTPS=10.0.0.11' 'E|LISTEN_IP_HTTPS=|DNS_HTTPS_HOST_PORT=|IP_HTTPS=10.0.0.11' 'F|LISTEN_IP_HTTPS=127.0.0.1|DNS_HTTPS_HOST_PORT=|IP_HTTPS=10.0.0.11'; do
  IFS='|' read -r name a b d <<< "$c"
  { sec; printf '%s\n' "$a" "$b" "$d"; } > "$W/deploy/prod/.env"
  printf '\n=== Secondary %s: %s %s %s\n' "$name" "$a" "$b" "$d"
  run 'role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY); sed -i "s/@ROLE@/$role/" deploy/prod/.env; set_compose_profiles deploy/prod deploy/prod/.env ""; install_dir_is secondary deploy/prod && echo "install_dir_is secondary: ja"; grep -E "^(COMPOSE_PROFILES|LISTEN_IP_HTTPS|DNS_HTTPS_HOST_PORT|IP_HTTPS)=" deploy/prod/.env; '"$show"
done
prim > "$W/deploy/prod/.env"
printf '\n=== Primary D: HTTPS_ENABLED=1 IP_HTTPS= (V-64)\n'
run 'install_dir_is prod deploy/prod && echo "install_dir_is prod: ja"; '"$show"
# Nachtrag Advisor-Runde 4: G/H = IP_HTTPS nur in der .env.local (zweite --env-file, 2623-2624).
# Die .env.local entsteht und verschwindet innerhalb desselben Container-Laufs.
for c in 'G|LISTEN_IP_HTTPS=|DNS_HTTPS_HOST_PORT=|IP_HTTPS=' 'H|LISTEN_IP_HTTPS=127.0.0.1|DNS_HTTPS_HOST_PORT=|IP_HTTPS='; do
  IFS='|' read -r name a b d <<< "$c"
  { sec; printf '%s\n' "$a" "$b" "$d"; } > "$W/deploy/prod/.env"
  printf '\n=== Secondary %s: %s %s %s, .env.local: IP_HTTPS=10.0.0.11\n' "$name" "$a" "$b" "$d"
  run 'role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY); sed -i "s/@ROLE@/$role/" deploy/prod/.env; set_compose_profiles deploy/prod deploy/prod/.env ""; printf "IP_HTTPS=10.0.0.11\n" > deploy/prod/.env.local; install_dir_is secondary deploy/prod && echo "install_dir_is secondary: ja"; '"$show"'; rm -f -- deploy/prod/.env.local'
done
