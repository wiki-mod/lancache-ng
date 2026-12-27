#!/bin/bash
# F2/F3: Adressen des Hosts; ensure_host_ipv4 mit gestelltem ip
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh; set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml); LANG_OK=1
terminal_available() { return "${TTYRC:-0}"; }; confirm() { echo "FRAGE $1"; return 0; }
lan_ip_state_into() { local -n r=$1; r=${STATE:-free}; }
ip() { [[ "$1" != addr ]] || { echo "AUFRUF ip $*"; return 0; }; [[ -z "${IPFAIL:-}" ]] || return 5
cat <<X
1: lo: <LOOPBACK>
    inet 127.0.0.1/8 scope host lo
2: eth0@if3: <UP>
    inet 10.9.0.10/24 brd 10.9.0.255 scope global eth0
    inet 10.9.0.11/25 scope global secondary eth0
4: eth1: <UP>
    inet 10.9.0.10/16 scope global eth1
X
}
f() { echo "== $1"; shift; ( ensure_host_ipv4 "$@" ) 2>&1; echo "rc $?"; }
f "beide da" "10.9.0.10 10.9.0.11" 10.9.0.10 10.9.0.11
f "ähnliche IP fehlt" "10.9.0.10" 10.9.0.1
f "zweiter Bezug zählt" "10.9.0.99 10.9.0.11" 10.9.0.12
f "leerer erster Bezug" " 10.9.0.11" 10.9.0.12 10.9.0.13
f "kein Bezug" "" 10.9.0.12
f "Bezug unbekannt" "10.8.0.1" 10.9.0.12
f "Loopback" "10.9.0.10" 127.0.0.2
STATE=taken f "vergeben" "10.9.0.10" 10.9.0.12
STATE=unknown f "unsicher" "10.9.0.10" 10.9.0.12
IPFAIL=1 f "ip scheitert" "10.9.0.10" 10.9.0.10
TTYRC=1 f "ohne Terminal" "10.9.0.10" 10.9.0.12
