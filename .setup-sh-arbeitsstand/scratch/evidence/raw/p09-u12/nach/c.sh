. /p/lib.sh; mkdir -p /q
for F in alt neu; do lab_new $F; env_std > $D/.env; printf "CACHE_DIR=$D/cache\nLOG_QUERIES=1\n" > $D/.env.local; ZEILEN=30; echo "== $F Sicherung"; s backup $D; ls -A /var/backups/lancache-ng $D; [[ $F = neu ]] || cp /var/backups/lancache-ng/*.tar.* /q/o.tar.zst
 h=$(sha256sum < $D/.env.local); cp -a /opt/lancache-ng/nightly /opt/lancache-ng/latest; N=/opt/lancache-ng/latest/deploy/prod; rm -f $N/.env $N/.env.local; echo "== $F Restore nach latest"; s restore /q/o.tar.zst $N; ls -A $N; cat $N/.env.local; done
