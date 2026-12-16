#!/bin/bash
# Probe C029 (E-0102 s4): free_bind_ip_suggestion (937-970) when the SOT read
# at 958 fails. Caller form of 1008-1009. Real functions from kopf.sh.
cd /w || exit 1
set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
host_ipv4_addresses() { printf '192.0.2.10\n'; }          # one LAN IP, busy
port_holders() { [[ "$1" = 192.0.2.10 ]] && echo busy || true; }
prod_env_default() { die "runtime.defaults holds no default for $1"; }   # SOT read fails
rc=0; suggestion=$(free_bind_ip_suggestion 192.0.2.10 80 1) || rc=$?
echo "free_bind_ip_suggestion rc=$rc suggestion='${suggestion}'"
( suggestion=$(free_bind_ip_suggestion 192.0.2.10 80 1) || (( $? == 1 )) || exit 2; echo "caller 1009 continues to ask_checked with default '${suggestion:-192.0.2.10}'" )
echo "caller subshell rc=$?"
