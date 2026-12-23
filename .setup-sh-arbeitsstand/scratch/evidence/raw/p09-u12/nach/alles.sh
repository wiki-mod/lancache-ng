#!/bin/bash
cd "$(dirname "$0")" || exit; export NEU=/opt/lancache_ng/tmp/final3.sh ZEIT=1500
for p in j25 j26 j38 a b; do bash lauf.sh $p.sh 2>&1 | grep --line-buffered -v 'level=warning\|WARNING: Your kernel' > $p.txt; done
