# sec.sh: auf D; fragt Primary und Secondary, ändert eine CDN-Domain, misst die Übernahme
export PATH=$PATH:/usr/sbin
for n in lancache.steamcontent.com download.epicgames.com www.debian.org; do echo "$n: primary $(dig -b 192.168.77.10 +short +time=5 @192.0.2.10 $n A | head -1) | secondary $(dig -b 192.168.77.10 +short +time=5 @192.0.2.40 $n A | head -1)"; done
E=/opt/lancache-ng/current/deploy/prod/.env
docker exec LanCache-NG-dns pdnsutil list-all-zones 2>/dev/null | head -5
F=/opt/lancache-ng/current/services/dns/cdn-domains.txt; cp $F /root/cdn.vor
echo "vorher neu.example-r14.com: $(dig -b 192.168.77.10 +short @192.0.2.40 neu.example-r14.com A | head -1)"; echo ".example-r14.com" >> $F; s=$(date +%s)
for i in $(seq 24); do p=$(dig -b 192.168.77.10 +short +time=3 @192.0.2.10 neu.example-r14.com A | head -1); q=$(dig -b 192.168.77.10 +short +time=3 @192.0.2.40 neu.example-r14.com A | head -1); [ "$p$q" = 192.0.2.10192.0.2.10 ] && break; sleep 5; done
echo "nach $(( $(date +%s)-s )) s: primary $p | secondary $q"; cp /root/cdn.vor $F; git -C /opt/lancache-ng/nightly status --short | head
