# sec3.sh: auf D; Domain über die Admin-UI eintragen und entfernen, Übernahme auf beiden messen
U=http://192.168.77.10:8080; J=/root/jar; rm -f $J
q() { dig -b 192.168.77.10 +short +time=3 +tries=1 @192.168.77.$1 neu.example-r14.com A | grep -E '^[0-9.]+$' | head -1; }
warte() { s=$(date +%s); for i in $(seq 45); do p=$(q 10); r=$(q 40); [ "$p|$r" = "$1" ] && break; sleep 4; done; echo "$2 nach $(( $(date +%s)-s )) s: primary '$p' | secondary '$r'"; }
post() { t=$(curl -s -c $J -b $J $U/api/csrf | jq -r .token); curl -s -m 60 -c $J -b $J --data-urlencode "csrf_token=$t" --data-urlencode "domain=.example-r14.com" -w ' HTTP %{http_code}\n' "$U$1" | tail -c 200; }
for i in $(seq 40); do curl -sf -m 5 $U/api/cdn >/dev/null && break; sleep 3; done
echo "vorher: '$(q 10)' | '$(q 40)'"; post /domains/domain-add; warte '192.168.77.10|192.168.77.10' eingetragen
post /domains/domain-remove; warte '|' entfernt
docker logs --since 8m LanCache-NG-ui 2>&1 | grep -v 'stats: host' | tail -8
