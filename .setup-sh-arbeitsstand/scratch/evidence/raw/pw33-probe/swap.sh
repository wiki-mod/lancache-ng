set -uo pipefail
D=/opt/lancache_ng/tmp/pw33/sw
rm -rf -- "${D:?}"; mkdir -p "$D/kanal/tpl" "$D/kanal.neu/tpl"
echo alt > "$D/kanal/tpl/index.html"; echo neu > "$D/kanal.neu/tpl/index.html"
cid=$(docker run -d --rm --network none -v "$D/kanal/tpl:/tpl:ro" a062a6c48a07 sleep 60)
echo "vor Tausch: $(docker exec "$cid" cat /tpl/index.html)"
mv -T "$D/kanal" "$D/kanal.alt" && mv -T "$D/kanal.neu" "$D/kanal"
echo "nach Tausch, Container läuft weiter: $(docker exec "$cid" cat /tpl/index.html)"
docker rm -f "$cid" >/dev/null
cid=$(docker run -d --rm --network none -v "$D/kanal/tpl:/tpl:ro" a062a6c48a07 sleep 60)
echo "nach Neustart (neuer Container, gleicher Pfad): $(docker exec "$cid" cat /tpl/index.html)"
docker rm -f "$cid" >/dev/null
