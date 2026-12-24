#!/bin/bash
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }
echo "== C5 apt Compose"
lib <<'X'
apt-get() { :; }; apt_install() { echo "apt_install $*"; }; ensure_apt_docker_client() { echo client; }; install_docker_apt_repo() { echo repo; REPO=1; }
for fall in plugin legacy2 legacy1 nichts; do for part in all compose buildx; do echo "-- $fall $part"; ( REPO=0
apt_package_available() { case $fall:$1 in plugin:docker-compose-plugin|legacy2:docker-compose|legacy1:docker-compose|*:docker-buildx) return 0;; legacy1:docker-compose-plugin) [[ $REPO = 1 ]];; *) return 1;; esac; }
apt_package_candidate_version() { [[ $fall = legacy1 ]] && echo 1.29.2-1 || echo 2.26.1-4; }
install_docker_apt $part ); echo "   rc $?"; done; done
X
echo "== C6 rpm"
lib <<'X'
rpm_installed_package_list() { printf 'x-%s\n' "$@"; }
for o in fedora rhel rocky; do os_release_field() { echo $o; }; echo "-- $o"; rpm_conflicting_docker_packages | tr '\n' ' '; echo; done
X
echo "== C7"
lib <<'X'
for c in bash gibtsnicht print_ok; do command_available $c; echo "$c $?"; done; require_root update; echo root $?
X
chmod 755 $T $T/repo; chmod -R a+rX $T; setpriv --reuid 65534 --clear-groups bash -c ". $T/repo/lib.sh; require_root update" 2>&1 | sed 's/\x1b\[[0-9;]*m//g'
echo "== C9 C10 C11 C12"
lib <<'X'
for b in main current_dev nightly gibts refs "" "a b"; do is_channel_branch "$b"; echo "branch [$b] $?"; done; is_channel_branch current_dev current_dev; echo $?
for n in ab "a.b" "" "$(printf 'a%.0s' {1..70})"; do is_secondary_name "$n"; echo "name ${#n} $?"; done; secondary_name_rule
for v in ghcr.io localhost:5000 "a b" -x; do ( LANCACHE_IMAGE_REGISTRY=$v resolve_lancache_image_registry ); echo $?; done
for v in a/b a//b "" "x y"; do ( LANCACHE_IMAGE_PREFIX=$v resolve_lancache_image_prefix ); echo $?; done
for zeile in "" "LANCACHE_IMAGE_TAG=v1.2.3" "LANCACHE_IMAGE_TAG=latest" "LANCACHE_IMAGE_TAG=quatsch" "LANCACHE_IMAGE_CHANNEL=nightly" $'LANCACHE_IMAGE_CHANNEL=nightly\nLANCACHE_IMAGE_TAG=v1.2.3' "LANCACHE_IMAGE_CHANNEL=xx" "LANCACHE_IMAGE_TAG=sha-$(printf 'a%.0s' {1..40})"; do for e in "" nightly v9.9.9; do printf '%s\n' "$zeile" > /t/x.env; echo "-- [$zeile] env=$e"; ( unset LANCACHE_IMAGE_TAG; [[ -z $e ]] || export LANCACHE_IMAGE_TAG=$e; resolve_lancache_image_tag /t/x.env ); echo "$?"; done; done
X
echo "== B2 Digest"
lib <<'X'
D=sha256:$(printf 'a%.0s' {1..64}); vars=$'V1 dns\nV2 ui'
for fall in gut text fehlt netz krumm; do for ch in latest nightly; do echo "-- $fall $ch"; ( docker() { case $fall in gut) echo $D;; text) printf 'Name: x\nMediaType: y\nDigest:    %s\n' $D;; fehlt) echo "ERROR: x: not found" >&2; return 1;; netz) echo "ERROR: timeout" >&2; return 1;; krumm) echo quatsch;; esac; }; lancache_channel_ref_pass ghcr.io w/l $ch "$vars" ); echo "$?"; done; done
X
echo "== C14 Containerzustand"
lib <<'X'
service_container_id() { echo c1; }
for h in "" healthy unhealthy starting none; do for st in running created restarting dead exited paused; do for p in no always on-failure ""; do for x in 0 1; do
docker() { local f="$3" o="$3"; if [[ $h ]]; then o="${o//'{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}'/$h}"; o="${o//'{{if .State.Health}}{{.State.Health.Status}}{{end}}'/$h}"; else o="${o//'{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}'/-}"; o="${o//'{{if .State.Health}}{{.State.Health.Status}}{{end}}'/}"; fi; o="${o//'{{.State.Status}}'/$st}"; o="${o//'{{.State.ExitCode}}'/$x}"; o="${o//'{{.HostConfig.RestartPolicy.Name}}'/$p}"; printf '%s\n' "$o"; }
echo "[$h] $st [$p] $x -> $(service_container_state s)"; done; done; done; done
docker() { return 3; }; service_container_state s | tail -1
X
echo "== B1 C16 Snapshots"
lib <<'X'
require_stack_env_file() { echo /t/x.env; }; install_missing_tools() { :; }; ui_container_exec() { shift 2; case "$*" in *"snapshot list") echo "$L";; *zone-snapshots) echo "$Z";; *restore*) echo '{"answer":{"report":["a","b"],"ok":true}}';; *rollback*) echo '{"restored":1}';; esac; }
L='{"answer":{"snapshots":[{"id":"n3","created_unix":300},{"id":"n2","created_unix":200},{"id":"n1","created_unix":"kaputt"}]}}'; Z='{"zones":{"lan.":[{"id":7,"created_unix":700},{"id":5,"created_unix":500}],"leer.":[]}}'
for i in "" n1 gibtsnicht; do echo "-- stack [$i]"; ( reset_stack_to_last_known_good_config /x "$i" 1 ); echo $?; done; ( L='{"answer":{"snapshots":[]}}'; reset_stack_to_last_known_good_config /x "" 1 ); echo $?; ( L='{}'; reset_stack_to_last_known_good_config /x "" 1 ); echo $?
for a in "|" "lan|" "lan|5" "lan|9" "leer|" "weg|"; do echo "-- dns [$a]"; ( reset_dns_to_last_known_good_config dns /x "${a%|*}" "${a#*|}" 1 ); echo $?; done
mkdir -p /t/kea; printf 'KEA_CTRL_TOKEN=t\n' > /t/x.env; kea_snapshot_host_dir() { echo /t/kea; }; prod_state_dir_for_key() { echo /t/k; }; install_state_root() { echo /t; }; kea_dhcp4_command() { echo "kea $4 ${5:-}"; }
for i in "" ; do ( reset_kea_to_last_known_good_config /x "$i" 1 ); echo $?; done
for s in 1700000000000000001 1700000500000000001 1600000000000000009; do mkdir -p /t/kea/$s; echo "{\"Dhcp4\":{\"s\":$s}}" > /t/kea/$s/dhcp4.json; done
for i in "" 1700000000000000001 77; do echo "-- kea [$i]"; ( reset_kea_to_last_known_good_config /x "$i" 1 ); echo $?; done
X
echo "== B4 Pfade"
lib <<'X'
mkdir -p /t/q /t/s/deploy/prod; printf 'LISTEN_IP=1\n' > /t/q/.env; printf 'DNS_REPLICATION_ROLE=secondary\n' > /t/s/deploy/prod/.env
for d in deploy/prod deploy/prod/ /a/deploy/prod /a/xdeploy/prod /a/deploy/prod/x /t/q /t/s/deploy/prod "" . /; do for r in prod secondary quickstart; do install_dir_is $r "$d"; printf '%s %s %s; ' "$d" $r $?; done; ( secondary_name_of "$d" ); printf '%s\n' "$?"; (install_state_root "$d" /t/leer.env); done 2>&1
X
echo "== C4 C15 C17"
lib <<'X'
cd /t; git init -q r; cd r; mkdir -p deploy/prod; echo a > deploy/prod/docker-compose.yml; git add -A; git -c user.name=a -c user.email=a@a commit -qm x; git update-ref refs/remotes/origin/x HEAD; for f in .env .env.local docker-compose.override.yml docker-compose.override.yaml .env.lock; do echo 1 > deploy/prod/$f; done; mkdir data; echo d > data/d; link_top_setup_sh() { :; }
remove_root_checkout /t/r; find /t/r | sort
X
