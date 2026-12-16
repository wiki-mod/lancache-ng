# C024 Probe 4: der C024-Teil der Kette von V-25 (b)/V-64 im fortgesetzten Update-Lauf, mit V-70 zusammen.
# Nachgestellt werden die Zeilen 7898-7905 eines fortgesetzten Laufs (LANCACHE_UPDATE_RESUMED=1, LANCACHE_UPDATE_OLD_SHA gesetzt):
#   _UPDATE_ROLLBACK_DIR=...; trap rollback_update_after_env_failure EXIT; migrate_env_for_update "$install_dir"
# mit dem V-64-Wert (HTTPS_ENABLED=1, IP_HTTPS leer) in der .env, also der echten Migration der Baseline (kopf.sh).
# rollback_stack_update ist ein Stub: Fall ok (Rückbau gelingt) und Fall fehl (Rückbau scheitert, wie V-63 es erwarten lässt).
# Der echte Rückbau über den alten Code (7287) und dessen Restore sind C026 (V-63) und hier nicht ausgeführt.
# Eigene Wegwerfkopie .arbeit/e0098-probe4 (Kopie von e0082-probe), debian:trixie, --network none; die .env der Kopie wird
# vor jedem Fall neu geschrieben, e0082-probe bleibt unberührt.
B=/opt/lancache_ng/scratch/setup.sh/.arbeit
W=$B/e0098-probe4
[[ ! -e "$W" ]] || { echo "$W existiert schon; abgebrochen"; exit 1; }
cp -a -- "$B/e0082-probe" "$W"
T=$(mktemp -d "${TMPDIR:?}/e0098-probe4.XXXXXX")
cat > "$T/fall.sh" <<'E'
fall="${1:-}"
export LANCACHE_UPDATE_RESUMED=1 LANCACHE_UPDATE_REPO=/r LANCACHE_UPDATE_OLD_SHA=0000000 LANCACHE_UPDATE_BRANCH=main \
  CONVERGENCE_TIMER_WAS_ACTIVE=1 CONVERGENCE_TIMER_WAS_ENABLED=1 CONVERGENCE_SERVICE_WAS_ACTIVE=0
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
host_unit_exists() { return 0; }
host_unit_action() { echo "   ACTION $2 $1"; }
host_unit_command() { printf 'systemctl %s %s\n' "$2" "$1"; }
LANCACHE_REPO_URL=https://example.invalid/repo
if [[ "$fall" = ok ]]; then
  rollback_stack_update() { echo "   [Stub] rollback_stack_update $1 -> 0"; return 0; }
else
  rollback_stack_update() { echo "   [Stub] rollback_stack_update $1 -> 1"; return 1; }
fi
echo "nach dem Laden: TIMER_WAS_ACTIVE=$CONVERGENCE_TIMER_WAS_ACTIVE TIMER_WAS_ENABLED=$CONVERGENCE_TIMER_WAS_ENABLED"
install_dir=deploy/prod
# wie 7898-7905
if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
  _UPDATE_ROLLBACK_DIR="$install_dir"
  trap rollback_update_after_env_failure EXIT
fi
migrate_env_for_update "$install_dir"
echo "nicht erreicht: Migration bestanden"
E
for fall in ok fehl; do
  {
    cat <<'E'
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
HTTPS_ENABLED=1
IP_HTTPS=
E
  } > "$W/deploy/prod/.env"
  sha_vor=$(sha256sum < "$W/deploy/prod/.env")
  printf '\n=== Fall %s, debian:trixie --network none\n' "$fall"
  docker run --rm --network none -v "$W:/r" -v "$T:/t:ro" \
    -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
    debian:trixie timeout 120 bash -c "dpkg -i /r/debs/*.deb >/dev/null 2>&1; export PATH=/r/stub:\$PATH; bash /t/fall.sh $fall" 2>&1 \
    | grep -E '✗|⚠|✓|▶|Stub|ACTION|nach dem Laden|nicht erreicht' | sed 's/[[:space:]]*$//'
  printf '[rc=%s]\n' "${PIPESTATUS[0]}"
  [[ "$(sha256sum < "$W/deploy/prod/.env")" = "$sha_vor" ]] && echo "--- .env der Kopie danach unverändert" || echo "--- .env der Kopie danach VERÄNDERT"
done
cd "${T%/*}" && rm -r -- "${T##*/}"
