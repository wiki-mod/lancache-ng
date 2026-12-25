# f8.sh (Debian): R9, R10, R11, R12, R18, R19, R20, R21
. /root/lib.sh
t() { : > /root/t.rc; FRIST=5000 python3 /root/drive.py /root/t.log "$@" > /root/t.rc 2>&1; cat /root/t.rc; sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' /root/t.log | tr '\r' '\n' | grep -E '✓|✗|⚠|▶|«' | uniq | tail -${N:-10}; }
d() { dig -b 192.168.77.10 +short +time=6 +tries=2 @192.168.77.10 "$1" | tail -1; }
stand() { docker ps -a --format '{{.Names}} {{.ID}}' | sort; md5sum < $E; }
echo "##### R9 zwei Befehle zugleich"; stand > /root/s1
$S backup --config > /root/p1 2>&1 < /dev/null & A=$!; sleep 12; N=3 f "zweiter Befehl: reset-sign-in" $S reset-sign-in; N=2 f "zweiter Befehl: auto-update" $S auto-update; wait $A; echo "backup rc $?"
echo "##### R10 Netz weg"; GW=$(ip route show default | head -1); ip route del default; N=5 f "update ohne Netz" $S update; ip route add $GW; stand > /root/s2; diff /root/s1 /root/s2 && echo "Container und .env gleich"; echo "gesund $(g) DNS $(d lancache.steamcontent.com)"
echo "##### R11 Platte voll"; Z=/opt/lancache-ng; FREI=$(df --output=avail -B1 / | tail -1); fallocate -l $((FREI-2000000)) /root/voll; df -h / | tail -1; N=5 f "backup --full bei voller Platte" $S backup --full; N=5 f "update bei voller Platte" $S update; rm -f /root/voll; stand > /root/s2; diff /root/s1 /root/s2 && echo "Container und .env gleich"; echo "gesund $(g)"; ls -la /var/backups/lancache-ng | tail -4
echo "##### R20 Anmeldung"; N=4 f "reset-sign-in" $S reset-sign-in; grep -cE '^UI_AUTH' $E; curl -s -o /dev/null -w 'UI %{http_code}\n' -m 20 http://192.168.77.10:8080/
echo "##### R21"; N=6 f "stack ohne Bestätigung" $S reset-to-last-known-good-config stack; N=6 f "dns ohne Zone" $S reset-to-last-known-good-config dns; N=6 f "unbekannt" $S reset-to-last-known-good-config quatsch
echo "##### R18"; N=3 f "install-requirements-primary" $S install-requirements-primary
echo FERTIG1
