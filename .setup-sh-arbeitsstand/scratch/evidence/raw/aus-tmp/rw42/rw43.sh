# R-W4-2: Reihenfolge Checkout/current gegen ersten Primary-Kontakt in cmd_secondary --rotate
set -uo pipefail
G=(git -c user.name=p -c user.email=p@p)
mkdir -p /w/src && cd /w/src && "${G[@]}" init -q -b current_dev .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/bm.yml .github/yaml/build-manifest.yml; cp /p/lib.sh setup.sh
cp /p/compose.yml deploy/prod/docker-compose.yml; echo 'v1' > services/dns/cdn-domains.txt
printf 'deploy/prod/.env\n' > .gitignore
"${G[@]}" add -A && "${G[@]}" commit -q -m c1 && "${G[@]}" branch master
git clone -q --bare /w/src /w/origin.git
export LANCACHE_REPO_URL=/w/origin
mkdir -p /opt/lancache-ng && git clone -q -b current_dev /w/origin.git /opt/lancache-ng/nightly
ln -sfn nightly /opt/lancache-ng/current
cat > /opt/lancache-ng/nightly/deploy/prod/.env <<'E2'
DNS_SECONDARY_NAME=s1
DNS_REPLICATION_ROLE=secondary
LISTEN_IP=192.0.2.10
IP_HTTP=192.0.2.10
PRIMARY_URL=http://198.51.100.1:8080
LANCACHE_IMAGE_CHANNEL=nightly
E2
# Ursprung weiter: neuer Commit auf current_dev (cdn-domains v2)
cd /w/src && echo v2 > services/dns/cdn-domains.txt && "${G[@]}" commit -q -am c2 && git push -q /w/origin.git current_dev
source /p/lib.sh; set +e; LANCACHE_REPO_URL=/w/origin; export LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
SCRIPT_DIR=/opt/lancache-ng/nightly; load_script_dir_sot; ensure_default_install_dir
stand() { printf '[%s] current=%s nightly=%s latest=%s cdn=%s\n' "$1" "$(readlink /opt/lancache-ng/current)" \
  "$(git -C /opt/lancache-ng/nightly log -1 --format=%s 2>/dev/null)" "$(git -C /opt/lancache-ng/latest log -1 --format=%s 2>/dev/null || echo -)" \
  "$(cat /opt/lancache-ng/nightly/services/dns/cdn-domains.txt)"; }
require_root() { :; }
echo 0 > /w/n; ev() { local n; n=$(( $(cat /w/n) + 1 )); echo "$n" > /w/n; echo "EREIGNIS $n: $*"; }
assert_prebuilt_image_platform_supported() { :; }; install_missing_tools() { :; }
install_health_gate_tools() { :; }; install_secret_generator_tools() { :; }
command_available() { :; }
docker() { case "$1" in info) echo ok;; ps) return 0;; *) echo "STUB docker $*" >&2; return 1;; esac; }
compose_v2_version() { echo 2.30; }
host_service_manager() { echo systemd; }
host_unit_exists() { return 1; }
terminal_available() { return 0; }
confirm() { ev "Rueckfrage: $1 -> ja"; return 0; }
host_unit_action() { ev "host_unit_action $* (alle Container des Hosts starten neu, auch der laufende Secondary)"; }
wait_for_docker_daemon() { :; }
pin_channel_stack() { :; }
channel_ref_commit() { git -C "$1" fetch -q origin && git -C "$1" rev-parse "origin/$2"; }
exec_setup_sh() { ev "exec_setup_sh $1"; exit 42; }
mkdir -p /etc/docker; echo '{"userland-proxy": false}' > /etc/docker/daemon.json
http_post_json() {
  local -n _b="$1" _c="$2"; _c=200
  if [[ "$4" == *'"preview":true'* ]]; then
    ev "Primary-Kontakt Preview"
    _b='{"primary_https":"","image_registry":"ghcr.io","image_prefix":"wiki-mod/lancache-ng","image_channel":"nightly","image_tag":"nightly"}'
  else
    ev "REGISTRIERUNG beim Primary ausgefuehrt (Primary fuehrt s1 jetzt in seiner Liste)"
    _b='{"primary_https":"","pdns_api_key":"k","tsig_name":"t","zones":["lan"],"tsig_secret":"s","primary":"keine-ip","dns_local_reverse_zones":""}'
  fi
}
lancache_expected_image_pins() { local -n _t="$1" _r="$2"; _t=nightly; _r=$(lancache_image_ref_vars | awk '{print $1"=x"}'); _r=$'\n'"$_r"; }
assert_resolved_image_tag_platform_supported() { :; }
cd /opt/lancache-ng
( SCRIPT_DIR=/opt/lancache-ng/current; load_script_dir_sot; LANCACHE_IMAGE_CHANNEL=nightly cmd_secondary --rotate --name s1 --token t --primary http://198.51.100.1:8080 --listen-ip 192.0.2.10 ) </dev/null
echo "rc=$? (exec-Stub; zweiter Lauf wie nach exec)"
( SCRIPT_DIR=/opt/lancache-ng/current; load_script_dir_sot; LANCACHE_IMAGE_CHANNEL=nightly cmd_secondary --rotate --name s1 --token t --primary http://198.51.100.1:8080 --listen-ip 192.0.2.10 ) </dev/null
echo "rc=$?"
