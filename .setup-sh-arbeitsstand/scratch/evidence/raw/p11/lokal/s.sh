#!/bin/bash
# s.sh d|a <Befehl>: Befehl in der VM als root
case $1 in d) n=1 ;; a) n=2 ;; u) n=3 ;; b) n=4 ;; e) n=5 ;; esac; shift; docker exec -i setupvm ssh -q -i /vm/key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=20 -p 220$n root@127.0.0.1 "$@"
