#!/bin/bash
# U-11- und U-12-Proben mit Nachbau, der docker inspect beantwortet: $1 = Ordner mit setup.sh, $2 = Ausgabeordner
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw; V=$1; O=$2; mkdir -p "$O" || exit; IMG=6457440c39ff
grep -q PROBE-ONLY "$V/setup.sh" || exit 9
u() { local a=$1 z=$2 p=$3; docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R/$p/h":/p:ro -v "$V":/p/neu:ro -v "$R/p10-d/docker-shim":/p/shim/docker:ro -v "$R/p09-u13/stand":/p/src:ro -v "$R/$4":/probe.sh:ro -v "$R/$p/fx.sh":/fx.sh:ro "$IMG" timeout -k 5 "$z" bash /probe.sh "${@:5}" > "$O/$a.txt" 2>&1; echo "$(date +%T) $a rc=$?"; }
u u11-j40 900 p09-u11 p09-u11/j40.sh neu; u u11-oft 900 p09-u11 p09-merge/oft.sh; u u11-kreuz 900 p09-u11 p09-u11/kreuz.sh
for t in 1 2 3; do u "u12-$t" 600 p09-u12 p09-u12/u12.sh neu "$t"; done; echo FERTIG
