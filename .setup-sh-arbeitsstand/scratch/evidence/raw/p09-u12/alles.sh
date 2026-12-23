#!/bin/bash
# u12-Teile 1-3, alt und neu; NEU = zu pruefende Fassung
cd "$(dirname "$0")" || exit
for t in 1 2 3; do for f in alt neu; do echo "######## $f"; ZEIT=400 bash lauf.sh u12.sh $f $t 2>&1 | grep --line-buffered -v level=warning; done > u12-$t.txt; done; echo fertig
