P=${1:-10.77.0.10}; Q=${2:-10.77.0.11}
for n in lancache.steamcontent.com content1.steamcontent.com example.com ui.lancache-ng.lan lancache-ng.lan; do for s in $P $Q; do echo "$n @$s -> $(dig +short +time=4 +tries=1 A $n @$s | tr '\n' ' ')"; done; done
echo "TCP $P: $(dig +tcp +short A example.com @$P | head -1)"
[ "$3" = dnsonly ] && exit
curl -s -o /dev/null -w 'Admin-UI %{http_code}\n' http://$P:8080/
U=http://deb.debian.org/debian/dists/trixie/InRelease
for i in 1 2; do curl -s -o /tmp/a$i -D - --resolve deb.debian.org:80:$P $U | grep -iE '^HTTP|cache|upstream' ; done; cmp /tmp/a1 /tmp/a2 && echo "$(stat -c %s /tmp/a1) Bytes, beide gleich"
curl -s -o /tmp/d $U; cmp /tmp/a1 /tmp/d && echo "gleich mit dem Original"
curl -sk -o /dev/null -w "HTTPS ueber $Q %{http_code}\n" --resolve deb.debian.org:443:$Q https://deb.debian.org/debian/dists/trixie/InRelease
