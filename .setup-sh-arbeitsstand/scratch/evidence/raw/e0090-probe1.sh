#!/bin/bash
# Probe 1 (E-0090): docker compose mit fehlender --env-file, nur "config", kein Start, kein Netz noetig.
# Ausgefuehrt im Verzeichnis .arbeit/e0090-probe mit dieser docker-compose.yml:
#   services:
#     x:
#       image: busybox
set -u
cd /opt/lancache_ng/scratch/setup.sh/.arbeit/e0090-probe || exit 1
echo "## Probe: docker compose mit fehlender --env-file (nur config, kein Start)"
docker compose version
docker compose --env-file ./.env -f docker-compose.yml config >/dev/null 2>&1; echo "rc=$?"
docker compose --env-file ./.env -f docker-compose.yml config 2>&1 | head -3
