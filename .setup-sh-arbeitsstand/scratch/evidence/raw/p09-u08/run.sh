#!/bin/bash
# run.sh <probe> <ausgabeordner> [docker-optionen]: dieselbe Probe gegen alt und neu
cd /opt/lancache_ng/tmp/u0810 || exit 1
P=$1 O=$2; shift 2; bash prep.sh
for v in alt neu; do
 flock /opt/lancache_ng/tmp/docker.lock docker run --rm --network none "$@" -v $PWD/$v:/p:ro -v $PWD:/q:ro -e V=$v a062a6c48a07 timeout -k 5 ${T:-100} bash /q/$P.sh > "$O/$P-$v.txt" 2>&1; echo "$v exit $?"
done
cp $P.sh lib.sh run.sh prep.sh "$O/"
