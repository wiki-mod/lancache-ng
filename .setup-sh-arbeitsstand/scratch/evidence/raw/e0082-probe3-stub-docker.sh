#!/bin/bash
# Probe-Stub: nur "docker volume ls" antwortet leer (kein Daemon in der Probe); alles andere an die echte CLI.
if [[ "${1:-}" == volume && "${2:-}" == ls ]]; then exit 0; fi
exec /usr/bin/docker "$@"
