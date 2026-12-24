#!/bin/bash
# Secondary- und Bindungsproben (U-08, A-8, A-9): $1 = Ordner mit alt/repo, neu/repo; Ausgabe dorthin
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw; cd "$1" || exit
for P in p09-u08b/a8 p09-u08b/a9 p09-u08/j36a p09-u08/j36b p09-u08/j36c p09-u08/j15 p09-u08/j16; do for v in alt neu; do
  docker run --memory 700m --rm --init --network none --cap-add NET_ADMIN -v "$PWD/$v":/p:ro -v "$R/p09-u13/q":/q:ro -v "$R/$P.sh":/probe.sh:ro -e V=$v 6457440c39ff timeout -k 5 200 bash /probe.sh > "${P##*/}-$v.txt" 2>&1; echo "${P##*/} $v rc=$?"
done; done
