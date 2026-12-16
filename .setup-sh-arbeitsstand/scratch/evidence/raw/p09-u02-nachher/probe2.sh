#!/bin/bash
# U-02 Nachproben: ?-Interpolation (Advisor 1), J-32-Sperre; $1 = setup.sh
set -uo pipefail
S="$1"; R=/w/src
mkdir -p "$R/.github/yaml" "$R/deploy/prod"
cp /p/sot.yml "$R/.github/yaml/build-manifest.yml"
cp /p/prod-compose.yml "$R/deploy/prod/docker-compose.yml"
n=$(grep -n '^ensure_default_install_dir$' "$S" | head -1 | cut -d: -f1)
head -n "$n" "$S" > "$R/lib.sh"
cd "$R" || exit 1
L() { bash -c 'source /w/src/lib.sh; set +e; "$@"' _ "$@"; }
LS() { bash -c "source /w/src/lib.sh; set +e; $1"; }
E=/w/t; mkdir -p "$E"
echo "=== Q1 ?-Interpolation in Einzelparses"
printf 'A=1\n' > $E/q.env; printf 'B=${A:?}\n' > $E/q.env.local
L die_if_env_local_sets C $E/q.env; echo "  die_if_env_local_sets C rc=$?"
L set_env_assignment C '${A:?x}/y' $E/q.env; echo "  set_env_assignment rc=$?"
printf 'D=${UNSET_X:?}\n' > $E/q2.env
L set_env_key E 1 $E/q2.env; echo "  set_env_key neben D=\${UNSET_X:?} rc=$?"
echo "  q.env:"; sed 's/^/    /' $E/q.env; echo "  q2.env:"; sed 's/^/    /' $E/q2.env
LS 'v=$(get_env_var B /w/t/q.env); echo "  get_env_var B (mit .local) = [$v] rc=$?"'
echo "=== J32a gleichzeitig: update hält, backup kommt"
LS 'hold_operation_lock update; touch /w/t/held; sleep 4' & a=$!
while [[ ! -e $E/held ]]; do sleep 0.1; done
L hold_operation_lock backup; echo "  zweiter rc=$?"
wait $a
echo "=== J32c nach Ende frei"
exec 9>>/run/lancache-ng/operation.lock; flock -n 9 && echo "  frei" || echo "  BELEGT"; exec 9>&-
echo "=== J32b verschachtelt im Halter"
LS 'hold_operation_lock update; ( hold_operation_lock backup && echo "  Subshell ok" ); bash -c "source /w/src/lib.sh; hold_operation_lock backup && echo \"  Kindprozess ok\""'
echo "=== J32d exec-Übergabe"
LS 'hold_operation_lock update; exec bash -c "source /w/src/lib.sh; ls -l /proc/self/fd/\$LANCACHE_OPERATION_LOCK_FD | sed \"s/.*-> /  fd zeigt auf /\"; hold_operation_lock update && echo \"  nach exec ok\""'
echo "=== J32e überlebendes Kind ohne/mit run_without_operation_lock"
LS 'hold_operation_lock update; bash -c "setsid sleep 3 >/dev/null 2>&1 < /dev/null &"'
exec 9>>/run/lancache-ng/operation.lock; flock -n 9 && echo "  ohne: frei" || echo "  ohne: BELEGT (Kind erbt)"; exec 9>&-
sleep 3.5
LS 'hold_operation_lock update; run_without_operation_lock bash -c "setsid sleep 3 >/dev/null 2>&1 < /dev/null &"'
exec 9>>/run/lancache-ng/operation.lock; flock -n 9 && echo "  mit: frei" || echo "  mit: BELEGT"; exec 9>&-
echo "=== J32f kein Root"
adduser -D -H nr 2>/dev/null; su nr -s /bin/bash -c 'cd /w/src; bash -c "source /w/src/lib.sh; hold_operation_lock backup"' 2>&1 | sed 's/^/  /'
echo "=== Q2 Füllung bei Schlüssel in .env.local"
printf 'A=1\n' > $E/f.env; printf 'NEWK=lokal\n' > $E/f.env.local; s=$(sha256sum < $E/f.env)
L env_key_fill NEWK $E/f.env empty def; echo "  empty, .local nicht leer: rc=$? .env gleich: $([[ $(sha256sum < $E/f.env) = "$s" ]] && echo ja || echo nein)"
L env_key_fill NEWK $E/f.env absent def; echo "  absent, .local nicht leer: rc=$? .env gleich: $([[ $(sha256sum < $E/f.env) = "$s" ]] && echo ja || echo nein)"
printf 'NEWK=\n' > $E/f.env.local
L env_key_fill NEWK $E/f.env absent def; echo "  absent, .local leer: rc=$? .env gleich: $([[ $(sha256sum < $E/f.env) = "$s" ]] && echo ja || echo nein)"
L env_key_fill NEWK $E/f.env empty def; echo "  empty, .local leer: rc=$? .env gleich: $([[ $(sha256sum < $E/f.env) = "$s" ]] && echo ja || echo nein)"
rm $E/f.env.local
L env_key_fill NEWK $E/f.env empty def; echo "  ohne .local: rc=$?"; sed 's/^/    /' $E/f.env
echo "=== Q3 rewrite: export, Leerzeichen, mehrzeilig"
printf 'export K=1\n K = 2\nM="a\nb"\nZ=3\n' > $E/r.env
L set_env_key K neu $E/r.env; echo "  K rc=$?"
L set_env_key M x $E/r.env; echo "  M rc=$?"
sed 's/^/    /' $E/r.env
echo "=== Q4 Laufzeit get_env_var auf 300 Zeilen"
for i in $(seq 1 300); do printf 'K%s="wert %s ${K1:-x}"\n' $i $i; done > $E/big.env
LS 'TIMEFORMAT="  %R s für 10 Aufrufe"; time for i in 1 2 3 4 5 6 7 8 9 10; do get_env_var K300 /w/t/big.env >/dev/null; done'
