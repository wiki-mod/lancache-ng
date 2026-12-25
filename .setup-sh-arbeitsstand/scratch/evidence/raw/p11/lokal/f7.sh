# f7.sh: R14 mit echter Änderung: ein .env-Wert, eine Datei im Volume ui-data, eine Zone im DNS
. /root/lib.sh
V=$(docker volume inspect -f '{{.Mountpoint}}' lancache-ng_ui-data); K=CACHE_MEM_MB; echo "vorher: $(grep -c "^$K=" $E) Zeile(n) $K"
echo vor > $V/r14-marke; Z=/opt/lancache-ng/pdns/primary; echo vor > $Z/r14-marke; cp $E /root/env.vor
N=4 f "backup --config" $S backup --config; B=$(ls -t /var/backups/lancache-ng/*config* | head -1); echo "$B"
echo nach > $V/r14-marke; echo nach > $Z/r14-marke; echo "$K=77" >> $E; cmp -s $E /root/env.vor && echo "TESTFEHLER: .env nicht geändert"; grep "^$K=" $E
N=4 f "restore" $S restore "$B"; cmp $E /root/env.vor && echo ".env zurück"; echo "Volume: $(cat $V/r14-marke), DNS-Ordner: $(cat $Z/r14-marke)"; echo "gesund $(g)"; rm -f $V/r14-marke $Z/r14-marke
echo FERTIG
