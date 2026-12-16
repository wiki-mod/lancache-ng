#!/usr/bin/env bash
# Referenzprobe P11 (Ist-Verhalten 68c3a518): Gruppe hilfe = V001, V002, V036; Gruppe rechte-tty = V005, V006.
# Je Fall ein frischer Container ohne Netz; Quelle schreibgeschützt eingehängt und nach /work kopiert.
# Festgehalten: Rückgabewert, stdout, stderr, alle nach dem Start geänderten Dateien außerhalb /proc /sys /dev.
set -euo pipefail
ref=${1:?Quellverzeichnis}
img=${2:?Image}
gruppe=${3:?Gruppe: hilfe oder rechte-tty}
# Zusätzliche docker-run-Argumente je Fall (z. B. --user 1000) stehen in docker_extra.
docker_extra=()
fall() {
    local name=$1; shift
    printf '=== %s: [%s] %s\n' "$name" "${docker_extra[*]}" "$*"
    docker run --rm --network none "${docker_extra[@]}" -v "$ref:/src:ro" "$img" sh -c '
        w=${WORK:-/work}; cp -a /src "$w" && cd "$w" && touch /tmp/.marke && sleep 1
        "$@" >/tmp/.out 2>/tmp/.err; rc=$?
        echo "rc=$rc"
        echo "--- stdout ($(wc -l </tmp/.out) Zeilen, sha256 $(sha256sum </tmp/.out | cut -c1-16))"; head -n 6 /tmp/.out
        echo "--- stderr"; cat /tmp/.err
        echo "--- geänderte Dateien"
        find / -xdev \( -path /proc -o -path /sys -o -path /dev \) -prune -o -newer /tmp/.marke -print \
            | grep -v -e "^/tmp/\.out$" -e "^/tmp/\.err$" -e "^/tmp$" || echo "(keine)"
    ' probe "$@"
}
if [[ "$gruppe" = hilfe ]]; then
fall V001-bash bash ./setup.sh --help
fall V001-sh sh ./setup.sh --help
fall V001-sh-pipe sh -c 'sh < ./setup.sh'
fall V002-ohne-befehl bash ./setup.sh
fall V002-help bash ./setup.sh help
fall V002-dash-h bash ./setup.sh -h
fall V002-unbekannt bash ./setup.sh gibtsnicht
fall V036-reconfigure-help bash ./setup.sh --reconfigure --help
fall V036-secondary-alias-help bash ./setup.sh --secondary --help
fall V036-install-req-primary-help bash ./setup.sh install-requirements-primary --help
fall V036-install-req-secondary-help bash ./setup.sh install-requirements-secondary --help
for c in install update auto-update debug create-logs-for-issue backup restore secondary update-ip \
    configure-upstream-dns reset-to-last-known-good-config reset-sign-in list-prompts install-requirements; do
    fall "V002-kommando-help-$c" bash ./setup.sh "$c" --help
done
fi
if [[ "$gruppe" = rechte-tty ]]; then
    docker_extra=(--user 1000:1000 -e WORK=/tmp/work)
    for c in install update auto-update debug backup restore secondary update-ip configure-upstream-dns \
        reset-to-last-known-good-config reset-sign-in install-requirements create-logs-for-issue; do
        fall "V005-ohne-root-$c" timeout 120 bash ./setup.sh "$c"
    done
    docker_extra=()
    fall V006-install-ohne-tty timeout 120 sh -c 'bash ./setup.sh install </dev/null'
    fall V006-secondary-ohne-tty timeout 120 sh -c 'bash ./setup.sh secondary </dev/null'
    fall V006-update-ip-ohne-tty timeout 120 sh -c 'bash ./setup.sh update-ip </dev/null'
fi
