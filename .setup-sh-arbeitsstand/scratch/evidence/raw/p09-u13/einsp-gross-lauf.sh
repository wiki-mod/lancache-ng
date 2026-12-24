#!/bin/bash
# $1 = setup.sh, $2 = Ausgabeordner, $3 = MAX, Rest = Fälle
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw; V=$2/v; M=$3; mkdir -p "$V" || exit; O=$2
sed 's|^LANCACHE_REPO_URL="https://github.com/wiki-mod/lancache-ng"$|LANCACHE_REPO_URL="${PROBE_REPO_URL:-https://github.com/wiki-mod/lancache-ng}"|' "$1" > "$V/setup.sh"; chmod 755 "$V/setup.sh"; shift 3
for f in "$@"; do docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R":/p:ro -v "$V":/v:ro -v "$R/p09-u13/stand/.github/yaml/build-manifest.yml":/p/p09-u05/j31/bm.yml:ro -v "$R/p09-u13/stand/deploy/prod/docker-compose.yml":/p/p09-u05/j31/prod-compose.yml:ro -e ZIEL="${ZIEL:-}" -e V=neu -e A=/v/setup.sh -e B=/v/setup.sh 6457440c39ff timeout -k 5 "${FRIST:-7000}" bash /p/p09-u13/einsp-gross.sh "$f" "$M" > "$O/$f.txt" 2>&1; done
