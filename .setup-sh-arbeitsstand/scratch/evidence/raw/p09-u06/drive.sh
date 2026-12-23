#!/bin/bash
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw || exit
for v in ${1:-alt neu}; do
  flock /opt/lancache_ng/tmp/docker.lock docker run --rm --network none --cap-add NET_ADMIN -e V=$v -v "$PWD":/p:ro -v "$PWD/p09-u06/$v":/v:ro a062a6c48a07 timeout -k 5 700 bash /p/p09-u06/probe.sh > "p09-u06/$v.txt" 2>&1
done
