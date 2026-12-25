# m1vor.sh: Bestand 0.3.2 (Quickstart) mit Daten füllen
export PATH=$PATH:/usr/sbin; L=/opt/lancache-ng; U=http://192.168.77.60:8080; J=/root/jar; rm -f $J
c() { curl -s -c $J -b $J $U/domains | grep -oE 'name="csrf[a-z_]*" value="[^"]+' | head -1 | sed 's/.*value="//'; }
for i in 1 2; do curl -s -o /dev/null -m 90 -D - --resolve ctldl.windowsupdate.com:80:192.168.77.60 http://ctldl.windowsupdate.com/msdownload/update/v3/static/trustedr/en/disallowedcertstl.cab | tr -d '\r' | grep -i '^x-cache-status'; done
curl -s -c $J -b $J $U/domains | grep -oE 'action="[^"]*"' | sort -u | tr '\n' ' '; echo; echo "Token-Länge $(c | wc -c)"
curl -s -m 90 -b $J -c $J --data-urlencode "csrf_token=$(c)" --data-urlencode "domain=.example-m1.com" -o /dev/null -w 'Domain HTTP %{http_code}\n' $U/domains/dns/add
curl -s -m 90 -b $J -c $J --data-urlencode "csrf_token=$(c)" --data-urlencode "name=nas" --data-urlencode "record_type=A" --data-urlencode "ttl=300" --data-urlencode "content=192.168.77.200" -o /dev/null -w 'LAN-Eintrag HTTP %{http_code}\n' $U/domains/lan/add
sleep 20; for n in x.example-m1.com nas.lan nas.lancache.lan lancache.steamcontent.com www.debian.org; do echo "$n -> $(dig -b 192.168.77.60 +short +time=5 @192.168.77.60 $n | head -1)"; done
echo m1 > $L/cache/m1-marke; ls -a $L | tr '\n' ' '; grep -vE '^#|^$' $L/.env | sort > /root/env.alt; wc -l < /root/env.alt; grep -E '^(DHCP_DOMAIN|LANCACHE_IMAGE|IP_|CACHE)' $L/.env; docker volume ls -q | tr '\n' ' '; docker ps --format '{{.Names}} {{.Status}}'; git -C $L log -1 --format=%h; git -C $L status --short | head
