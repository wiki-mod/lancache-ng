# Probe J-27: alleinstehende .env.local (v0.4.0). Dateibaum vor und nach jedem Befehl. $1 = alt|neu
. /funktionen.sh /w/setup.sh
P=/i/deploy/prod
neu() { rm -rf /i; mkdir -p $P; cp /w/deploy/prod/docker-compose.yml $P/; printf 'IP_HTTP=192.0.2.5\nCACHE_DIR=/c\nUI_AUTH_PASSWORD_HASH=x\nLANCACHE_STATE_DIR=/st\n' > $P/.env.local; mkdir -p /c /st; }
summe() { (cd $P && find . -name '*.lock' -prune -o -type f -print0 | sort -z | xargs -0 sha256sum); }
stack_compose() { echo "compose mit ${2##*/}: ${*:3}" >&2; }; stack_services_into() { eval "$1=()"; }; verify_stack_functional_health() { :; }; host_ipv4_addresses() { echo "192.0.2.5 24 eth0"; }; require_root() { :; }; pause_convergence_until_exit() { :; }; ui_restart() { :; }
fall() { neu; summe > /v; ( "${@:2}" ) > /aus 2>&1; rc=$?; summe > /n; cmp -s /v /n && g=gleich || g="geändert: $(cd $P && ls -A | tr '\n' ' ')"; echo "$1: rc $rc, Dateien $g"; grep -hE 'compose mit|Renamed|✗' /aus | head -3 | cut -c1-140; }
fall debug cmd_debug /i/deploy/prod
fall Sicherungsliste bash -c ':' ; neu; stack_env_context $P e st; echo "Kontext: ${e##*/} $st"; ls -A $P | tr '\n' ' '; echo
fall "lesen (Kea-Rückweg)" require_stack_env_file $P
[ "$1" = alt ] || fall "ändern" require_stack_env_file $P write
neu; f=$(runtime_env_file_for_install_dir $P); echo "Werte: $(get_env_var IP_HTTP "$f") aus ${f##*/}"
[ "$1" = alt ] || { ( set_env_key IP_HTTP 192.0.2.9 "$(require_stack_env_file $P write 2>/dev/null)" ); echo "nach Änderung: $(ls -A $P | tr '\n' ' ') $(grep IP_HTTP $P/.env)"; }
neu; mv $P/.env.local $P/.env; echo IP_HTTP=192.0.2.7 > $P/.env.local; f=$(runtime_env_file_for_install_dir $P); echo "beide Dateien: ${f##*/}, IP $(get_env_var IP_HTTP "$f")"
