# Probe J-45: SKIP-Zeile auf stderr, Exitcode bleibt 0; Backup ohne Cache-Volume
. /funktionen.sh /w/setup.sh
compose_stack_available() { :; }; runtime_env_file_for_install_dir() { echo /e; }; compose_config_value() { echo cache; }; compose_volume_names() { printf 'cache\nui\n'; }; volume_dir() { mkdir -p "/v/$1"; echo "/v/$1"; }
for m in config full; do rm -rf /b; ( backup_compose_volumes /d /b $m ) >/tmp/o 2>/tmp/e; echo "$m rc $?"; sed 's/^/  stdout /' /tmp/o; sed 's/^/  stderr /' /tmp/e; ls /b | tr '\n' ' '; echo; done
