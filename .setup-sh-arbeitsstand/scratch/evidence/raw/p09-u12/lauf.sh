#!/bin/bash
# lauf.sh PROBE.sh [args]; neue Fassung kommt aus dem Worktree (oder $NEU); Frist innen
H=$(cd "$(dirname "$0")" && pwd)/h; cp "${NEU:-/opt/lancache_ng/worktree/setup_sh_u11_u12/setup.sh}" "$H/neu/setup.sh"
P=$(realpath "$1"); shift
flock /opt/lancache_ng/tmp/docker-klein.lock docker run --memory 600m --memory-swap 600m --rm --network none --cap-add NET_ADMIN -v "$H":/p:ro -v "$P":/probe.sh:ro -v "$H/../fx.sh":/fx.sh:ro a062a6c48a07 timeout -k 5 "${ZEIT:-100}" bash /probe.sh "$@"
