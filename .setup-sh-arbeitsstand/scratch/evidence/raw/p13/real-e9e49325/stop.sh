E=/opt/lancache-ng/current/deploy/prod/.env
until grep -q '^DNS_UPSTREAM_SERVERS=.*10.77.0.99' $E; do sleep 0.2; done
while grep -q '^DNS_UPSTREAM_SERVERS=.*10.77.0.99' $E; do sleep 0.1; done
p=$(pgrep -of 'setup.sh configure-upstream-dns' ); p=$(pgrep -f 'bash.*setup.sh configure-upstream-dns' | head -1); sleep 1; kill -TERM $p; echo "TERM an $p: $(tr '\0' ' ' < /proc/$p/cmdline)"
