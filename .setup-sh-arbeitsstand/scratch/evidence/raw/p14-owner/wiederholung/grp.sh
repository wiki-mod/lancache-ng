#!/bin/bash
# Proben der Gruppen 1 bis 3: A = 5b1a61d3, B = Endstand
T=/opt/lancache_ng/tmp; O=/opt/lancache_ng/scratch/setup.sh/evidence/raw/p14-owner; A=$T/grp; I=6457440c39ff; mkdir -p $A/ausA $A/ausB
f() { docker run --rm --network none --memory 700m -v $T/snap$2:/w:ro -v $A/aus$2:/aus -v $O/funktionen.sh:/funktionen.sh:ro -v $O/$1-probe${4:-}.sh:/p.sh:ro $I timeout -k 5 280 bash /p.sh neu $3 2>&1 | grep -v 'swap limit' > $A/$1${4:-}${3:+-$3}-$2.txt; }
g() { docker run --rm --network none --cap-add NET_ADMIN --memory 900m -e V=neu -v $T/snap$2:/b:ro -v $T/snap$2:/w:ro -v $O/$3:/shim:ro -v $O/$1-probe.sh:/p.sh:ro $I timeout -k 5 560 bash /p.sh 2>&1 | grep -v 'swap limit' > $A/$1-$2.txt; }
for v in A B; do
 mkdir -p $A/p$v/repo; cp -r $T/snap$v/. $A/p$v/repo/
 ( for p in J-01 J-07 J-10 J-16 J-20 J-25 J-27 J-38 J-42 J-42-osrelease J-45 J-48 J-49 J-50 J-50-rueckweg A-2 A-3 A-8 A-9; do f $p $v; done; f J-25 $v "" 2; f J-05 $v standard; f J-05 $v anders ) &
 ( g J-35 $v shim; g J-54 $v shim; g A-1 $v shim6 ) &
done; wait
for P in j36a j36b j36c c7p j15 j16 j21 combo; do for v in A B; do docker run --rm --network none --privileged --memory 900m -v $A/p$v:/p:ro -v $T/q:/q:ro -e V=neu $I timeout -k 5 280 bash /q/$P.sh 2>&1 | grep -v 'swap limit' > $A/$P-$v.txt & done; wait; done
mkdir -p $A/out; docker run --rm --network none --memory 1200m -e LISTE="j17 j18 j47 j23 j43 w37 w37b bf17" -v $A/pA:/r/alt:ro -v $A/pB:/r/neu:ro -v $T/q:/q:ro -v $A/out:/out $I bash /q/lauf.sh
echo ENDE
