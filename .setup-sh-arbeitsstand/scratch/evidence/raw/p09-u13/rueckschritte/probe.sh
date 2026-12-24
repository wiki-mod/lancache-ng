. /p/lib.sh; net
for v in alt neu; do
echo "######## $v"
lab_new $v
kopf(){ echo "-- $1"; }
kopf "P1a relay, UPSTREAM_DHCP_IP nur in .env.local"
env_std | sed 's/^DHCP_MODE=.*/DHCP_MODE=dnsmasq-relay/' > $D/.env; echo 'UPSTREAM_DHCP_IP=192.0.2.9' > $D/.env.local; mig; grep -c UPSTREAM $D/.env
kopf "P1b IP_HTTP nur in .env.local"
env_std | grep -v '^IP_HTTP' > $D/.env; echo 'IP_HTTP=192.0.2.20' > $D/.env.local; mig
kopf "P1c kea, ungueltige Adresse in .env geht; Modus nur in .local mit fehlendem Upstream bricht ab"
{ env_std; echo DHCP_SUBNET_START=quatsch; } | sed 's/^DHCP_MODE=.*/DHCP_MODE=kea/' > $D/.env; rm $D/.env.local; mig; grep DHCP_SUBNET_START $D/.env
env_std | grep -v '^DHCP_MODE' > $D/.env; echo 'DHCP_MODE=dnsmasq-relay' > $D/.env.local; mig; rm $D/.env.local
env_std > $D/.env
kopf "P2 restore: secondary/.env.local fehlt im Archiv"
mkdir -p /w/u/opt/lancache-ng/nightly/deploy/prod /w/u/opt/lancache-ng/secondary /opt/lancache-ng/secondary
echo A=1 > /w/u/opt/lancache-ng/secondary/.env; echo A=2 > /opt/lancache-ng/secondary/.env; echo B=1 > /opt/lancache-ng/secondary/.env.local; mv $D/.env /w/envweg
printf '%s\n' /opt/lancache-ng/secondary/{.env,.env.local,docker-compose.override.yml} > /w/man
f "restore_move_unarchived_files_aside /w/u$D $D $D /w/man"; echo "rc=$?"; ls -A /opt/lancache-ng/secondary | sed 's/-[0-9TZ]*$/-ZEIT/'
rm -r /opt/lancache-ng/secondary; mv /w/envweg $D/.env
kopf "P3 Zurueckstellen scheitert: bleibt die Kopie?"
f "begin_stack_change x settings_exit; SETTINGS_FILE=/w/sf; echo neu > /w/sf; work_path SETTINGS_COPY /w/sf.before.XXXXXX; echo alt > \$SETTINGS_COPY; SETTINGS_COMPLETE=0; put_settings_back(){ return 1; }; exit 3" | sed 's/before\.[A-Za-z0-9]*/before.X/g'; ls /w | grep before | wc -l
f "begin_stack_change x settings_exit; SETTINGS_FILE=/w/sf; work_path SETTINGS_COPY /w/sf.before.XXXXXX; echo alt > \$SETTINGS_COPY; SETTINGS_COMPLETE=0; exit 3" >/w/z; cat /w/sf; ls /w | grep before | wc -l; rm -f /w/sf*
kopf "P4 Meldung CACHE_DIR"
f 'eval "$(sed -n "/^render_initial_env()/,/^}/p;/^validate_initial_env()/,/^}/p" '"$PWD"'/setup.sh)"; set +u; CACHE_DIR_LINE="CACHE_DIR=/srv/a#b"; validate_initial_env' | tail -3 | cut -c1-160
kopf "P5 curl-Installation: stdout"
f 'install_missing_tools(){ echo LAERM; }; command_available(){ true; }; curl(){ echo INHALT; }; COMMAND_CHANGES_HOST=1; t=$(lancache_ref_file_download x y 2>/dev/null); echo "[$t]"'
kopf "P6 Bindungen"
f 'port_holders_into(){ local -n _h=$1; shift; _h="$(printf "%s;" "$@")"; }; foreign_binds_into q 192.0.2.5 $'"'"'192.0.2.5 53/udp'"'"' "1.1.1.1 53/udp" "1.1.1.1 80/tcp"; printf "%s|" "${q[@]}"; echo; require_free_binds "1.1.1.1 53/udp" "1.1.1.1 53/udp" "2.2.2.2 80/tcp"'
kopf "P7 Platzhalter"
f 'for x in "" CHANGE-ME_x "  Your-pw" abc lancache_ui_secret; do secret_value_is_placeholder "$x" && echo "ja:$x" || echo "nein:$x"; done'
kopf "P8 openrc: Ende in der Zufallspause, dann Neustart"
f 'mkdir -p /var/log/lancache-ng; F=$(daily_run_file); mkdir -p "${F%/*}"; touch -d "2 days ago" "$F"; openrc_loop_sleep(){ [[ $1 = 0 ]] || OPENRC_LOOP_STOP=1; }; ( cmd_openrc_loop auto-update '$D' ); echo "naechster Start in: $(( $(daily_run_delay) > 0 ))"'
kopf "P9 Compose ohne Ports"
f 'compose_config_value(){ :; }; stack_binds_into b '$D' '$D'/.env'; echo "rc=$?"
done
