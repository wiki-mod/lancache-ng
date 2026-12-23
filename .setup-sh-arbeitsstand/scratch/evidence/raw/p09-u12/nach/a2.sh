. /p/lib.sh; mkdir -p /q
werte() { f 'e='"$D"'/.env; for k in $(env_file_keys $e); do echo "$k=$(get_env_var $k $e last only)"; done | sort'; }
echo "=== J-40: Vorpruefung ohne Nebenwirkung"
baum() { find /opt/lancache-ng /srv/lancache /var/backups /etc/docker -path /opt/lancache-ng/nightly/.git -prune -o ! -name probe.sh -printf '%p %y %m %U:%G %l\n' 2>/dev/null | sort; find /opt/lancache-ng /srv/lancache -path /opt/lancache-ng/nightly/.git -prune -o -type f ! -name probe.sh -exec sha256sum {} + | sort -k2; }
for fall in neu v040 altca; do lab_new neu
 { env_std; echo CACHE_MAX_SIZE=2048m; } > $D/.env
 [[ $fall = neu ]] || sed -i 's/^IP_HTTP=/IP_STANDARD=/; s/^HTTPS_ENABLED=/SSL_ENABLED=/' $D/.env
 mkdir -p /srv/lancache/kea; echo x > /srv/lancache/kea/l
 if [[ $fall = altca ]]; then for c in /opt/lancache-ng/nightly /opt/lancache-ng; do mkdir -p $c/certs; echo CA > $c/certs/ca.crt; echo K > $c/certs/ca.key; done; fi
 mkdir -p /w/x/opt/lancache-ng/nightly/deploy/prod; cp $D/.env $D/docker-compose.yml /w/x/opt/lancache-ng/nightly/deploy/prod/; [[ $fall != v040 ]] || mv /w/x/opt/lancache-ng/nightly/deploy/prod/.env /w/x/opt/lancache-ng/nightly/deploy/prod/.env.local; echo m > /w/x/manifest.txt
 e=/w/x/opt/lancache-ng/nightly/deploy/prod/.env; baum > /w/b1; : > /w/docker.log
 f "[[ $fall != v040 ]] || rename_lone_env_local /w/x/opt/lancache-ng/nightly/deploy/prod; check_unpacked_backup /w/x /w/x /w/x/opt/lancache-ng/nightly/deploy/prod $e" > /w/o; echo "-- $fall rc=$?"; grep '✗' /w/o; baum | diff /w/b1 - && echo "   Baum gleich ($(wc -l < /w/b1) Zeilen)"; echo "   Docker-Aufrufe:"; grep -v ' config \| version' /w/docker.log | sort | uniq -c
 schl /w/x/check/deploy/prod/.env | head -4; done
