# f6.sh (Alpine): R17 debug, R14 backup/restore, R7b Rückweg auf gesunden Stand
. /root/lib.sh
bash /root/stand.sh > /root/a1; N=3 f "debug" $S debug; bash /root/stand.sh > /root/a2; diff /root/a1 /root/a2 && echo "Stand unverändert"
N=3 f "backup --config" $S backup --config; B=$(ls -t /var/backups/lancache-ng/*config*.zst | head -1); cp $E /root/env.vor; sed -i 's/^CACHE_MAX_GB=.*/CACHE_MAX_GB=77/' $E
N=3 f "restore" $S restore "$B"; cmp $E /root/env.vor && echo ".env wieder wie gesichert"; echo "gesund $(g)"
R=ghcr.io/wiki-mod/lancache-ng; k=LANCACHE_IMAGE_REF_DHCP
ALT=$(docker buildx imagetools inspect $R/dhcp:latest | awk '/^Digest:/{print $2;exit}'); sed -i "s|^$k=.*|$k=$R/dhcp@$ALT|" $E; cp $E /root/env.r7; rm -f /root/pause; : > /root/o
( until grep -aq 'Verifying the whole stack' /root/o; do sleep 0.2; done; docker pause LanCache-NG-services > /dev/null; date '+angehalten %T' >> /root/pause ) & W=$!
N=25 f "R7b update, services angehalten" $S update; kill $W 2>/dev/null; cat /root/pause; cmp $E /root/env.r7 && echo ".env wie vor dem Update"; echo "gesund $(g)"; dig +short @192.0.2.20 lancache.steamcontent.com; rc-status -a | grep -i lancache
echo FERTIG
