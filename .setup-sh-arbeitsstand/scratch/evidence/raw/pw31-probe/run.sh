set -uo pipefail
G=(git -c user.name=p -c user.email=p@p)
mkdir -p /w/src && cd /w/src && "${G[@]}" init -q -b current_dev .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/bm.yml .github/yaml/build-manifest.yml; cp /p/setup.sh setup.sh; chmod 755 setup.sh; cp /p/prod-compose.yml deploy/prod/docker-compose.yml
echo v1 > services/dns/cdn-domains.txt; printf 'deploy/prod/.env\n' > .gitignore
"${G[@]}" add -A && "${G[@]}" commit -q -m c1 && "${G[@]}" branch master
git clone -q --bare /w/src /w/origin.git
mkdir -p /opt/lancache-ng && git clone -q -b current_dev /w/origin.git /opt/lancache-ng/nightly && ln -sfn nightly /opt/lancache-ng/current
printf 'DNS_SECONDARY_NAME=s1\nDNS_REPLICATION_ROLE=secondary\nLISTEN_IP=192.0.2.10\nPRIMARY_URL=http://198.51.100.1:8080\nLANCACHE_IMAGE_CHANNEL=nightly\nCOMPOSE_PROFILES=secondary\n' > /opt/lancache-ng/nightly/deploy/prod/.env
export PATH=/p/shim:$PATH PROBE_REPO_URL=/w/origin LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0 || echo "kein dummy-Netz"
cd /w/src && (sleep 3; for i in $(seq 1 120); do printf '\n'; sleep 0.3; done) | timeout 150 script -qfec "bash ./setup.sh install latest" /w/typescript > /dev/null 2>&1
echo "rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/typescript | grep -v '^\s*$'; echo "--- current: $(readlink /opt/lancache-ng/current)"; ls /opt/lancache-ng; git -C /opt/lancache-ng/latest status --porcelain --ignored | head; echo "--- docker log"; grep -v ' info' /w/docker.log 
cat /opt/lancache-ng/latest/deploy/prod/.env | grep -E '^(DNS_REPLICATION_ROLE|COMPOSE_PROFILES|IP_HTTP)='
