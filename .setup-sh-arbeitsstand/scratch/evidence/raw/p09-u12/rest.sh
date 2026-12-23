#!/bin/bash
# Chargen-Gegenproben und Endstand; NEU = zu pruefende Fassung
export NEU=/opt/lancache_ng/tmp/final.sh; R=/opt/lancache_ng/scratch/setup.sh/evidence/raw
lauf() { local dir=$1 out=$2 p=$3; shift 3; cd "$R/$dir" || exit; ZEIT=560 bash lauf.sh "$p" "$@" 2>&1 | grep --line-buffered -v level=warning >> "$out.txt"; }
rm -f $R/p09-u12/{render,ip}.txt $R/p09-u11/{kreuz,qs}.txt
lauf p09-u12 render render.sh
for f in alt neu; do echo "######## $f" >> $R/p09-u12/ip.txt; lauf p09-u12 ip ip.sh $f; done
for f in alt neu; do echo "######## $f" >> $R/p09-u11/qs.txt; lauf p09-u11 qs qs.sh $f; done
lauf p09-u11 kreuz kreuz.sh
echo fertig
