set -uo pipefail
D=/opt/lancache_ng/tmp/pw33
G=(git -c user.name=p -c user.email=p@p -C "$D/repo")
rm -rf -- "${D:?}/repo"; mkdir -p "$D/repo/services/ui/src/templates"
"${G[@]}" init -q -b current_dev
echo 'alt {{ v1 }}' > "$D/repo/services/ui/src/templates/index.html"
"${G[@]}" add -A; "${G[@]}" commit -q -m v1; old=$("${G[@]}" rev-parse HEAD)
echo 'neu {{ v2_nur_neue_ui }}' > "$D/repo/services/ui/src/templates/index.html"
"${G[@]}" commit -qam v2; new=$("${G[@]}" rev-parse HEAD)
"${G[@]}" checkout -q "$old"
cid=$(docker run -d --rm --network none -v "$D/repo/services/ui/src/templates:/tpl:ro" a062a6c48a07 sleep 60)
echo "Container vor Checkout: $(docker exec "$cid" cat /tpl/index.html)"
"${G[@]}" checkout -q "$new"
echo "Container nach Checkout (Container läuft weiter, kein Neustart): $(docker exec "$cid" cat /tpl/index.html)"
docker rm -f "$cid" >/dev/null
