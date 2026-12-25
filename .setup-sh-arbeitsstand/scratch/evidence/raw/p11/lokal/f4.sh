# f4.sh: R7 Rückweg (neuer services-Container wird angehalten), R8 Strg-C beim Rückweg nicht enthalten
. /root/lib.sh
R=ghcr.io/wiki-mod/lancache-ng; k=LANCACHE_IMAGE_REF_SERVICES; NEU=$(sed -n "s/^$k=//p" $E)
ALT=$(docker buildx imagetools inspect $R/services:latest | awk '/^Digest:/{print $2;exit}')
until [ "$(g)" = 4 ]; do sleep 3; done
sed -i "s|^$k=.*|$k=$R/services@$ALT|" $E; cp $E /root/env.r7; rm -f /root/pause; : > /root/o
( until grep -aq 'Starting the other services' /root/o; do sleep 0.2; done
  until [ "$(docker inspect -f '{{.Config.Image}} {{.State.Status}}' LanCache-NG-services 2>/dev/null)" = "$NEU running" ]; do sleep 0.2; done
  docker pause LanCache-NG-services > /dev/null; date '+angehalten %T' >> /root/pause ) & W=$!
N=40 f "R7 update, neuer services-Container angehalten" $S update; kill $W 2>/dev/null; cat /root/pause
cmp $E /root/env.r7 && echo ".env wie vor dem Update"; docker ps -a --format '{{.Names}} {{.Status}}'; docker inspect -f '{{.Config.Image}}' LanCache-NG-services; echo "erwartet alt: $ALT"; dig +short @192.0.2.10 lancache.steamcontent.com
echo FERTIG
