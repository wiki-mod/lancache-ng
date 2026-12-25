# f9.sh (Debian): R9 mit Sperre, R11 wirklich voll, R12, R19, R20 mit Terminal, R5
. /root/lib.sh
t() { FRIST=5000 python3 /root/drive.py /root/t.log "$@"; sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' /root/t.log | tr '\r' '\n' | grep -E '✓|✗|⚠|▶|«' | uniq | tail -${N:-10}; }
d() { dig -b 192.168.77.10 +short +time=6 +tries=2 @192.168.77.10 "$1" | tail -1; }
stand() { docker ps -a --format '{{.Names}} {{.ID}}' | sort; md5sum < $E; }
: R9 erledigt
echo "##### R11 null Platz, auch für root"; stand > /root/s1; ls /var/backups/lancache-ng | wc -l; fallocate -l $(( $(stat -f -c "%f*%S" /) - 4194304 )) /root/voll; dd if=/dev/zero of=/root/voll2 bs=4k count=4000 2>/dev/null; stat -f -c 'frei %f' /
$S backup --config > /dev/shm/o2 2>&1 < /dev/null; echo "backup rc $?"; $S update > /dev/shm/o3 2>&1 < /dev/null; echo "update rc $?"; rm -f /root/voll /root/voll2
for o in 2 3; do sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' /dev/shm/o$o | grep -E '✗|⚠|No space' | tail -5; echo --; done; stand > /root/s2; diff /root/s1 /root/s2 && echo "Container und .env gleich"; echo "gesund $(g) DNS $(d lancache.steamcontent.com)"; ls /var/backups/lancache-ng | wc -l; find /var/backups/lancache-ng /opt/lancache-ng -name '*.tmp*' -o -name '*.partial*' | head
echo "##### R12"; R="Use an external=y"
grep -E '^DNS_UPSTREAM_SERVERS' $E; N=14 t "$S configure-upstream-dns" "$R" 'DNS server IPs=9.9.9.9' 'Forward all=all' 'Private domains=none' 'Apply.*=y'; grep -E '^DNS_UPSTREAM_SERVERS' $E; echo "DNS $(d www.debian.org) / $(d lancache.steamcontent.com) gesund $(g)"
echo "-- toter Server, trotzdem übernehmen"; cp $E /root/env.up; N=14 t "$S configure-upstream-dns" "$R" 'DNS server IPs=192.168.77.99' 'Try it anyway=y' 'Forward all=all' 'Private domains=none' 'Apply.*=y'; cmp $E /root/env.up && echo ".env zurückgenommen"; echo "DNS $(d www.debian.org) gesund $(g)"
echo "##### R21 stack --yes"; N=8 f "stack --yes" $S reset-to-last-known-good-config stack --yes; echo "DNS $(d lancache.steamcontent.com) gesund $(g)"
echo "##### R20"; N=5 t "$S reset-sign-in" '\[y/N\]=y'; curl -s -o /dev/null -w 'UI %{http_code}\n' -m 20 http://192.168.77.10:8080/
echo FERTIG1
