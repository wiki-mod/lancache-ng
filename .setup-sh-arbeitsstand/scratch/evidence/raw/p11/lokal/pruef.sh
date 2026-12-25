# pruef.sh <ip>: Beobachtung in der VM
ip=$1; P=/opt/lancache-ng
echo "== Container"; docker ps -a --format '{{.Names}} {{.Status}}'
echo "== DNS"; command -v dig >/dev/null || { [ -f /etc/alpine-release ] && apk add -q bind-tools || DEBIAN_FRONTEND=noninteractive apt-get install -y -qq dnsutils >/dev/null 2>&1; }
for n in lancache.steamcontent.com steam.cache.lancache.net download.epicgames.com www.debian.org; do echo "$n -> $(dig +short +time=5 +tries=2 @$ip $n A | head -3 | tr '\n' ' ')"; done; dig +time=5 @$ip lancache.steamcontent.com | grep -E 'status:|flags:'
echo "== Proxy"; for i in 1 2; do curl -s -o /dev/null -m 60 -D - -H 'Host: download.epicgames.com' http://$ip/ | tr -d '\r' | grep -iE '^HTTP|cache'; done
echo "== UI"; curl -s -o /dev/null -m 20 -w '%{http_code}\n' http://$ip:8080/
echo "== Zähler"; for c in ui services; do docker exec LanCache-NG-$c sh -c 'awk "{print \$1}" /host/net/dev | tr "\n" " "; ls /host/net/stat | tr "\n" " "; wc -l < /host/net/stat/nf_conntrack'; done
