. /p/lib.sh; net
auf() { lab_new $1; { env_std | grep -v ^DHCP_MODE; printf 'DHCP_MODE=off\nPDNS_DIR=/opt/lancache-ng/pdns/primary\nUI_BIND_IP=192.0.2.20\nCACHE_MAX_GB=77\nNOTIZ=behalten\n'; } > $D/.env; printf 'services:\n  proxy:\n    mem_limit: 1g\n' > $D/docker-compose.override.yml; printf 'LOG_QUERIES=1\n' > $D/.env.local; mkdir -p /w/vol/lancache-ng_x/_data; echo "inhalt $1" > /w/vol/lancache-ng_x/_data/f; chmod 2770 /w/vol/lancache-ng_x/_data; chown 100:101 /w/vol/lancache-ng_x/_data/f; }
for von in alt neu; do auf $von; s backup $D > /dev/null; A=$(ls /var/backups/lancache-ng/*.tar.*); cp $A /q-$von.tar.zst; done
for paar in "alt alt" "alt neu" "neu alt" "neu neu"; do set -- $paar
 lab_new $2; env_std | sed s/^HTTPS_ENABLED.*/HTTPS_ENABLED=0/ > $D/.env; echo ANDERS=1 >> $D/.env; mkdir -p /w/vol/lancache-ng_x/_data; echo falsch > /w/vol/lancache-ng_x/_data/g; rm -rf /opt/lancache-ng/pdns/primary/*; touch /w/running
 ZEILEN=1; echo "=== Archiv $1, Restore $2: $(s restore /q-$1.tar.zst $D | cut -c1-120)"
 schl $D/.env | md5sum; schl $D/.env | grep -E 'NOTIZ|ANDERS|CACHE_MAX|PDNS_DIR|UI_BIND|DHCP_MODE|KEA'; cat $D/.env.local; echo "Override: $(ls $D | grep override)"; echo "PowerDNS: $(cat /opt/lancache-ng/pdns/primary/pdns.sqlite3)"; (cd /w/vol/lancache-ng_x/_data; stat -c '%a %u:%g %n' . *; cat *); pfade | grep -E 'PDNS_DIR|KEA|CACHE_DIR'
done
