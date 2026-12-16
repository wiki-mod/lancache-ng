# Probe C027 (E-0101 s3e): I-0291 5600-5613 (Lesen) und 5677-5690 (Rückschreiben) unverändert per sed aus der Baseline, mit eval.
# debian:trixie, --network none, Funktionen aus kopf.sh (= head -n 10358 baseline). Kein ganzer update-Lauf.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
lesen=$(sed -n 5600,5613p /r/setup.sh); schreiben=$(sed -n 5677,5690p /r/setup.sh)
f=/opt/t/deploy/prod/.env; rm -rf /opt/t; mkdir -p /opt/t/deploy/prod
printf "%s\n" DHCP_NTP_SERVERS=192.0.2.1 DHCP_PROXY_DOMAIN=lan > "$f"
printf "%s\n" DHCP_NTP_SERVERS=198.51.100.7 > "$f.local"
echo "vorher .env:"; sed "s/^/  /" "$f"; echo "vorher .env.local:"; sed "s/^/  /" "$f.local"
( env_file=$f; eval "$lesen"; eval "$schreiben" ) 2>&1 | sed "s/^/  out: /"; echo "[rc=${PIPESTATUS[0]}]"
echo "nachher .env:"; sed "s/^/  /" "$f"
echo "nach Löschen von .env.local liest get_env_var DHCP_NTP_SERVERS: [$(mv "$f.local" /opt/t/weg; get_env_var DHCP_NTP_SERVERS "$f")]"
' 2>&1
