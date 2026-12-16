# C010 Probe 5 (UI_BIND_IP-Kopie): echter "setup.sh compose deploy/prod config" (Baseline 37921576), Port-Bindung des ui-Dienstes.
# A: IP_HTTP nach Änderung über ui/CLI = 10.0.0.20, UI_BIND_IP wie von install (11156) geschrieben = alte IP 10.0.0.10.
# B: dieselbe .env ohne UI_BIND_IP (Compose-Ableitung 461 ${UI_BIND_IP:-${IP_HTTP}}).
# debian:trixie, --network none, Docker-CLI/Compose-Plugin/musl-Lader des Hosts nur lesend, kein Socket. .env der Arbeitskopie wird danach zurückgesetzt.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
E="$W/deploy/prod/.env"; cp -p "$E" "$E.probe5-vorher"
basis() { printf '%s\n' IP_HTTP=10.0.0.20 DHCP_MODE=off LANCACHE_IMAGE_REGISTRY=ghcr.io LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_IMAGE_TAG=v0.0.0 \
  LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0 LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0 LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0 \
  LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0 LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0 SNMP_COMMUNITY=s DDNS_TSIG_KEY=k PDNS_API_KEY=p; }
run() {
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie bash -c "cd /r && $1" 2>&1 | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
}
q='bash setup.sh compose deploy/prod config --format json | sed -n "/\"ui\": {/,/^    }/p" | grep -E "\"host_ip\"|\"published\"" | head -4'
printf '\n=== A: IP_HTTP=10.0.0.20, UI_BIND_IP=10.0.0.10 (Kopie aus der Installation)\n'
{ basis; echo UI_BIND_IP=10.0.0.10; } > "$E"; run "$q"
printf '\n=== B: IP_HTTP=10.0.0.20, kein UI_BIND_IP\n'
basis > "$E"; run "$q"
mv -- "$E.probe5-vorher" "$E"
