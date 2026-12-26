#!/bin/bash
# Netz- und Werteproben mit vollständigem Start; A = 5b1a61d3, B = Endstand
T=/opt/lancache_ng/tmp; A=$T/grp; I=6457440c39ff; mkdir -p $A/zwei $A/out2
for P in j15 j16 j21 j36a j36b j36c combo; do for v in A B; do docker run --rm --network none --privileged --memory 900m -v $A/p$v:/p:ro -v $T/q2:/q:ro -e V=neu $I timeout -k 5 280 bash /q/$P.sh 2>&1 | grep -v 'swap limit' > $A/zwei/$P-$v.txt & done; wait; done
docker run --rm --network none --memory 1200m -e LISTE="j17 j18 j47 j23 j43 w37 w37b" -v $A/pA:/r/alt:ro -v $A/pB:/r/neu:ro -v $T/q2:/q:ro -v $A/out2:/out $I bash /q/lauf.sh
echo ENDE
