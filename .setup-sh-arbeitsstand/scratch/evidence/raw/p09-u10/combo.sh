# alle Einzelproben nacheinander, je Lauf leeres /w und frisches /tmp
mkdir -p /out
for x in ${LISTE:-j17:neu lp:alt lp:neu j18:alt j18:neu j47:alt j47:neu j21:alt j21:neu j23:alt j23:neu j43:alt j43:neu}; do
 p=${x%:*} V=${x#*:}; export V; rm -rf /w /p; [[ $V = alt ]] && ln -s /q/alt /p || ln -s /q/st/$p /p
 timeout -k 5 120 bash /q/$p.sh > /q/out/$p-$V.txt 2>&1; echo "$p $V exit $?"
 ip link del dummy0 2>/dev/null; done; echo FERTIG
