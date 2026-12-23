#!/bin/bash
# $1 Skript, $2 Fassung in nightly, $3 Fassung in latest, $4 Ausgabe
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw || exit
flock /opt/lancache_ng/tmp/docker-klein.lock docker run --memory 600m --memory-swap 600m --rm --init --network none --cap-add NET_ADMIN -e NUR="${NUR:-}" -e V=neu -e A="/p/p09-u07/$2/setup.sh" -e B="/p/p09-u07/$3/setup.sh" -v "$PWD":/p:ro -v "$PWD/p09-u07/$3":/v:ro a062a6c48a07 timeout -k 5 1100 bash "/p/p09-u07/$1" > "p09-u07/$4" 2>&1
echo "$4 rc=$?"
