#!/bin/bash
S=/v/$1.sh
f() { local n; for n in "$@"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&(/^[})]$/||/^[a-z_]+\(\) *\{.*\}$/){exit}' "$S"; done; }
eval "$(f http_post_json curl_user_config)"; export -f http_post_json curl_user_config
(sleep 90 | nc -l -p 9999 > /tmp/an 2>&1 &); sleep 1; SECONDS=0; rc=0
timeout 40 bash -c 'b= c=; http_post_json b c http://127.0.0.1:9999/ "{}"' || rc=$?
echo "$1: nach ${SECONDS} s rc=${rc} (124 = erst die Probe hat abgebrochen); Anfrage angekommen: $(grep -c POST /tmp/an)"
