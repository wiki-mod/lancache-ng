#!/bin/bash
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw/p09-u05 || exit
for v in ${1:-alt neu}; do
  flock /opt/lancache_ng/tmp/docker.lock docker run --rm --network none --cap-add NET_ADMIN -v "$PWD":/p:ro -v "$PWD/a4/$v":/v:ro a062a6c48a07 timeout -k 5 560 bash /p/a4/probe.sh > "a4-$v.txt" 2>&1
done
