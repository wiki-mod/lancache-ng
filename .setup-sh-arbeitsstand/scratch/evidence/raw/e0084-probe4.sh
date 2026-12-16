# C010 Probe 4 (H4): Rendern der Secondary-.env (cmd_secondary, Baseline 37921576 Zeilen 10161-10223) auf eine bestehende Secondary-.env
# mit einem von Hand ergänzten Schlüssel (HAND_KEY) und einem zusätzlich von update-ip geschriebenen UI_BIND_IP. Vergleich der Schlüsselmengen.
# debian:trixie, --network none; kopf.sh = head -n 10358 setup.sh mit set -euo pipefail; Snippet unverändert per sed als Funktionskörper.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
docker run --rm --network none -v "$W:/r:ro" debian:trixie timeout 60 bash -c '
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
d=$(mktemp -d); f="$d/.env"
printf "%s\n" PRIMARY_URL=https://10.0.0.10 DNS_SECONDARY_NAME=dns2 DNS_REPLICATION_ROLE=secondary IP_HTTP=10.0.0.10 LISTEN_IP=10.0.0.20 \
  SNMP_COMMUNITY=alt-snmp DNS_UPSTREAM_SERVERS=9.9.9.9 DNS_UPSTREAM_ZONES= DNS_UPSTREAM_UNSIGNED_ZONES= COMPOSE_PROFILES=secondary \
  HAND_KEY=von-hand UI_BIND_IP=10.0.0.20 > "$f"
echo "== vorher (Schlüssel)"; cut -d= -f1 "$f" | sort | tr "\n" " "; echo
eval "probe_render() { $(sed -n "10161,10223p" setup.sh); }"
existing_env_file="$f" secondary_env_file="$f" primary=https://10.0.0.10 name=dns2 ip_http=10.0.0.10 listen_ip=10.0.0.20 ip_https= listen_ip_https=
pdns_api_key=pk ddns_tsig_key=tk tsig_name=tn secondary_zones=lan local_reverse=1
lancache_image_registry=ghcr.io lancache_image_prefix=wiki-mod/lancache-ng lancache_image_channel=stable lancache_image_tag=v1.0.0
probe_render; echo "[rc=$?]"
echo "== nachher (Schlüssel)"; cut -d= -f1 "$f" | sort | tr "\n" " "; echo
echo "== erhalten: SNMP_COMMUNITY=$(grep ^SNMP_COMMUNITY= "$f" | cut -d= -f2) DNS_UPSTREAM_SERVERS=$(grep ^DNS_UPSTREAM_SERVERS= "$f" | cut -d= -f2)"
echo "== HAND_KEY: $(grep -c ^HAND_KEY= "$f"), UI_BIND_IP: $(grep -c ^UI_BIND_IP= "$f"), COMPOSE_PROFILES: $(grep -c ^COMPOSE_PROFILES= "$f")"
' 2>&1 | sed 's/[[:space:]]*$//'
printf '[rc=%s]\n' "${PIPESTATUS[0]}"
