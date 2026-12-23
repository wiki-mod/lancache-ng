. /p/lib.sh; net; F=$1
stand() { echo "   laeuft: $([[ -e /w/running ]] && echo ja || echo nein); stop-Aufrufe: $(cat /w/stop.log 2>/dev/null | wc -l); .env gleich: $([[ $(sha256sum < $D/.env) = "$S" ]] && echo ja || echo nein); $(cd $D; ls -A | tr '\n' ' ')"; }
neu() { lab_new $F; env_std > $D/.env; printf "$1" >> $D/.env; touch /w/running; }
merke() { rm -f /w/stop.log; touch /w/running; S=$(sha256sum < $D/.env); }
arch() { A=$(ls /var/backups/lancache-ng/*.tar.* | head -1); [[ -n $A ]] || { cat /w/out.txt; exit 9; }; }
umpacken() { rm -rf /w/u; mkdir /w/u; tar -C /w/u -xpf "$A"; U=$(ls -d /w/u/*); "$@"; rm "$A"; tar -C /w/u -cf - "$(basename $U)" | zstd -q -c > "$A"; }
ZEILEN=6
echo "=== 1 gueltiges Archiv, Stack lief"; neu ""; s backup $D; arch; echo GEAENDERT=1 >> $D/.env; merke; s restore "$A" $D; stand
echo "=== 2 abgeschnittenes Archiv"; neu ""; s backup $D >/dev/null; arch; truncate -s -200 "$A"; merke; s restore "$A" $D; stand
echo "=== 3 Volume-Archiv beschaedigt"; neu ""; mkdir -p /w/vol/lancache-ng_x/_data; echo alt > /w/vol/lancache-ng_x/_data/f; s backup $D > /dev/null; arch
 v() { mkdir -p $U/docker-volumes; head -c 700 /dev/urandom > $U/docker-volumes/lancache-ng_x.tar; }; umpacken v; merke; s restore "$A" $D; stand
echo "=== 4 HTTPS an ohne zweite IP im Archiv"; neu ""; s backup $D > /dev/null; arch; h() { sed -i 's/^HTTPS_ENABLED=.*/HTTPS_ENABLED=1/' $U/rootfs$D/.env; }; umpacken h; merke; s restore "$A" $D; stand
sek() { { printf 'DNS_REPLICATION_ROLE=secondary\nCOMPOSE_PROFILES=secondary\nIP_HTTP=192.0.2.20\nLISTEN_IP=192.0.2.30\nLISTEN_IP_HTTPS=192.0.2.30\nDNS_HTTPS_HOST_PORT=8443\nDNS_SECONDARY_NAME=b\nLANCACHE_STATE_DIR=/opt/lancache-ng\n'; img; geheim; } > "$1/.env"; }
echo "=== 5 Archiv eines Secondary"; neu ""; s backup $D > /dev/null; arch; umpacken eval 'sek $U/rootfs$D'; sek $D; merke; s restore "$A" $D; stand
echo "=== 5b Sicherung eines Secondary"; neu ""; sek $D; s backup $D; ls /var/backups/lancache-ng
echo "=== 6 Override im Archiv, anderer am Ziel"; neu ""; printf 'services:\n  proxy:\n    mem_limit: 1g\n' > $D/docker-compose.override.yaml; s backup $D >/dev/null; arch; rm $D/docker-compose.override.yaml; printf 'services:\n  proxy:\n    mem_limit: 9g\n' > $D/docker-compose.override.yml; merke; s restore "$A" $D; stand; cat $D/docker-compose.override.y*ml
echo "=== 7 kein Override im Archiv, einer am Ziel"; neu ""; s backup $D > /dev/null; arch; printf 'services:\n  proxy:\n    mem_limit: 9g\n' > $D/docker-compose.override.yml; merke; s restore "$A" $D; stand
echo "=== 8 v0.4.0-Archiv: nur .env.local"; neu ""; s backup $D > /dev/null; arch; l() { mv $U/rootfs$D/.env $U/rootfs$D/.env.local; }; umpacken l; merke; s restore "$A" $D; stand
echo "=== 9 Archiv ohne bekannte Endung (.tar)"; neu ""; s backup $D >/dev/null; arch; zstd -q -d "$A" -o /w/x.tar; merke; s restore /w/x.tar $D; stand
