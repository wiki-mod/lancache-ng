# Probe C027 (E-0101 s3d): I-0141 env_key_fill mit .env.local, unverändert aus kopf.sh (= head -n 10358 baseline).
# debian:trixie, --network none. Aufrufform wie I-0291@5495 (AUTO_UPDATE_ENABLED empty 0) und @5451 (LANCACHE_IMAGE_REGISTRY empty).
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
f=/opt/t/deploy/prod/.env
mk() { rm -rf /opt/t; mkdir -p /opt/t/deploy/prod; printf "%s\n" $1 > "$f"; [ -z "$2" ] || printf "%s\n" $2 > "$f.local"; }
zeige() { echo "  .env:"; sed "s/^/    /" "$f"; if [ -e "$f.local" ]; then echo "  .env.local:"; sed "s/^/    /" "$f.local"; fi; }
lauf() { zeige; ( env_key_fill "$@" ) 2>&1 | sed "s/^/  out: /"; echo "  [rc=${PIPESTATUS[0]}] nachher:"; zeige; }
echo "=== Q1 .env ohne Schlüssel, .env.local AUTO_UPDATE_ENABLED=1"; mk "IP_HTTP=192.0.2.10" "AUTO_UPDATE_ENABLED=1"; lauf AUTO_UPDATE_ENABLED "$f" empty 0
echo; echo "=== Q2 .env AUTO_UPDATE_ENABLED=0, .env.local AUTO_UPDATE_ENABLED=1"; mk "AUTO_UPDATE_ENABLED=0" "AUTO_UPDATE_ENABLED=1"; lauf AUTO_UPDATE_ENABLED "$f" empty 0
echo; echo "=== Q3 Gegenprobe ohne .env.local"; mk "AUTO_UPDATE_ENABLED=0" ""; lauf AUTO_UPDATE_ENABLED "$f" empty 1
echo; echo "=== Q4 absent: .env ohne Schlüssel, .env.local UI_AUTH_USER=test"; mk "IP_HTTP=192.0.2.10" "UI_AUTH_USER=test"; lauf UI_AUTH_USER "$f" absent ""
' 2>&1
