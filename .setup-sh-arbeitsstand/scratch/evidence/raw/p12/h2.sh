#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; DEFAULT_INSTALL_DIR=/d; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }

echo "== H6 Signal im Rückweg"; lib <<'X'
cat > /t/s.sh <<'Y'
. /t/repo/lib.sh
h() { sleep 1.5; echo "Rueckweg fertig"; return $1; }
on_exit h; work_path F /t/arbeit.XXXX; exit 4
Y
for sig in TERM INT; do bash /t/s.sh & p=$!; sleep 0.8; kill -$sig $p; wait $p; echo "$sig rc $?"; ls /t | grep arbeit; rm -f /t/arbeit*; done; bash /t/s.sh; echo "ohne Signal rc $?"; ls /t | grep arbeit
X
echo "== H12 Meldung und Vorlage"; lib <<'X'
mkdir /t/ee; keep_convergence_paused() { :; }; mv() { [[ "$*" != */over* ]] || return 1; command mv "$@"; }; export -f mv 2>/dev/null; SETTINGS_FILE=/t/ee/.env SETTINGS_COPY=/t/ee/kopie SETTINGS_OVERRIDE_COPY=/t/ee/over SETTINGS_COMPLETE=0; touch /t/ee/over; mkdir -p /t/ee/.env.local/x; echo a > /t/ee/kopie; settings_exit 1; echo "rc $?"
mkdir -p /t/g/deploy/prod /t/z; cd /t/g; echo A=1 > deploy/prod/.env; git init -q .; git config user.email a@b; git config user.name a; git add -f .; git commit -qm a; git_tracks_env() { :; }
for i in "A=1" "A=2"; do echo $i > /t/z/.env; echo B=1 > /t/z/.env.local; ( keep_tracked_env /t/z /t/g/deploy/prod ); echo "$i rc $? $(ls -A /t/z | tr '\n' ' ')"; done
git() { return 128; }; echo A=1 > /t/z/.env; ( keep_tracked_env /t/z /t/g/deploy/prod ); echo "git kaputt rc $?"
X
