set -uo pipefail
G=(git -c user.name=p -c user.email=p@p)
mkdir -p /w/src && cd /w/src && "${G[@]}" init -q -b current_dev .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/bm.yml .github/yaml/build-manifest.yml; cp /p/setup.sh setup.sh; chmod 755 setup.sh; cp /p/prod-compose.yml deploy/prod/docker-compose.yml
echo v1 > services/dns/cdn-domains.txt; printf 'deploy/prod/.env\n' > .gitignore
"${G[@]}" add -A && "${G[@]}" commit -q -m c1 && "${G[@]}" branch master
git clone -q --bare /w/src /w/origin.git
mkdir -p /opt/lancache-ng && git clone -q -b current_dev /w/origin.git /opt/lancache-ng/nightly && ln -sfn nightly /opt/lancache-ng/current
printf 'DNS_REPLICATION_ROLE=primary\nCOMPOSE_PROFILES=primary\nLANCACHE_IMAGE_CHANNEL=nightly\nIP_HTTP=192.0.2.20\n' > /opt/lancache-ng/nightly/deploy/prod/.env; printf '%b' "${EXTRA_ENV:-}" >> /opt/lancache-ng/nightly/deploy/prod/.env; [[ -n "${ROLLE:-}" ]] && sed -i "s/^DNS_REPLICATION_ROLE=.*/DNS_REPLICATION_ROLE=$ROLLE/; s/^COMPOSE_PROFILES=.*/COMPOSE_PROFILES=$ROLLE/" /opt/lancache-ng/nightly/deploy/prod/.env; echo '--- .env:'; cat /opt/lancache-ng/nightly/deploy/prod/.env
# Origin eine Fassung weiter: beide Läufe sehen "the code moves"
echo v2 > services/dns/cdn-domains.txt && "${G[@]}" commit -qam c2 && git push -q /w/origin.git current_dev
mkdir -p /etc/docker && echo '{"userland-proxy": false}' > /etc/docker/daemon.json
export PATH=/p/shim:$PATH PROBE_REPO_URL=/w/origin LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0 || echo "kein dummy-Netz"
touch /w/marke; sleep 1
envsum() { sha256sum /opt/lancache-ng/nightly/deploy/prod/.env | cut -c1-16; }
echo "vorher: HEAD $(git -C /opt/lancache-ng/nightly log --oneline -1) .env $(envsum)"
chmod -R o+rX /opt/lancache-ng /p 2>/dev/null
WRAP=""; [[ "${ALS:-root}" = nobody ]] && WRAP="setpriv --reuid=65534 --regid=65534 --clear-groups"
(sleep 2; for i in $(seq 1 60); do printf '\n'; sleep 0.5; done) | timeout 90 script -qfec "$WRAP bash /opt/lancache-ng/current/setup.sh ${BEFEHL:-update} ${ZIEL:-}" /w/ts > /dev/null 2>&1; echo "rc=$?"
sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -v '^\s*$' | head -40
echo "nachher: HEAD $(git -C /opt/lancache-ng/nightly log --oneline -1) .env $(envsum)"
echo "--- geänderte Dateien seit Start (ohne /proc /sys /dev /w /tmp):"
find / -xdev -newer /w/marke -type f 2>/dev/null | grep -v '^/proc\|^/sys\|^/dev\|^/w/\|^/tmp/' | head -30
