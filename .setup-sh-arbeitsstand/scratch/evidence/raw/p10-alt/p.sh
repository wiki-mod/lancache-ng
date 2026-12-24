#!/bin/bash
# $1 = alt|neu
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/bin; cp /w/.github/yaml/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; chmod 755 $T/repo/setup.sh
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
cl() { sed 's/\x1b\[[0-9;]*m//g' | sed 's/^/   /' | cut -c1-230; }
lib() { ( cd $T/repo; cat > $T/run.sh; timeout 60 setsid bash -c ". $T/repo/lib.sh; setup_command=probe; . $T/run.sh" < /dev/null 2>&1 | cl; echo "   rc=${PIPESTATUS[0]}" ); }
echo "== A1 erster Teil scheitert, compose gelingt"
lib <<'X'
try_operation_lock() { :; }; resolve_stack_dir() { echo /x; }; runtime_env_file_for_install_dir() { echo /x/.env; }
cmd_converge_reconcile() { exit 7; }; cmd_compose() { echo compose laeuft; }; STACK_STOPPED_BY_DOCKER=/nix
cmd_converge_tick /x; echo "Rueckgabe $?"
X
echo "== A3 Abbruch mitten in update-ip (TERM / die)"
for art in 'kill -TERM $$; sleep 1' 'die "kaputt"'; do echo "  -- $art"; printf 'IP_HTTP=192.0.2.1\nB=2\n' > $T/e.env
lib <<X
hold_operation_lock() { :; }; pause_convergence() { :; }; resume_convergence() { echo resume; }; install_health_gate_tools() { :; }; capture_stack_health_baseline() { :; }; prod_env_default() { echo 5; }
apply_stack_update_ordered() { $art; }
apply_env_change_gated snap /x $T/e.env address "" IP_HTTP=192.0.2.99
X
tr '\n' ' ' < $T/e.env | sed 's/^/   Datei: /'; echo; done
echo "== A4 compose config scheitert einmal in einer Runde"
rm -f $T/einmal
lib <<X
prod_env_default() { case \$1 in PROXY_SERVICE) echo proxy;; DNS_SERVICE) echo dns;; *) echo 80;; esac; }; wanted_stack_services() { local -n w=\$1; w=(proxy); }
service_container_state() { echo healthy; }; _verify_healthz_endpoint() { :; }
service_published_ips() { [[ -f $T/einmal ]] || { touch $T/einmal; echo "docker: kurz weg" >&2; return 1; }; echo 192.0.2.1; }
declare -A _UPDATE_HEALTH_BASELINE=(); services=(proxy); start=0; poll_until 9 1 _stack_health_round; echo "Warten endet mit \$?"
X
echo "== A6 Texte"
lib <<'X'
host_ipv4_addresses() { echo "192.0.2.5 24 eth0"; }; terminal_available() { :; }; lan_ip_state_into() { :; }
ensure_host_ipv4 192.0.2.77 192.0.2.78 2>&1 | head -4
X
echo "== A7 install ohne Terminal"
for c in docker git apt-get apk curl; do printf '#!/bin/sh\necho "%s $*" >> /t/log\nexit 1\n' $c > $T/bin/$c; chmod 755 $T/bin/$c; done; : > $T/log
( cd $T; PATH=$T/bin:$PATH timeout 60 setsid $T/repo/setup.sh install < /dev/null 2>&1 | cl | tail -3 ); echo "   Aufrufe vor dem Abbruch: $(wc -l < $T/log)"; head -4 $T/log | sed 's/^/     /'
( cd $T; timeout 100 setsid $T/repo/setup.sh list-prompts < /dev/null 2>&1 | wc -l | sed 's/^/   list-prompts Zeilen: /' )
echo "== A2 neuer Code bricht vor der Uebernahme ab"
( cd $T; LANCACHE_OPERATION_LOCK_FD= LANCACHE_UPDATE_RESUMED=1 CONVERGENCE_TIMER_WAS_ACTIVE=1 CONVERGENCE_TIMER_WAS_ENABLED=1 timeout 60 setsid $T/repo/setup.sh update /gibtsnicht < /dev/null 2>&1 | cl | tail -4 )
echo "== BF-032 voller Datentraeger"
mkdir -p $T/klein; mount -t tmpfs -o size=8k tmpfs $T/klein && { printf 'A=1\n' > $T/klein/.env; head -c 4090 /dev/zero | tr '\0' x > $T/klein/f; { printf '#'; head -c 4080 /dev/zero | tr '\0' k; printf '\nA=1\n'; } > $T/klein/.env
cp $T/klein/.env $T/vorher; lib <<X
_env_keys() { :; }; append_env_line_locked $T/klein/.env LANCACHE_NEU $(head -c 200 /dev/zero | tr '\0' v)
X
cmp $T/vorher $T/klein/.env && echo "   .env unveraendert"; ls -A $T/klein | tr '\n' ' '; echo; umount $T/klein; }
printf 'A=1' > $T/n.env; chmod 640 $T/n.env; lib <<X
append_env_line_locked $T/n.env B 2; append_env_line_locked $T/neu.env C 3
X
tr '\n' '|' < $T/n.env; tr '\n' '|' < $T/neu.env; stat -c ' %a' $T/n.env $T/neu.env | tr '\n' ' '; echo
[[ $1 = alt ]] || { echo "== A5 keep_tracked_env"
g() { git -c user.name=a -c user.email=a@a "$@"; }
for f in nur beide-gleich beide-anders ungetrackt; do rm -rf $T/z $T/a; mkdir -p $T/z/deploy/prod $T/a; git init -q $T/z; echo V=vorlage > $T/z/deploy/prod/.env; [[ $f = ungetrackt ]] || { g -C $T/z add -A; g -C $T/z commit -qm x; }; [[ $f != ungetrackt ]] || g -C $T/z commit -q --allow-empty -m x
case $f in nur|ungetrackt) echo V=sicherung > $T/a/.env;; beide-gleich) echo V=vorlage > $T/a/.env; echo V=lokal > $T/a/.env.local;; *) echo V=eigen > $T/a/.env; echo V=lokal > $T/a/.env.local;; esac
echo " -- $f"; lib <<X
PROD_STACK_REL=deploy/prod; keep_tracked_env $T/a $T/z/deploy/prod
X
(cd $T/a; grep -H . .env .env.local 2>/dev/null | tr '\n' ' '); echo; done; }
echo "== J-08 curl | bash mit Ref"
cat > $T/bin/curl <<'X'
#!/bin/bash
u="${!#}"; echo "curl $u" >> /t/log
case $u in */vREF/setup.sh) printf '#!/usr/bin/env bash\necho "SKRIPT DER REF: $* quelle=[${BASH_SOURCE[0]}]"; read -t 1 z && echo "STDIN-REST: $z" || echo "stdin leer"\n';; */vWEG/*) exit 22;; *) cat /t/repo/.github/yaml/build-manifest.yml;; esac
X
mkdir -p $T/leer; for r in vREF vWEG ""; do : > $T/log; echo " -- Ref '$r'"; ( cd $T/leer; cat $V | LANCACHE_SETUP_GIT_REF=$r PATH=$T/bin:$PATH timeout 60 setsid bash -s -- update --help 2>&1 | cl | head -4 ); sed 's/^/     /' $T/log | cut -c1-120; done
echo " -- bash <(curl), Schleifenschutz"; : > $T/log; ( cd $T/leer; LANCACHE_SETUP_REF_RUNS=vREF LANCACHE_SETUP_GIT_REF=vREF PATH=$T/bin:$PATH timeout 60 bash <(cat $V) update --help 2>&1 | cl | head -2 ); sed 's/^/     /' $T/log | cut -c1-120
