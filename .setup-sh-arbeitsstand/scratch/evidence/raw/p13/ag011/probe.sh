# probe.sh <setup.sh>: einzelne Funktionen mit Ersatz für Docker, Sperrhalter und Eingabe
f=$1; hol() { for n; do eval "$(sed -n "/^$n()/,/^[})]/p" "$f")"; done; }
die() { echo "DIE: $*"; exit 1; }; print_ok() { echo "OK: $*"; }; print_error() { echo "ERR: $*"; }; print_skip() { echo "SKIP: $*"; }
echo "== Tiefe"; PROD_STACK_REL=deploy/prod; hol deploy_prod_repo_root; mkdir -p /r/nightly/deploy/prod; ln -s nightly /r/current
for d in /r/nightly/deploy/prod /r/current/deploy/prod /opt/x /r/nightly/deploy/prod/ /fehlt/deploy/prod; do deploy_prod_repo_root $d; done
echo "== Sperre"; OPERATION_LOCK_STARTS="; units may start the stack"; hol hold_operation_lock hold_operation_lock_for_start; sleep() { :; }
try_operation_lock() { n=$((n+1)); OPERATION_LOCK_HOLDER=$H; (( n > frei )); }
for H in "converge-tick (pid 1)" "compose (pid 2)" "update (pid 3)" "update (pid 3)$OPERATION_LOCK_STARTS" "compose (pid 4)$OPERATION_LOCK_STARTS" ""; do for frei in 0 2; do
 for k in "hold_operation_lock update" hold_operation_lock_for_start; do n=0; echo "[$H|$frei|$k]"; ( n=0; $k; echo "rc=$? versuche=$n" ); done; done; done
echo "== Container"; hol container_compose_dirs containers_of_dir stack_container_ids service_container_id old_secondary_ran remove_containers_of_dir
docker() { echo "docker $*" >&2; case "$*" in *status=running*) printf "$RUN";; "ps "*) printf "$ALLE";; esac; return ${DRC:-0}; }
stack_compose() { shift 2; echo "compose $(printf '%s\n' "$@" | sed 's/^-a$/--all/' | sort | tr '\n' ' ')" >&2; echo id1; return ${CRC:-0}; }
_UPDATE_STACK_DIR=/s _UPDATE_ENV_FILE=/s/.env
for v in "|" "a|/x\n|a|/x\n" "|b|/x\n"; do RUN=${v%%|*}; ALLE=${v#*|}; [ "$v" = "|" ] && ALLE=""; ( old_secondary_ran /x; echo "ran rc=$?" ) 2>&1; ( remove_containers_of_dir /x; echo "rm rc=$?" ) 2>&1; done
( x=$(service_container_id ui); echo "$? $x" ) 2>&1; ( CRC=1; x=$(service_container_id ui); echo "$? $x" ) 2>&1 | sed 's/^.*Failed.*$/FEHLERTEXT/;s/id1//' | tr -s ' \n' ' '; echo
