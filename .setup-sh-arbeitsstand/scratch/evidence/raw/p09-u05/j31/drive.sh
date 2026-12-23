#!/bin/bash
# J-31a: ungültige/gültige feste Tags über update; $1 = Version
v="$1"; d=/opt/lancache_ng/scratch/setup.sh/evidence/raw/p09-u05/j31
for e in 'LANCACHE_IMAGE_TAG=sha-\n' 'LANCACHE_IMAGE_TAG=sha-abc\n' 'LANCACHE_IMAGE_TAG=v1\n' 'LANCACHE_IMAGE_TAG=v0.9.0\n' 'LANCACHE_IMAGE_TAG=sha-0123456789abcdef0123456789abcdef01234567\n' 'LANCACHE_IMAGE_TAG=nightly\n'; do
  echo "##### EXTRA_ENV=$e"
  timeout 150 docker run --rm --network none --cap-add NET_ADMIN -e EXTRA_ENV="$e" -v "$d/$v":/p:ro a062a6c48a07 bash /p/run.sh 2>&1 | grep -v '^--- .env:\|^DNS_REPL\|^COMPOSE_PROF\|^LANCACHE_IMAGE_CHANNEL\|^IP_HTTP\|^vorher:\|^nachher:' | sed -E 's/[0-9a-f]{7} c[12]/<c>/g'
done
