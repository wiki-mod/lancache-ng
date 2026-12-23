#!/bin/bash
# Endstand: u12-Teile und Vorlage noch einmal
export NEU=/opt/lancache_ng/tmp/final.sh; cd /opt/lancache_ng/scratch/setup.sh/evidence/raw/p09-u12 || exit
ZEIT=560 bash lauf.sh render.sh 2>&1 | grep --line-buffered -v level=warning > render.txt
for t in 3 2 1; do for f in alt neu; do echo "######## $f"; ZEIT=560 bash lauf.sh u12.sh $f $t 2>&1 | grep --line-buffered -v level=warning; done > u12-$t.txt; done
echo fertig
