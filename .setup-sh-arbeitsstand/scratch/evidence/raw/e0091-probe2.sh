#!/bin/bash
# Probe 2 (E-0091): wie Probe 1, erweitert um 5306 [::ffff:127.0.0.5] (v4-mapped, ipv6only=0) und
# 5307 127.0.0.5 mit SO_BINDTODEVICE lo; dazu die volle ss-Zeile fuer Port 5301 (Spalte users:((...)) von -p).
# port_holders wortgleich aus setup.sh 919-935. Nur Bash und socat, --network none.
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
listen() {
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
    listen "$proto" 6 5306 "bind=[::ffff:127.0.0.5],ipv6only=0"
    listen "$proto" 4 5307 "bind=127.0.0.5,so-bindtodevice=lo"
done
sleep 2
echo "## volle Zeilen ss -H -ltnup ( sport = :5301 )"
ss -H -ltnup "( sport = :5301 )" | sed 's/  */ /g' | sort
for port in 5301 5302 5303 5304 5305 5306 5307; do
    echo "## Port $port"
    echo "### ss -H -ltnup ( sport = :$port )"
    ss -H -ltnup "( sport = :${port} )" | awk '{print $1, $5}' | sort
    echo "### port_holders 127.0.0.5 $port"
    out=$(port_holders 127.0.0.5 "$port")
    if [[ -n "$out" ]]; then echo "Konflikt gemeldet: $(wc -l <<< "$out") Zeilen"; else echo "kein Konflikt gemeldet"; fi
    echo "### echter bind 127.0.0.5:$port (socat; rc 124 = bind ok und gewartet)"
    err=$(timeout 1 socat "TCP4-LISTEN:${port},bind=127.0.0.5" /dev/null 2>&1); rc=$?
    if [[ "$rc" = 124 ]]; then echo "tcp rc=124"; else echo "tcp rc=$rc ${err##*: }"; fi
    err=$(timeout 1 socat -u "UDP4-RECV:${port},bind=127.0.0.5" /dev/null 2>&1); rc=$?
    if [[ "$rc" = 124 ]]; then echo "udp rc=124"; else echo "udp rc=$rc ${err##*: }"; fi
done
