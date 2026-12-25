# f3.sh: R6 update auf anderes Image, R7 Rückweg bei krankem Dienst, R8 Abbruch
. /root/lib.sh
R=ghcr.io/wiki-mod/lancache-ng; k=LANCACHE_IMAGE_REF_SERVICES; NEU=$(sed -n "s/^$k=//p" $E)
ALT=$(docker buildx imagetools inspect $R/services:latest | awk '/^Digest:/{print $2;exit}'); echo "neu ${NEU##*@}"; echo "alt $ALT"
alt() { sed -i "s|^$k=.*|$k=$R/services@$ALT|" $E; }; pin() { [ "$(sed -n "s/^$k=//p" $E)" = "$NEU" ] && echo "Pin: neu" || echo "Pin: alt"; }
bild() { docker inspect -f '{{.Config.Image}} {{.State.Health.Status}}' LanCache-NG-services | cut -c1-140; }
alt; f "R6 update auf anderes Image" $S update; pin; bild; echo "gesund $(g)"
alt; docker compose -f /dev/null version >/dev/null 2>&1; N=5 f "Stand mit altem Pin starten" $S converge-tick; bild
echo "--- R7: ui wird während der Prüfung angehalten"
( for i in $(seq 900); do grep -aq 'healthy\|Waiting for' /root/o && [ -n "$(docker ps -q --filter name=LanCache-NG-services)" ] && grep -aq 'Started\|Recreated' /root/o && { docker pause LanCache-NG-services; echo "angehalten $(date +%T)" >> /root/pause; break; }; sleep 0.3; done ) & W=$!
: > /root/o; N=30 f "R7 update, services angehalten" $S update; kill $W 2>/dev/null; cat /root/pause; docker unpause LanCache-NG-services 2>/dev/null; pin; bild; echo "gesund $(g)"
echo FERTIG
