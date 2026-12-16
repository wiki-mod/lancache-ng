# C020 Probe 3 (Advisor-Runde 3): wie Probe 1, aber HTTPS_ENABLED in der Schreibform des Speicherwegs (Rohwert, z. B. true).
# Fall 3 setzt IP_HTTPS = IP_HTTP; mit HTTPS_ENABLED=1 lehnt require_separate_lan_ips das ab (Kontrolle Fall 4).
# Fall 5/6: Lesung und Vergleich wie update-ip 9421-9423 (get_env_var + "= 1"), ohne die Fragen von update-ip.
# Aufbau wie E-0082 Probe 3 und E-0094 Probe 1: debian:trixie, --network none,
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
for v in $'HTTPS_ENABLED=true\nIP_HTTPS=' $'HTTPS_ENABLED=yes\nIP_HTTPS=' $'HTTPS_ENABLED=true\nIP_HTTPS=10.0.0.10' $'HTTPS_ENABLED=1\nIP_HTTPS=10.0.0.10'; do
  { base; printf '%s\n' "$v"; } > "$W/deploy/prod/.env"
  printf '\n=== %s\n' "${v//$'\n'/, }"
  run 'migrate_env_for_update deploy/prod 1 2>&1 | grep -E "✗|⚠|✓|▶" | tail -n 4'
  printf -- '--- .env danach: %s\n' "$(grep -E '^(HTTPS_ENABLED|IP_HTTPS)=' "$W/deploy/prod/.env" | tr '\n' ' ')"
done
for v in $'HTTPS_ENABLED=true\nIP_HTTPS=10.0.0.11' $'HTTPS_ENABLED=1\nIP_HTTPS=10.0.0.11'; do
  { base; printf '%s\n' "$v"; } > "$W/deploy/prod/.env"
  printf '\n=== update-ip-Lesung: %s\n' "${v//$'\n'/, }"
  run 'https_on=$(get_env_var HTTPS_ENABLED deploy/prod/.env) || exit $?; if [[ "$https_on" = 1 ]]; then echo "https_on=$https_on -> HTTPS-Frage, IP_HTTPS bleibt"; else echo "https_on=$https_on -> new_ip_https leer, update-ip schreibt IP_HTTPS="; fi'
done
# Nachtrag Advisor-Runde 5: Secondary mit HTTPS; die .env einer Secondary hat kein HTTPS_ENABLED (Vorlage 10204 ff.).
# Lesung und Vergleich wie update-ip 9421-9423; update-ip prüft die Rolle nicht.
printf '%s\n' 'PRIMARY_URL=http://10.0.0.10:8080' 'DNS_SECONDARY_NAME=sec1' 'DNS_REPLICATION_ROLE=@ROLE@' 'IP_HTTP=10.0.0.10' 'LISTEN_IP=10.0.0.20' \
  'IP_HTTPS=10.0.0.11' 'LISTEN_IP_HTTPS=10.0.0.21' 'DNS_HTTPS_HOST_PORT=53' 'PDNS_API_KEY=p' > "$W/deploy/prod/.env"
printf '\n=== update-ip-Lesung: Secondary mit HTTPS, ohne HTTPS_ENABLED, IP_HTTPS=10.0.0.11, LISTEN_IP_HTTPS=10.0.0.21\n'
run 'role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY); sed -i "s/@ROLE@/$role/" deploy/prod/.env; install_dir_is secondary deploy/prod && echo "install_dir_is secondary: ja"; https_on=$(get_env_var HTTPS_ENABLED deploy/prod/.env) || exit $?; if [[ "$https_on" = 1 ]]; then echo "https_on=$https_on -> HTTPS-Frage, IP_HTTPS bleibt"; else echo "https_on=[$https_on] -> new_ip_https leer, update-ip schreibt IP_HTTPS="; fi'
