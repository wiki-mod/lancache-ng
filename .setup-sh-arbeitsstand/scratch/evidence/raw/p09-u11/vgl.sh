#!/bin/bash
# vgl.sh PROBE : alt und neu nacheinander (je ein Container), Ausgabe nach PROBE.txt
cd "$(dirname "$0")" || exit
for f in alt neu; do echo "######## $f"; ZEIT=${ZEIT:-500} bash lauf.sh "$1.sh" "$f" 2>&1 | grep --line-buffered -v level=warning; done > "$1.txt"; echo fertig
