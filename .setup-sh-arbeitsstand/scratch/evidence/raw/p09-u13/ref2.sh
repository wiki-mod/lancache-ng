f(){ sed -n "/^$1() {/,/^}/p" /w/$v.sh; }
cd /tmp; g(){ command git -C "$1" -c user.name=a -c user.email=a@b "${@:2}"; }
git init -q -b main o; g o commit -q --allow-empty -m alt; g o tag t1; git clone -q o r 2>/dev/null; ALT=$(g r rev-parse HEAD); g o commit -q --allow-empty -m neu; NEU=$(g o rev-parse HEAD); g o commit -q --allow-empty -m weg; WEG=$(g o rev-parse HEAD); g o branch extra "$NEU"; g o reset -q --hard "$NEU"; g o config uploadpack.allowAnySHA1InWant true
for v in n10 n11; do for k in "main ok" "main fehler" "t1 ok" "extra ok" "$WEG ok" "gibtsnicht ok"; do set -- $k
( die(){ echo "DIE ${*:0:90}" >&2; exit 1; }; channel_follows_images(){ return 1; }; for x in yes_no_or_die git_ref_exists channel_ref_commit; do eval "$(f $x)"; done
[[ $2 = ok ]] || git(){ [[ "$*" != *"--quiet refs/remotes/origin/main^{commit}"* ]] || return 128; command git "$@"; }
c=$(channel_ref_commit r "$1" 2>/tmp/err); rc=$?; n="$c"; [[ $c = "$ALT" ]] && n=ALT; [[ $c = "$NEU" ]] && n=NEU; [[ $c = "$WEG" ]] && n=WEG; echo "$v ${1:0:12} $2: rc=$rc [$n] $(grep DIE /tmp/err)" ); g r update-ref -d FETCH_HEAD 2>/dev/null; done; done
# mehrere Ordner, Docker stumm
for v in n10 n11; do ( die(){ echo "DIE $*"; exit 1; }; for x in own_secondary_dir _docker_info_round; do eval "$(f $x)"; done; PROD_COMPOSE=/a/x; host_stack_dirs(){ echo /b; }; channel_active_stack(){ echo /nix; }; install_dir_is(){ return 0; }; secondary_name_of(){ echo zwei; }; command_available(){ true; }; docker(){ echo "Cannot connect"; return 1; }; own_secondary_dir zwei; echo "$v rc=$?" ); done
# grep: ja, nein, Fehler; Images-JSON
v=n11; ( die(){ echo "DIE $*"; exit 1; }; for x in yes_no_or_die setup_sh_defines; do eval "$(f $x)"; done; (setup_sh_defines /w/n11.sh cmd_compose; echo ja $?); (setup_sh_defines /w/n11.sh gibtsnicht; echo nein $?); (setup_sh_defines /nix x; echo nie) )
( die(){ echo "DIE $*" >&2; exit 1; }; print_warn(){ echo "WARN $*"; }; eval "$(f channel_images_commit)"; channel_pin_rows(){ echo x=img; }; git(){ return 0; }; docker(){ echo "$J"; }
for J in 'Name: img' null '{"config":{"Labels":{"org.opencontainers.image.revision":"abc"}}}' '{kaputt'; do echo "[$J] -> $(channel_images_commit r c n 2>&1 | tail -1)"; done )
