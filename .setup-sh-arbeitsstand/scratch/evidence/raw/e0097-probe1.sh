#!/bin/bash
# E-0097 Probe 1 (V002): Aufruf ohne Befehl, Hilfe, ungültiger Befehl.
# Wegwerfkopie .arbeit/c023-probe, debian:trixie, kein Netz; stdout, stderr und rc getrennt.
set -u
W="${1:?Arbeitskopie}"
docker run --rm --network none -v "$W:/r" debian:trixie bash -c '
dpkg -i /r/debs/*.deb >/dev/null 2>&1
export PATH=/r/stub:$PATH
cd /r
for args in "" "help" "--help" "-h" "help install" "help update-ip" "gibtesnicht"; do
  printf "=== bash setup.sh %s\n" "$args"
  # shellcheck disable=SC2086
  bash ./setup.sh $args > /tmp/o 2> /tmp/e; rc=$?
  printf -- "--- rc=%s stdout=%s Zeilen stderr=%s Zeilen\n" "$rc" "$(wc -l < /tmp/o)" "$(wc -l < /tmp/e)"
  printf -- "--- stdout (Kopf 4):\n"; head -4 /tmp/o
  printf -- "--- stderr (alles):\n"; cat /tmp/e
done
'
