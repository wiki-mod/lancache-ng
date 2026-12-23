# Laborumgebung; lab_new FASSUNG baut /opt/lancache-ng/nightly frisch auf
export PATH=/p/shim:$PATH LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng TMPDIR=/tmp
D=/opt/lancache-ng/nightly/deploy/prod
G=(git -c user.name=p -c user.email=p@p -c init.defaultBranch=current_dev)
lab_new() {
  rm -rf /w /opt/lancache-ng /srv/lancache /var/backups/lancache-ng; mkdir -p /w /opt/lancache-ng /etc/docker
  [[ -e /etc/docker/daemon.json ]] || echo '{"userland-proxy": false}' > /etc/docker/daemon.json
  mkdir /opt/lancache-ng/nightly; cd /opt/lancache-ng/nightly || exit
  cp -r /p/src/. .; cp /p/$1/setup.sh setup.sh; chmod 755 setup.sh; printf 'deploy/prod/.env\ndeploy/prod/.env.local\n' > .gitignore
  "${G[@]}" init -q .; "${G[@]}" add -A; "${G[@]}" commit -qm c1; ln -sfn nightly /opt/lancache-ng/current
  mkdir -p /opt/lancache-ng/{pdns/primary,kea,ca}; echo daten > /opt/lancache-ng/pdns/primary/pdns.sqlite3
}
img() { local r; printf 'LANCACHE_IMAGE_REGISTRY=ghcr.io\nLANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng\nLANCACHE_IMAGE_CHANNEL=nightly\nLANCACHE_IMAGE_TAG=nightly\n'; for r in DHCP DNS PROXY SERVICES UI; do echo "LANCACHE_IMAGE_REF_$r=ghcr.io/wiki-mod/lancache-ng/${r,,}@sha256:$(printf '%064d' 1)"; done; }
geheim() { local k; for k in DDNS_TSIG_KEY PDNS_API_KEY SNMP_COMMUNITY SECONDARY_REGISTRATION_TOKEN CACHEHAMSTER_SESSION_KEY; do echo "$k=$(printf %032d 7)"; done; }
env_std() { printf 'DNS_REPLICATION_ROLE=primary\nCOMPOSE_PROFILES=primary\nIP_HTTP=192.0.2.20\nHTTPS_ENABLED=0\nDHCP_MODE=off\nLANCACHE_STATE_DIR=/opt/lancache-ng\n'; img; geheim; }
net() { ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0; }
s() { timeout -k 5 170 bash /opt/lancache-ng/nightly/setup.sh "$@" </dev/null > /w/out.txt 2>&1; echo "rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/out.txt | grep -v '^\s*$' | tail -n "${ZEILEN:-12}"; }
# Funktion aus setup.sh im echten Kontext aufrufen: f 'befehl'
f() { sed 's/^        cmd_install_requirements; exit 0 ;;/        eval "$PROBE"; exit $? ;;/' /opt/lancache-ng/nightly/setup.sh > /opt/lancache-ng/nightly/probe.sh; PROBE="$1" timeout -k 5 400 bash /opt/lancache-ng/nightly/probe.sh install-requirements </dev/null 2>&1 | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' | grep -v '^\s*$\|level=warning'; return "${PIPESTATUS[0]}"; }
mig() { f "migrate_env_for_update ${1:-$D} 1" > /w/m.txt; echo "   rc=$?"; grep -E '⚠|✗' /w/m.txt | sed 's/^/   /'; }
pfade() { f 'e=$(runtime_env_file_for_install_dir '"$D"'); for k in $(prod_state_keys); do echo "$k=$(prod_state_dir_for_key $k "$e")"; done'; }
cfg() { f 'stack_compose '"$D"' "$(runtime_env_file_for_install_dir '"$D"')" config'; }
schl() { sed -E '/^#|^$/d; s/^([A-Z_]*(TOKEN|KEY|SECRET|COMMUNITY)[A-Z_]*)=.+/\1=<gesetzt>/; /^LANCACHE_IMAGE/d' "$1" | sort; }
