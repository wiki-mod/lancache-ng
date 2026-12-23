#!/bin/bash
# Alle Proben am zusammengefuehrten Stand; $1 = Fassung von setup.sh, $2 = Ausgabeordner. Zwei Straenge gleichzeitig.
cd /opt/lancache_ng/scratch/setup.sh/evidence/raw || exit; R=$PWD M=$PWD/p09-merge O=$PWD/p09-merge/$2; mkdir -p "$O"; exec 8>"$M/.lauf"; flock 8
sed 's|^LANCACHE_REPO_URL="https://github.com/wiki-mod/lancache-ng"$|LANCACHE_REPO_URL="${PROBE_REPO_URL:-https://github.com/wiki-mod/lancache-ng}"  # PROBE-ONLY|' "$1" > $M/neu/setup.sh; chmod 755 $M/neu/setup.sh; sha256sum "$1" | cut -c1-16 > "$O/fassung.txt"
r() { local a=$1 z=$2; shift 2; docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R":/p:ro -v "$M/neu":/v:ro -e V=neu -e NUR= -e A=/p/p09-merge/neu/setup.sh -e B=/p/p09-merge/neu/setup.sh a062a6c48a07 timeout -k 5 $z "$@" > "$O/$a.txt" 2>&1; echo "$(date +%T) $a rc=$?"; }
u() { local a=$1 z=$2 p=$3; shift 3; docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$R/$p/h":/p:ro -v "$M/neu":/p/neu:ro -v "$R/$1":/probe.sh:ro -v "$R/$p/fx.sh":/fx.sh:ro a062a6c48a07 timeout -k 5 $z bash /probe.sh "${@:2}" 2>&1 | grep -v 'level=warning\|WARNING: Your' > "$O/$a.txt"; echo "$(date +%T) $a rc=${PIPESTATUS[0]}"; }
( r u07-signal 900 bash /p/p09-u07/probe.sh; r u07-sperre 1100 bash /p/p09-u07/probe2.sh; r u07-install 600 bash /p/p09-u07/probe3.sh ) &
( r u06 1100 bash /p/p09-u06/probe.sh ) &
( u u11-j25 200 p09-u11 p09-u11/j25.sh; u u11-j26 200 p09-u11 p09-u11/j26.sh; u u11-j38 200 p09-u11 p09-u11/j38.sh; u u11-j40 900 p09-u11 p09-u11/j40.sh neu; u u11-oft 900 p09-u11 p09-merge/oft.sh; u u11-kreuz 900 p09-u11 p09-u11/kreuz.sh; for t in 1 2 3; do u u12-$t 600 p09-u12 p09-u12/u12.sh neu $t; done ) &
wait; echo FERTIG
