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
ensure_stack_requirements_installed() { echo "STUB ensure_stack_requirements_installed (P-W4-1: Docker-Neustart moeglich)"; }
install_missing_tools() { :; }
pin_channel_stack() { echo "STUB pin_channel_stack $2 (Registry, kein Primary)" >&2; }
channel_ref_commit() { git -C "$1" fetch -q origin && git -C "$1" rev-parse "origin/$2"; }
choose_bind_ip() { local -n _o="$1"; _o=192.0.2.10; }
exec_setup_sh() { stand "vor exec (noch kein Primary-Kontakt)"; echo "STUB exec_setup_sh $1"; exit 42; }
http_post_json() { echo "ERSTER PRIMARY-KONTAKT: $3"; stand "beim ersten Kontakt"; return 1; }
cd /opt/lancache-ng
for ch in nightly latest; do
  stand "Start Fall $ch"
  ( LANCACHE_IMAGE_CHANNEL=$ch cmd_secondary --rotate --name s1 --token falsch --primary http://198.51.100.1:8080 ) </dev/null
  echo "rc=$?"; stand "Ende Fall $ch"
  # Zweiter Lauf wie nach exec: aus dem neuen current
  ( SCRIPT_DIR=/opt/lancache-ng/current; load_script_dir_sot; LANCACHE_IMAGE_CHANNEL=$ch cmd_secondary --rotate --name s1 --token falsch --primary http://198.51.100.1:8080 --listen-ip 192.0.2.10 ) </dev/null
  echo "rc nach exec-Lauf=$?"; stand "nach exec-Lauf $ch"
done
