#!/usr/bin/env bash
# Probe D-38: URL-Form aus 9008 (http://${host}:${port}/) mit IPv6-Literal; nur URL-Parser von curl, keine Verbindung ins Netz.
set -euo pipefail
curl --version | head -1
for host in 127.0.0.1 ::1 '[::1]'; do
    url="http://${host}:9/"
    rc=0
    out=$(curl -sS --max-time 2 -o /dev/null "$url" 2>&1) || rc=$?
    printf 'host=%s url=%s rc=%s msg=%s\n' "$host" "$url" "$rc" "$out"
done
