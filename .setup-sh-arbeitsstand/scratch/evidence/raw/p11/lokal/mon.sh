#!/bin/bash
# mon.sh d|a <Monitorbefehl>
v=$1; shift; echo "$*" | docker exec -i setupvm timeout 60 socat -t 50 - unix-connect:/vm/$v.mon | tr -d '\r' | grep -v 'QEMU\|^(qemu) *$' | sed "s,^.*\x1b\[K,," | tail -5
