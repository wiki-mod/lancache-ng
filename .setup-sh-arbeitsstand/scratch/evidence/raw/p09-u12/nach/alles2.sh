#!/bin/bash
cd "$(dirname "$0")" || exit
while pgrep -f p09-u12/nach/alles.sh >/dev/null; do sleep 5; done
export NEU=/opt/lancache_ng/tmp/final4.sh ZEIT=1500
for p in j25 a2; do bash lauf.sh $p.sh 2>&1 | grep --line-buffered -v 'level=warning\|WARNING: Your kernel' > $p.txt; done
