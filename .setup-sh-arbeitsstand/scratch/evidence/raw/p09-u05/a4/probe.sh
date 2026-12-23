#!/bin/bash
# A-4/A-6: Quelle, Ref, Kanal und Tag; /v/setup.sh = Fassung unter Test
set -uo pipefail
G() { /usr/bin/git -c user.name=p -c user.email=p@p "$@" ; }
export GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z
mkdir -p /w/o && cd /w/o && G init -q -b master .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/j31/bm.yml .github/yaml/build-manifest.yml; cp /v/setup.sh .; chmod 755 setup.sh; cp /p/j31/prod-compose.yml deploy/prod/docker-compose.yml
echo 'setup.sh export-subst' > .gitattributes; printf 'deploy/prod/.env\n' > .gitignore; echo 1 > services/dns/cdn-domains.txt
G add -A; G commit -qm m1; G tag v9.9.9; G checkout -q -b current_dev; echo 2 > services/dns/cdn-domains.txt; G commit -qam d1
G checkout -q -b feature; echo f > f; G add f; G commit -qm f1; G checkout -q current_dev; echo 3 > services/dns/cdn-domains.txt; G commit -qam d2; G checkout -q master
G config --system --add safe.directory '*'
mkdir -p /etc/docker && echo '{"userland-proxy": false}' > /etc/docker/daemon.json
export PATH=/p/a4/shim:$PATH PROBE_REPO_URL=/w/o LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng LANCACHE_CHANNEL_CONFIRMED=1
ln -s /w/o /w/o.git
ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0
L=/opt/lancache-ng
fresh() { rm -rf "$L" /w/src /w/rev; mkdir -p "$L"; [[ -z "${1:-}" ]] || { G clone -q -b "$1" /w/o /w/src; }; }
own() { echo L > /w/src/local.txt; G -C /w/src add local.txt; G -C /w/src commit -qm L; }
sub() { sed "s/$(G -C /w/o rev-parse master)/<m1>/g; s/$(G -C /w/o rev-parse current_dev)/<d2>/g; s/$(G -C /w/o rev-parse current_dev~1)/<d1>/g; s/$(G -C /w/o rev-parse feature)/<f1>/g"; }
run() { # $1 Name, $2 Env, Rest Befehl
  local name="$1" env="$2"; shift 2; : > /w/git.log
  local b; b=$( [[ -d /w/src/.git ]] && { G -C /w/src rev-parse HEAD; G -C /w/src status --porcelain; } | sha256sum)
  (for i in $(seq 1 14); do sleep 0.4; printf '\n'; done) | timeout 40 script -qfec "env $env $*" /w/ts > /dev/null 2>&1; local rc=$?
  echo "=== $name"
  sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -E '✗|⚠|Code of channel|Continuing|is at |Existing install|Installing into' | cut -c1-330 | head -9 | sub
  echo "  current=$(readlink $L/current 2>/dev/null) stand=$(G -C $L/current log -1 --format=%s 2>/dev/null) origin=$(G -C $L/current remote get-url origin 2>/dev/null) ordner=$(ls $L 2>/dev/null | tr '\n' ' ')"
  echo "  git: $(sort /w/git.log | uniq -c | sub | tr -s ' ' | tr '\n' ';' | cut -c1-420)"
  [[ ! -d /w/src/.git ]] || [[ "$b" = "$( { G -C /w/src rev-parse HEAD; G -C /w/src status --porcelain; } | sha256sum)" ]] && echo "  Quelle unverändert" || echo "  QUELLE GEÄNDERT"
}
S="bash /w/src/setup.sh"
fresh current_dev; own; run "a1 Checkout current_dev mit eigenem Commit, nightly" "A=1" "$S install nightly"
run "a2 derselbe Aufruf noch einmal" "A=1" "$S install nightly"
echo M > /w/src/local.txt; G -C /w/src commit -qam L2; run "a3 Quelle ist weiter als der Zielordner" "A=1" "$S install nightly"
fresh master; run "a4 Checkout master, latest" "A=1" "$S install latest"
fresh feature; run "a5 Zweig feature, nightly" "A=1" "$S install nightly"
fresh master; run "a6 Checkout master, nightly" "A=1" "$S install nightly"
fresh current_dev; echo x >> /w/src/services/dns/cdn-domains.txt; run "a7 nicht committete Änderung" "A=1" "$S install nightly"
fresh; mkdir /w/src; G -C /w/o archive v9.9.9 | tar x -C /w/src; run "a8 Archiv v9.9.9, Tag gleich" "LANCACHE_IMAGE_TAG=v9.9.9" "$S install latest"
fresh; mkdir /w/src; G -C /w/o archive v9.9.9 | tar x -C /w/src; run "a9 Archiv v9.9.9 ohne Tag" "A=1" "$S install latest"
fresh current_dev; own; run "a10 Pipe, Arbeitsverzeichnis ist ein Checkout" "A=1" "sh -c 'cd /w/src && cat setup.sh | bash -s -- install nightly'"
fresh feature; echo 'IP_HTTP=192.0.2.20' > /w/src/deploy/prod/.env; run "a11 bestehende Installation im Checkout feature" "A=1" "$S install nightly"
fresh master; run "a12 Tag passt zum Checkout" "LANCACHE_IMAGE_TAG=sha-$(G -C /w/o rev-parse master)" "$S install latest"
fresh master; run "a13 Tag passt nicht zum Checkout" "LANCACHE_IMAGE_TAG=sha-$(G -C /w/o rev-parse feature)" "$S install latest"
fresh current_dev; G -C /w/o rev-parse feature > /w/rev; run "a14 Images aus Commit, den der Checkout nicht hat" "A=1" "$S install nightly"
fresh feature; G -C /w/o rev-parse current_dev~1 > /w/rev; run "a15 Images aus Vorfahren des Checkouts" "A=1" "$S install nightly"
P="sh -c 'mkdir -p /w/leer && cd /w/leer && cat /v/setup.sh | bash -s -- install"
mkdir -p /w/leer/.github/yaml; cp /p/j31/bm.yml /w/leer/.github/yaml/build-manifest.yml
fresh; run "b1 Kanal latest, Tag nightly" "LANCACHE_IMAGE_TAG=nightly" "$P latest'"
fresh; run "b2 Ref master, Kanal nightly" "LANCACHE_SETUP_GIT_REF=master" "$P nightly'"
fresh; run "b3 Ref feature, Tag sha" "LANCACHE_SETUP_GIT_REF=feature LANCACHE_IMAGE_TAG=sha-$(G -C /w/o rev-parse master)" "$P nightly'"
fresh; run "b4 Ref feature, Kanal nightly" "LANCACHE_SETUP_GIT_REF=feature" "$P nightly'"
fresh; G -C /w/o rev-parse current_dev > /w/rev; run "b5 Ref feature, Images neuer als feature" "LANCACHE_SETUP_GIT_REF=feature" "$P nightly'"
fresh; run "b6 ohne Ref, Kanal nightly" "A=1" "$P nightly'"
fresh; run "b7 Tag sha-abc bei install" "LANCACHE_IMAGE_TAG=sha-abc" "$P nightly'"
fresh; G clone -q -b current_dev /w/o $L/nightly; ln -s nightly $L/current; printf 'DNS_REPLICATION_ROLE=primary\nCOMPOSE_PROFILES=primary\nLANCACHE_IMAGE_CHANNEL=nightly\nIP_HTTP=192.0.2.20\n' > $L/nightly/deploy/prod/.env
run "b8 update, Tag latest gegen Kanal nightly" "LANCACHE_IMAGE_TAG=latest" "bash $L/current/setup.sh update"
run "b9 update, Kanalwechsel latest mit Tag sha-abc" "LANCACHE_IMAGE_CHANNEL=latest LANCACHE_IMAGE_TAG=sha-abc" "bash $L/current/setup.sh update"
