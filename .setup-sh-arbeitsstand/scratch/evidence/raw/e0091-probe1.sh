#!/bin/bash
# Probe 1 (E-0091): port_holders (setup.sh 919-935, wortgleich unten) gegen ss-Darstellungen. Nur Bash und socat.
# Je Port ein Listener (TCP und UDP): 5301 0.0.0.0, 5302 [::] dual-stack (ipv6only=0), 5303 [::] ipv6only=1,
# 5304 0.0.0.0 mit SO_BINDTODEVICE lo, 5305 127.0.0.1. Gefragt fuer bind IP 127.0.0.5:
# meldet port_holders einen Konflikt, und scheitert ein echter bind auf 127.0.0.5:<port>?
set -u
die() { echo "die: $*"; exit 1; }
port_holders() {
    local listen_ip="$1" port="$2" sockets

    sockets=$(ss -H -ltnup "( sport = :${port} )") \
        || die "Failed to list the port ${port} listeners of this host (exit $?)."
    awk -v ip="$listen_ip" '
        {
            local = $5
            sub(/:[0-9]+$/, "", local)
            if (ip == "0.0.0.0") {
                print
            } else if (local == ip || local == "0.0.0.0" || local == "*") {
                print
            }
        }
    ' <<< "$sockets"
}
listen() { # $1 tcp|udp, $2 socat-Adresstyp-Praefix (4|6), $3 port, $4 optionen
    if [[ "$1" = tcp ]]; then socat "TCP$2-LISTEN:$3,reuseaddr,$4" /dev/null &
    else socat -u "UDP$2-RECV:$3,reuseaddr,$4" /dev/null &
    fi
}
for proto in tcp udp; do
    listen "$proto" 4 5301 "bind=0.0.0.0"
    listen "$proto" 6 5302 "bind=[::],ipv6only=0"
    listen "$proto" 6 5303 "bind=[::],ipv6only=1"
    listen "$proto" 4 5304 "bind=0.0.0.0,so-bindtodevice=lo"
    listen "$proto" 4 5305 "bind=127.0.0.1"
done
sleep 2
for port in 5301 5302 5303 5304 5305; do
    echo "## Port $port"
    echo "### ss -H -ltnup ( sport = :$port )"
    ss -H -ltnup "( sport = :${port} )" | awk '{print $1, $5}' | sort
    echo "### port_holders 127.0.0.5 $port"
    out=$(port_holders 127.0.0.5 "$port")
    if [[ -n "$out" ]]; then echo "Konflikt gemeldet: $(wc -l <<< "$out") Zeilen"; else echo "kein Konflikt gemeldet"; fi
    echo "### echter bind 127.0.0.5:$port (socat; rc 124 = bind ok und gewartet)"
    err=$(timeout 1 socat "TCP4-LISTEN:${port},bind=127.0.0.5" /dev/null 2>&1); rc=$?
    echo "tcp rc=$rc ${err##*: }"
    err=$(timeout 1 socat -u "UDP4-RECV:${port},bind=127.0.0.5" /dev/null 2>&1); rc=$?
    echo "udp rc=$rc ${err##*: }"
done
