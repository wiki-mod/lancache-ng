# m1nach.sh: Zustand nach dem Umstieg von 0.3.2
export PATH=$PATH:/usr/sbin; L=/opt/lancache-ng; ls $L | tr '\n' ' '; echo; echo "current -> $(readlink $L/current)"
E=$(ls $L/current/deploy/prod/.env $L/deploy/prod/.env 2>/dev/null | head -1); echo "$E"; for k in IP_HTTP CACHE_MAX_GB CACHE_MEM_MB LANCACHE_IMAGE_CHANNEL LANCACHE_STATE_DIR DHCP_DOMAIN; do grep "^$k=" $E; done
for n in x.example-m1.com example-m1.com nas.lan lancache.steamcontent.com www.debian.org; do echo "$n -> $(dig -b 192.168.77.60 +short +time=6 +tries=2 @192.168.77.60 $n | head -1)"; done
find $L /var/lib/docker/volumes -name m1-marke 2>/dev/null; for i in 1 2; do curl -s -o /dev/null -m 90 -D - --resolve ctldl.windowsupdate.com:80:192.168.77.60 http://ctldl.windowsupdate.com/msdownload/update/v3/static/trustedr/en/disallowedcertstl.cab | tr -d '\r' | grep -i '^x-cache-status'; done
curl -s -o /dev/null -w 'UI %{http_code}\n' -m 30 http://192.168.77.60:8080/; docker ps -a --format '{{.Names}} {{.Status}}'; systemctl is-active lancache.service lancache-converge.timer; systemctl list-unit-files | grep -i lancache; ls /var/backups/lancache-ng /opt/lancache-ng/backups 2>/dev/null; docker volume ls -q | tr '\n' ' '
