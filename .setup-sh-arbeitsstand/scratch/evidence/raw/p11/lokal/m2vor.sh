# m2vor.sh: Bestand 0.4.0 mit Daten füllen und festhalten
L=/opt/lancache-ng; U=http://192.168.77.40:8080; J=/root/jar; rm -f $J
c() { curl -s -c $J -b $J $U/domains | grep -oE "name=\"csrf_token\" value=\"[0-9a-f]+" | head -1 | grep -oE "[0-9a-f]{40,}"; }
for i in 1 2; do curl -s -o /dev/null -m 90 -D - --resolve ctldl.windowsupdate.com:80:192.168.77.40 http://ctldl.windowsupdate.com/msdownload/update/v3/static/trustedr/en/disallowedcertstl.cab | tr -d '\r' | grep -i '^x-cache-status'; done
curl -s -m 90 -b $J -c $J --data-urlencode "csrf_token=$(c)" --data-urlencode "domain=.example-m2.com" -o /dev/null -w 'Domain HTTP %{http_code}\n' $U/domains/domain-add
curl -s -m 90 -b $J -c $J --data-urlencode "csrf_token=$(c)" --data-urlencode "name=nas" --data-urlencode "ip=192.168.77.200" --data-urlencode "record_type=A" --data-urlencode "ttl=300" --data-urlencode "content=192.168.77.200" --data-urlencode "value=192.168.77.200" -o /dev/null -w 'LAN-Eintrag HTTP %{http_code}\n' $U/domains/record-add
sleep 20; for n in x.example-m2.com nas.lan lancache.steamcontent.com; do echo "$n -> $(dig +short +time=5 @192.168.77.40 $n | head -1)"; done
E=$(ls $L/latest/deploy/prod/.env* | head -1); echo "$E"; grep -vE '^#|^$' $E | sort > /root/env.alt; wc -l < /root/env.alt; cut -d= -f1 /root/env.alt | tr '\n' ' '
find $L -path '*/cache/*' -type f -size +100c | wc -l; sha256sum $(find $L/ca /var/lib/docker/volumes -name 'ca*.crt' 2>/dev/null) | cut -c1-16,65-; docker volume ls -q | tr '\n' ' '; git -C $L/latest status --short | head
