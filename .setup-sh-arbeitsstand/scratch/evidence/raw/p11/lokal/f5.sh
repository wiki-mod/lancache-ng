# f5.sh: R7b Rückweg auf gesunden Stand, R8 TERM während des Updates; Auslöser: alter Pin des nicht laufenden dhcp
. /root/lib.sh
R=ghcr.io/wiki-mod/lancache-ng; k=LANCACHE_IMAGE_REF_DHCP; D=/opt/lancache-ng/current/deploy/prod
ALTS=$(sed -n 's/^LANCACHE_IMAGE_REF_SERVICES=//p' $E); NEUS=$R/services@sha256:7046236e60fa595368037ed0b3691b4216512e5a124c1a686fb8b7f5a1d4cf0d
sed -i "s|^LANCACHE_IMAGE_REF_SERVICES=.*|LANCACHE_IMAGE_REF_SERVICES=$NEUS|" $E
N=4 f "Ausgangsstand herstellen (update)" $S update; until [ "$(g)" = 4 ]; do sleep 3; done; echo "gesund 4"; systemctl is-active lancache-converge.timer
NEU=$(sed -n "s/^$k=//p" $E); ALT=$(docker buildx imagetools inspect $R/dhcp:latest | awk '/^Digest:/{print $2;exit}')
sed -i "s|^$k=.*|$k=$R/dhcp@$ALT|" $E; cp $E /root/env.r7
rm -f /root/pause; : > /root/o
( until grep -aq 'Verifying the whole stack' /root/o; do sleep 0.1; done; docker pause LanCache-NG-services > /dev/null; date '+angehalten %T' >> /root/pause ) & W=$!
N=30 f "R7b update, services angehalten" $S update; kill $W 2>/dev/null; cat /root/pause; cmp $E /root/env.r7 && echo ".env wie vor dem Update"; echo "gesund $(g)"; dig +short @192.0.2.10 lancache.steamcontent.com; systemctl is-active lancache-converge.timer
rm -f /root/pause; : > /root/o
( until grep -aq 'Starting the other services' /root/o; do sleep 0.1; done; pkill -TERM -o -f 'setup.sh update'; date '+TERM %T' >> /root/pause ) & W=$!
N=25 f "R8 update mit TERM beim Start der Dienste" $S update; kill $W 2>/dev/null; cat /root/pause; cmp $E /root/env.r7 && echo ".env wie vor dem Update"; echo "gesund $(g)"; systemctl is-active lancache-converge.timer
N=5 f "danach update" $S update; echo "gesund $(g)"; [ "$(sed -n "s/^$k=//p" $E)" = "$NEU" ] && echo "Pin neu"
echo FERTIG
