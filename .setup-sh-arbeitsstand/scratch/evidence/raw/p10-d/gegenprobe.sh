#!/bin/bash
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod $T/bin; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 100 bash -c ". $T/repo/lib.sh; SCRIPT_DIR=$T/repo; DEFAULT_INSTALL_DIR=/d; load_script_dir_sot; . $T/run.sh" < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g;s/^/   /'; echo "   rc=${PIPESTATUS[0]}" ); }
echo "== G1 G2"; lib <<'X'
mkdir -p /t/old/deploy/prod; printf '#!/bin/bash\ncmd_compose() { :; }\necho "KIND args=$* erbt=[${STACK_SETUP_SH:-}]"\nexit 4\n' > /t/old/setup.sh; touch /t/old/deploy/prod/docker-compose.yml /t/old/deploy/prod/.env; move_ran=1
old_secondary_act start /t/old/deploy/prod; echo "rc $?"
rm /t/old/setup.sh; old_secondary_act start /t/old/deploy/prod || echo "Handanweisung erreicht (rc $?)"
X
echo "== G3"; lib <<'X'
mkdir -p "/t/a&b/deploy/prod"; cd "/t/a&b/deploy/prod"; touch docker-compose.yml .env docker-compose.override.yml; physical_dir() { echo "$1"; }; sot_compose_env() { echo A=1; }; compose_profiles_for() { echo primary; }
env() { printf '%s\n' "$*" | grep -o '\-f [^ ]*'; }; stack_compose "/t/a&b/deploy/prod" "/t/a&b/deploy/prod/.env" ps
X
echo "== G4"; lib <<'X'
F=0; tool_usable() { [[ $1 != flock || -e /t/da ]]; }; host_package_manager() { echo apk; }; package_name_for_tool() { echo flock; }; apk() { echo "apk $*"; touch /t/da; }
mkdir -p /t/l; echo A=1 > /t/l/.env.local; rm -f /t/da; x=$(rename_lone_env_local /t/l && echo /t/l/.env) 2>/dev/null; echo "Pfad=[$x]"; ls -A /t/l
X
echo "== G5"; lib <<'X'
DEFAULT_INSTALL_DIR=/t/wurzel; git config --global user.email a@b; git config --global user.name a; print_ok() { echo "OK $*"; }; link_top_setup_sh() { :; }
for fall in fehlt gleich anders ohne; do rm -rf /t/wurzel; mkdir -p /t/wurzel/deploy/prod /t/wurzel/latest/deploy/prod; cd /t/wurzel; echo c > deploy/prod/docker-compose.yml; echo x > setup.sh; git init -q -b m .; git add setup.sh deploy; git commit -qm a; git branch -r > /dev/null; git update-ref refs/remotes/origin/m HEAD; echo E=1 > deploy/prod/.env; touch deploy/prod/.env.lock latest/deploy/prod/.env
[[ $fall = ohne ]] || echo o > deploy/prod/docker-compose.override.yml; case $fall in gleich) echo o > latest/deploy/prod/docker-compose.override.yml;; anders) echo p > latest/deploy/prod/docker-compose.override.yml;; esac
echo "-- $fall"; ( remove_root_checkout /t/wurzel /t/wurzel/latest/deploy/prod ); echo "rc $?"; find /t/wurzel -type f -not -path '*/.git/*' | sort; ls -d /t/wurzel/.git 2>&1 | head -1; done
X
echo "== G5b"; lib <<'X'
mkdir -p /t/n; cd /t/n; touch .env .env.local .env.lock docker-compose.override.yml docker-compose.override.yaml bleibt; if declare -F remove_stack_settings > /dev/null; then remove_stack_settings /t/n; echo $?; ls -A /t/n; fi
X
