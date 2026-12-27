for v in alt neu; do for f in none env local both; do for t in nogit git; do
d=/w/$v-$f-$t/deploy/prod; mkdir -p $d; r=/w/$v-$f-$t
[ $t = git ] && { git -C $r init -q; echo T=1 > $d/.env; git -C $r add -A; git -C $r -c user.name=x -c user.email=x@x commit -qm x; rm $d/.env; }
case $f in env|both) echo A=1 > $d/.env;; esac; case $f in local|both) echo B=1 > $d/.env.local;; esac
x=$(sed -n '/^runtime_env_file_for_install_dir() {/,/^}/p;/^rename_lone_env_local() {/,/^}/p;/^_rename_lone_env_local_locked() {/,/^}/p;/^is_lone_env_local() {/,/^}/p;/^git_tracks_env() {/,/^}/p;/^stack_settings_dir() {/,/^}/p' /l/$v.sh)
o=$(bash -c "$x"'
PROD_STACK_REL=deploy/prod; secondary_settings_dir(){ echo /nix; }; with_env_lock(){ shift; "$@"; }; print_warn(){ echo "W $*"; }; die(){ echo "DIE $*"; exit 1; }
runtime_env_file_for_install_dir "$1"; echo rc=$?; rename_lone_env_local "$1"; echo rc=$?; ls -A "$1"; cat "$1"/.env* 2>/dev/null' _ $d 2>&1 | sed "s/$v-//g")
echo "$f/$t: $o"; done; done > /tmp/$v; done; diff /tmp/alt /tmp/neu && echo "8 Fälle gleich"; cat /tmp/neu
