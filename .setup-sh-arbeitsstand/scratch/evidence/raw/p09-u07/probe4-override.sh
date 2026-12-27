#!/bin/bash
# Installation über einen Bestand mit .env.local: 1 erfolgreich, 2 Abbruch gleich nach dem Verschieben
. /p/p09-u07/kopf2.sh
P=$L/latest/deploy/prod
liste() { for f in $(ls -A $P | grep '^\.env' | grep -v lock); do echo "  $(sed -E 's/[0-9]{8}T[0-9]{6}Z/ZEIT/' <<< "$f") $(grep -cE '^[A-Z]' $P/$f) Schlüssel, NTP: $(grep '^NTP_ENABLED' $P/$f)"; done; }
rm -rf $L; mkdir -p $L; rm -f /etc/systemd/system/* /w/units/*
N=150 T=200 K=3 PAT='✗|healthy$' lauf "o0 erste Installation" "sh -c '$PIPE install latest'"; liste
echo NTP_ENABLED=true > $P/.env.local; vor=$(sha256sum < $P/.env)
N=150 T=200 K=9 PAT='✗|override|kept in|healthy$' lauf "o1 zweite Installation, .env.local liegt da" "sh -c '$PIPE install latest'"; liste
rm -f $P/.env.pre-* $P/.env.local.pre-*; echo NTP_ENABLED=true > $P/.env.local; vor=$(sha256sum < $P/.env); touch /w/halt
N=150 T=200 K=12 PAT='✗|⚠|override|kept in|back' lauf "o2 Abbruch nach dem Verschieben" "sh -c '$PIPE install latest'"; liste
[[ "$vor" = "$(sha256sum < $P/.env)" ]] && echo "  .env wie vorher" || echo "  .env ANDERS"
