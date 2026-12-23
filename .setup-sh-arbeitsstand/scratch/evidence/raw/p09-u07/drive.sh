#!/bin/bash
# $1 Skript, $2 Ausgabe-Praefix
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw || exit
for v in ${V:-neu alt}; do
  flock /opt/lancache_ng/tmp/docker-klein.lock docker run --memory 600m --memory-swap 600m --rm --init --network none --cap-add NET_ADMIN -e V=$v -v "$PWD":/p:ro -v "$PWD/p09-u07/$v":/v:ro a062a6c48a07 timeout -k 5 900 bash "/p/p09-u07/$1" > "p09-u07/$2-$v.txt" 2>&1
  echo "$v rc=$?"
done
