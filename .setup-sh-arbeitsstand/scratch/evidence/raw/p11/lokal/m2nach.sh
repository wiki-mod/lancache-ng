# m2nach.sh: Vergleich nach dem Umstieg
L=/opt/lancache-ng; E=$L/current/deploy/prod/.env; echo "current -> $(readlink $L/current)"; ls -a $L/*/deploy/prod | grep -E '^\.env|^/opt' | tr '\n' ' '; echo
grep -vE '^#|^$' $E | sort > /root/env.neu; echo "Schlüssel alt $(wc -l < /root/env.alt) neu $(wc -l < /root/env.neu)"
echo "-- geänderte oder entfallene Schlüssel (ohne Werte):"; while IFS='=' read -r k v; do n=$(grep "^$k=" /root/env.neu | cut -d= -f2-); grep -q "^$k=" /root/env.neu || { echo "entfallen: $k"; continue; }; [ "$n" = "$v" ] || echo "geändert: $k"; done < /root/env.alt
for n in x.example-m2.com nas.lancache-ng.lan lancache.steamcontent.com www.debian.org; do echo "$n -> $(dig +short +time=6 +tries=2 @192.168.77.40 $n | head -1)"; done
curl -s -o /dev/null -m 90 -D - --resolve ctldl.windowsupdate.com:80:192.168.77.40 http://ctldl.windowsupdate.com/msdownload/update/v3/static/trustedr/en/disallowedcertstl.cab | tr -d '\r' | grep -i '^x-cache-status'
sha256sum $L/ca/ca.crt | cut -c1-16; echo | timeout 30 openssl s_client -connect 192.168.77.41:443 -servername steamcdn-a.akamaihd.net -CAfile $L/ca/ca.crt 2>/dev/null | grep -E 'issuer=|Verify return code' | head -2
curl -s -o /dev/null -w 'UI %{http_code}\n' -m 30 http://192.168.77.40:8080/; docker ps -a --format '{{.Names}} {{.Status}}'; rc-status -a | grep lanc; ls /var/backups/lancache-ng; docker volume ls -q | tr '\n' ' '
