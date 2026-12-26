# Probe A-9: $1 = alt|neu; echte Funktionen, ohne Terminal; ip ist nachgestellt
. /funktionen.sh /w/setup.sh; WIZARD_INTROSPECT_MODE=0
ip() { [[ "$*" == "-4 addr show" ]] || { echo "AUFRUF ip $*"; return 0; }; [[ -z ${IPFEHLER:-} ]] || return 1; printf '1: lo: <UP>\n    inet 127.0.0.1/8 scope host lo\n2: eth0: <UP>\n    inet 192.0.2.10/24 scope global eth0\n'; }
confirm() { echo "FRAGE $1"; return 1; }
for v in 192.0.2.10 192.0.2.77 127.0.0.2; do echo "== $v"; ( ensure_host_ipv4 $v 192.0.2.10 ) 2>&1 | grep -vE '^ *(netplan|interfaces|$)'; echo "rc ${PIPESTATUS[0]}"; done
echo "== Liste fehlt"; ( IPFEHLER=1; ensure_host_ipv4 192.0.2.10 192.0.2.10 ) 2>&1 | grep -vE '^ *(netplan|interfaces|$)'; echo "rc ${PIPESTATUS[0]}"
echo "== DNS-Server (Rückgabe = Grund)"; for d in 127.0.0.1 127.9.9.9 ::1 0::1 ::ffff:127.0.0.1 192.0.2.53 192.0.2.10 0.0.0.0 1.1.1.1:0 2001:db8::1 abc; do echo "$d: $(dns_upstream_server_problem $d 192.0.2.10)"; done
