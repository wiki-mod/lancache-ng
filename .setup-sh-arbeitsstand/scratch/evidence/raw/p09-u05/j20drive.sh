#!/bin/bash
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw/p09-u05 || exit
for v in alt neu; do cp j20probe.sh "j20/$v/"
docker run --rm --network none --tmpfs /w:exec -v "$PWD/j20/$v":/p:ro a062a6c48a07 timeout -k 5 60 bash /p/j20probe.sh /p/orig.sh 2>&1 | head -c 200000 > "j20-fn-$v.txt"
for z in stable bogus; do echo "### install $z"; docker run --rm --network none --cap-add NET_ADMIN -e BEFEHL=install -e ZIEL=$z -v "$PWD/j20/$v":/p:ro a062a6c48a07 timeout -k 5 130 bash /p/run.sh 2>&1 | grep -v '^Script\|^vorher\|^nachher'; done > "j20-run-$v.txt"; done
