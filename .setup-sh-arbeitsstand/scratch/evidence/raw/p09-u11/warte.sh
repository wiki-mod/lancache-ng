#!/bin/bash
# warte.sh DATEI MUSTER SEKUNDEN: wartet, bis MUSTER in DATEI steht
for ((i=0;i<$3;i+=5)); do grep -q "$2" "$1" && exit 0; sleep 5; done; exit 1
