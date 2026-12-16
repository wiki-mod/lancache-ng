# C013 Probe 1 (reset-sign-in, setup.sh 9361-9369): aendert ALLOW_INSECURE_UI=true in .env den Compose-Hash des ui-Dienstes?
# Gleiche Umgebung wie E-0085 Probe 3 (Baseline 37921576, ohne Netz, ohne Engine-Socket). A ohne Schluessel, B mit ALLOW_INSECURE_UI=true.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
O=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0087-probe1
mkdir -p -- "$O"
E="$W/deploy/prod/.env"; cp -p "$E" "$E.probe-e0087a-vorher"
for v in A B; do
  printf '%s\n' IP_HTTP=10.0.0.20 DHCP_MODE=off LANCACHE_IMAGE_REGISTRY=ghcr.io LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_IMAGE_TAG=v0.0.0 \
    LANCACHE_IMAGE_REF_SERVICES=ghcr.io/x/services:v0.0.0 LANCACHE_IMAGE_REF_PROXY=ghcr.io/x/proxy:v0.0.0 LANCACHE_IMAGE_REF_DNS=ghcr.io/x/dns:v0.0.0 \
    LANCACHE_IMAGE_REF_DHCP=ghcr.io/x/dhcp:v0.0.0 LANCACHE_IMAGE_REF_UI=ghcr.io/x/ui:v0.0.0 SNMP_COMMUNITY=s DDNS_TSIG_KEY=k PDNS_API_KEY=p > "$E"
  [ "$v" = B ] && printf '%s\n' ALLOW_INSECURE_UI=true UI_AUTH_PASSWORD_HASH= >> "$E"
  docker run --rm --network none -v "$W:/r" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie bash -c "cd /r && bash setup.sh compose deploy/prod config --hash='*' && bash setup.sh compose deploy/prod config --format json" > "$O/$v.out" 2> "$O/$v.err"
  printf '\n=== %s: rc=%s\n' "$v" "$?"
  grep -vE '^[{ ]' "$O/$v.out" | grep -E '^[a-z]+ [0-9a-f]{20,}'
  sed -n '/^{/,$p' "$O/$v.out" | jq -c '{ui_env_allow_insecure: .services.ui.environment.ALLOW_INSECURE_UI}'
done
mv -- "$E.probe-e0087a-vorher" "$E"
