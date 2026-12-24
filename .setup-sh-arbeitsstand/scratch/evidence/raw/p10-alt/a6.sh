V=/w/$1.sh; n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); mkdir -p /t; head -n $((n-4)) $V > /t/lib.sh; cd /t; . ./lib.sh
host_ipv4_addresses() { echo "192.0.2.5 24 eth0"; }; terminal_available() { :; }; is_loopback_ip() { return 1; }
ensure_host_ipv4 192.0.2.77 192.0.2.78 2>&1 | grep 'interface of'
ensure_host_ipv4 192.0.2.5 192.0.2.5 2>&1 | head -2
lancache_sot_value() { [[ $1 = docker_daemon_json ]] && echo /t/d.json || echo false; }; host_service_manager() { echo systemd; }; confirm() { :; }; host_unit_action() { :; }; host_unit_exists() { return 1; }
wait_for_docker_daemon() { echo "TEXT: $1"; }
ensure_docker_userland_proxy | grep TEXT; echo '{}' > /t/d.json; ensure_docker_userland_proxy | grep TEXT
