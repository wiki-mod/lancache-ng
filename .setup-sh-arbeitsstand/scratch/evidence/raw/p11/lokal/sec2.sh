# sec2.sh: auf D; Domain von Hand eintragen, ui neu starten (README), Übernahme auf beiden messen, zurücknehmen
F=/opt/lancache-ng/current/services/dns/cdn-domains.txt; S=/opt/lancache-ng/current/setup.sh
q() { dig -b 192.168.77.10 +short +time=3 +tries=1 @192.168.77.$1 neu.example-r14.com A | grep -E '^[0-9.]+$' | head -1; }
warte() { s=$(date +%s); for i in $(seq 50); do p=$(q 10); r=$(q 40); [ "$p|$r" = "$1" ] && break; sleep 4; done; echo "$2 nach $(( $(date +%s)-s )) s: primary '$p' | secondary '$r'"; }
echo "vorher: primary '$(q 10)' | secondary '$(q 40)'"
echo ".example-r14.com" >> $F; $S compose /opt/lancache-ng restart ui > /dev/null 2>&1; echo "restart ui rc $?"
warte '192.168.77.10|192.168.77.10' eingetragen
git -C /opt/lancache-ng/nightly checkout -q -- services/dns/cdn-domains.txt; $S compose /opt/lancache-ng restart ui > /dev/null 2>&1; echo "restart ui rc $?"
warte '|' entfernt
git -C /opt/lancache-ng/nightly status --short; docker ps --format '{{.Names}} {{.Status}}'
