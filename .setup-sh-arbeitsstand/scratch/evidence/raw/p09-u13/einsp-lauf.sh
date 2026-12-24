#!/bin/bash
# $1 = Ausgabeordner, Rest = Fälle; Ordner va/vn daneben tragen setup.sh
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw/p09-u11; O=$1; shift
for f in "$@"; do docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R/h":/p:ro -v "$R/../p09-u13/stand":/p/src:ro -v "$O/va":/p/alt:ro -v "$O/vn":/p/neu:ro -v "$R/../p09-u13/einspeisung.sh":/e.sh:ro -e MAX="${MAX:-25}" 6457440c39ff timeout -k 5 "${FRIST:-3000}" bash /e.sh "$f" > "$O/einsp-$f.txt" 2>&1; done
