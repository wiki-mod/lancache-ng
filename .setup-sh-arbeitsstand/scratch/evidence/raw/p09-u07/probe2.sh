#!/bin/bash
. /p/p09-u07/kopf2.sh
S=$L/current/setup.sh; P=$L/current/deploy/prod
stack primary; units; N=20 lauf "k1 Update mit Kanalwechsel, Stack gesund" "env LANCACHE_IMAGE_CHANNEL=latest bash $S update"
[[ "${NUR:-}" != k1 ]] || exit 0
stack primary; units; touch /w/krank; N=20 lauf "k2 derselbe, Stack wird nicht gesund, Rueckbau auch nicht" "env LANCACHE_IMAGE_CHANNEL=latest bash $S update"
stack primary; units; touch /w/pullfail; N=20 lauf "k3 derselbe, Pull scheitert, Rueckbau gelingt" "env LANCACHE_IMAGE_CHANNEL=latest bash $S update"
stack primary; units; lauf "k4 Backup allein" "bash $S backup --config $P"
stack primary; units; N=4 lauf "k5 Tick allein" "bash $S converge-tick $P"
halt() { ( exec 7>>/run/lancache-ng/operation.lock; flock 7; echo "$1 (pid 1, since x)" > /run/lancache-ng/operation.lock; sleep "$2" ) & sleep 0.3; }
stack primary; units; rm /w/units/lancache.service.active; touch /w/leerstack; N=4 PAT='was stopped|✗' lauf "v1 Tick nach Stopp von Hand" "bash $S converge-tick $P"
stack primary; units; rm /w/units/lancache.service.active; rm -f /w/leerstack; N=4 lauf "v2 Tick, Stack laeuft ohne aktive Unit" "bash $S converge-tick $P"
stack primary; units; rm /w/units/lancache.service.active; echo failed > /w/units/lancache.service.state; touch /w/leerstack; N=4 lauf "v3 Tick, Unit failed" "bash $S converge-tick $P"; rm -f /w/leerstack
stack primary; units; halt update 4; N=4 lauf "k6 Tick, waehrend update die Sperre haelt" "bash $S converge-tick $P"; wait
stack primary; units; halt update 4; s=$(date +%s); N=20 lauf "k7 Unit-Start, waehrend update die Sperre haelt" "bash $S compose $P up -d"; echo "  Dauer $(( $(date +%s) - s )) s"; wait
stack primary; units; halt update 4; s=$(date +%s); N=2 lauf "k8 compose down, waehrend update die Sperre haelt" "bash $S compose $P down"; echo "  Dauer $(( $(date +%s) - s )) s"; wait
stack primary; units; halt converge-tick 4; lauf "k9 Backup, waehrend ein Tick laeuft" "bash $S backup --config $P"; wait
stack primary; units; halt update 4; N=4 lauf "k10 Backup, waehrend update laeuft" "bash $S backup --config $P"; wait
stack primary; units; echo '{"userland-proxy": true}' > /etc/docker/daemon.json; touch /w/langsam; lauf "k11 Update mit Docker-Neustart" "bash $S update"; echo '{"userland-proxy": false}' > /etc/docker/daemon.json; sed 's/^/  Unit: /' /w/unit.log | grep -v '✓' | head -5
