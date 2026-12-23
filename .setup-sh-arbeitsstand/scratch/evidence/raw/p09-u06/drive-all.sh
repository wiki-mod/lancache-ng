#!/bin/bash
# Reihenfolge: neu, Zielkanal mit altem Code, alt
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw || exit
lauf() { # Fassung Skript Ausgabe
  flock /opt/lancache_ng/tmp/docker-klein.lock docker run --memory 600m --memory-swap 600m --rm --network none --cap-add NET_ADMIN -e V="$1" -v "$PWD":/p:ro -v "$PWD/p09-u06/$1":/v:ro a062a6c48a07 timeout -k 5 1100 bash "/p/p09-u06/$2" > "p09-u06/$3" 2>&1
  echo "$3 rc=$?"
}
lauf alt probe.sh alt.txt
