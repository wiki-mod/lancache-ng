#!/bin/bash
# C-2: DNS-Datenpfade und Compose-Aufruf vor und nach dem Umzug
eval "$(sed '/^stack secondary; units; echo/,$d' /p/p09-c3/c2.sh)"
mkdir -p /w/shim4; cat > /w/shim4/docker <<'X'
#!/bin/bash
[[ " $* " != *" up "* ]] || { env | grep -E '^(SOT_|ROLE_)?[A-Z_]*(_DIR|_ROOT)=|^ROLE_|^COMPOSE_PROFILES=' | sort > /w/env.$(cat /w/nr); }
exec /w/shim3/docker "$@"
X
chmod 755 /w/shim4/docker; export PATH=/w/shim4:$PATH
stack secondary; units
echo 1 > /w/nr; bash $L/current/setup.sh compose $L/current/deploy/prod up -d >/dev/null 2>&1
echo 2 > /w/nr; sek umzug nightly --rotate | head -3
echo 3 > /w/nr; sek wechsel latest --rotate | head -3
wc -l < /w/env.1; grep -E 'PDNS_DATA|DNS_STATE|LANCACHE_STATE' /w/env.1
diff /w/env.1 /w/env.2 && echo "vor/nach Umzug gleich"; diff /w/env.2 /w/env.3 && echo "vor/nach Kanalwechsel gleich"
