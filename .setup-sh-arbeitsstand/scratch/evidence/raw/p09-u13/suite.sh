#!/bin/bash
# Gesamtsuite für eine Fassung: $1 = setup.sh, $2 = Ausgabeordner (absolut). Drei Stränge gleichzeitig.
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw; O=$2; V=$O/v; mkdir -p "$V" || exit; IMG=6457440c39ff
sed 's|^LANCACHE_REPO_URL="https://github.com/wiki-mod/lancache-ng"$|LANCACHE_REPO_URL="${PROBE_REPO_URL:-https://github.com/wiki-mod/lancache-ng}"  # PROBE-ONLY|' "$1" > "$V/setup.sh"; chmod 755 "$V/setup.sh"
grep -q PROBE-ONLY "$V/setup.sh" || exit 9
r() { local a=$1 z=$2; shift 2; docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R":/p:ro -v "$V":/v:ro -v "$R/p09-u13/stand/.github/yaml/build-manifest.yml":/p/p09-u05/j31/bm.yml:ro -v "$R/p09-u13/stand/deploy/prod/docker-compose.yml":/p/p09-u05/j31/prod-compose.yml:ro -e V=neu -e NUR= -e A=/v/setup.sh -e B=/v/setup.sh "$IMG" timeout -k 5 "$z" "$@" > "$O/$a.txt" 2>&1; echo "$(date +%T) $a rc=$?"; }
u() { local a=$1 z=$2 p=$3; docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R/$p/h":/p:ro -v "$V":/p/neu:ro -v "$R/p09-u13/stand":/p/src:ro -v "$R/$4":/probe.sh:ro -v "$R/$p/fx.sh":/fx.sh:ro "$IMG" timeout -k 5 "$z" bash /probe.sh "${@:5}" > "$O/$a.txt" 2>&1; echo "$(date +%T) $a rc=$?"; }
( r u07-signal 900 bash /p/p09-u07/probe.sh; r u07-sperre 1100 bash /p/p09-u07/probe2.sh; r u07-install 600 bash /p/p09-u07/probe3.sh ) &
( r u06 1100 bash /p/p09-u06/probe.sh; r c2 580 bash /p/p09-c3/c2.sh; r j33 580 bash /p/p09-u08b/j33.sh ) &  # a8, a9: sek.sh
( u u11-j25 200 p09-u11 p09-merge/j25.sh; u u11-j26 200 p09-u11 p09-u11/j26.sh; u u11-j38 200 p09-u11 p09-u11/j38.sh; u u11-j40 900 p09-u11 p09-u11/j40.sh neu; u u11-oft 900 p09-u11 p09-merge/oft.sh; u u11-kreuz 900 p09-u11 p09-u11/kreuz.sh; for t in 1 2 3; do u "u12-$t" 600 p09-u12 p09-u12/u12.sh neu "$t"; done ) &
wait; echo FERTIG
