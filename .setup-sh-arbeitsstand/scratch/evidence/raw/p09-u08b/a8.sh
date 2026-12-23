source /q/j36lib.sh
write_lancache_host_services() { echo HOSTDIENSTE >> /w/log; HOST_SERVICES_AVAILABLE=1; }; enable_stack_units() { echo ENABLE >> /w/log; }; start_stack_units() { echo START >> /w/log; }
PHTTPS=""
echo "--- gesund"; N=2 sec --listen-ip 192.0.2.31; rm -f $STACK/.env
echo "--- krank"; started_stack_health_gate() { return 1; }; N=4 sec --listen-ip 192.0.2.31; rm -f $STACK/.env
echo "--- Start scheitert"; stack_up() { echo STACK_UP_FEHLER >> /w/log; return 1; }; N=4 sec --listen-ip 192.0.2.31
