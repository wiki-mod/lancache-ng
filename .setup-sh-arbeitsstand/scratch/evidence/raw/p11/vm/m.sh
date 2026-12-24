#!/usr/bin/env bash
# What: cases M1-M3, old installations
# Why: task list of vm-faelle.md section 3.4
set -uo pipefail
[[ -f /root/WEGWERF-VM ]] || { printf 'Abbruch: /root/WEGWERF-VM fehlt.\n' >&2; exit 3; }
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh" || exit 3
FAELLE="M1 M2 M3"

# What: "KEY sha256" of every secret in env file $1
# Why: secrets are compared without showing them
geheim_summen() {
    local zeile wert summe
    [[ -f "$1" ]] || return 1
    while IFS= read -r zeile; do
        [[ "${zeile}" =~ ^([A-Z0-9_]*(TOKEN|_KEY|PASSWORD|HASH|SECRET|COMMUNITY)[A-Z0-9_]*)=(.*)$ ]] || continue
        wert="${BASH_REMATCH[3]}"
        wert="${wert#[\"\']}"
        wert="${wert%[\"\']}"
        [[ -n "${wert}" ]] || continue
        summe=$(printf '%s' "${wert}" | sha256sum) || return 1
        printf '%s %s\n' "${BASH_REMATCH[1]}" "${summe%% *}"
    done < "$1" | sort
}

# What: 0 if every old secret key has the same value
# Why: V017 forbids rotated or lost secrets
geheimnisse_erhalten() {
    local neu fehlend
    neu=$(geheim_summen "${STACK}/.env") || return 2
    printf '%s\n' "${neu}" > "${FALL_DIR}/geheim-neu.txt" || return 2
    fehlend=$(comm -23 "${FALL_DIR}/geheim-alt.txt" "${FALL_DIR}/geheim-neu.txt") || return 2
    [[ -z "${fehlend}" ]] || { printf 'geaendert oder fehlt:\n%s\n' "${fehlend%% *}"; return 1; }
}

# What: 0 if no old Docker volume is gone
# Why: volumes hold the data
volumes_erhalten() {
    local neu weg
    neu=$(docker volume ls -q | sort) || return 2
    printf '%s\n' "${neu}" > "${FALL_DIR}/volumes-neu.txt" || return 2
    weg=$(comm -23 "${FALL_DIR}/volumes-alt.txt" "${FALL_DIR}/volumes-neu.txt") || return 2
    [[ -z "${weg}" ]] || { printf 'weg: %s\n' "${weg}"; return 1; }
}

# What: records secrets, volumes and leases of 0.3.x
# Why: the baseline of the comparison
quickstart_merken() {
    braucht ZIEL_IMAGE_TAG QUICKSTART_DIR LEASE_DATEI_ALT LEASE_DATEI_NEU || return 1
    [[ -f "${QUICKSTART_DIR}/docker-compose.yml" && -f "${QUICKSTART_DIR}/.env" && ! -e "${WURZEL}/current" ]] \
        || { offen "Snapshot 0.3.x Quickstart fehlt"; return 1; }
    [[ -s "${LEASE_DATEI_ALT}" ]] || { offen "Lease-Datei ${LEASE_DATEI_ALT} fehlt oder ist leer"; return 1; }
    geheim_summen "${QUICKSTART_DIR}/.env" > "${FALL_DIR}/geheim-alt.txt" || { fehler "Geheimnisse lesen"; return 1; }
    [[ -s "${FALL_DIR}/geheim-alt.txt" ]] || { offen "keine Geheimnisse im Altstand"; return 1; }
    docker volume ls -q | sort > "${FALL_DIR}/volumes-alt.txt" || return 1
    cp -p "${LEASE_DATEI_ALT}" "${FALL_DIR}/leases-alt" || return 1
}

# What: update of the quickstart with the target code
# Why: the lone setup.sh fetches its own code
quickstart_update() {
    local a
    a=$(antworten m 'Add now?' '*y' 'Change it and restart Docker now?' '*y')
    lauf --answers "${a}" "$@" -- env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" update "${QUICKSTART_DIR}"
}

# What: 0 if every old lease address and MAC remain
# Why: Kea rewrites and renews lines of its file
leases_erhalten() {
    local weg datei
    for datei in "${FALL_DIR}/leases-alt" "${LEASE_DATEI_NEU}"; do
        cut -d, -f1,2 "${datei}" | sort -u > "${FALL_DIR}/${datei##*/}.paare" || return 2
    done
    weg=$(comm -23 "${FALL_DIR}/leases-alt.paare" "${FALL_DIR}/${LEASE_DATEI_NEU##*/}.paare") || return 2
    [[ -z "${weg}" ]] || { printf 'verlorene Leases:\n%s\n' "${weg}"; return 1; }
}

# What: V017, 0.3.x quickstart with data
# Why: data, secrets and leases stay; bundle goes
_m1() {
    nur_vm D || return
    quickstart_merken || return
    quickstart_update
    pruefe "rc 0" rc_ist 0
    pruefe "Commit ist der Zielcommit" commit_ist "${ZIEL_COMMIT}"
    pruefe "gesund" warte_gesund 300
    volumes_erhalten >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Volumes erhalten" $?
    geheimnisse_erhalten >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Geheimnisse erhalten" $?
    leases_erhalten >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Leases erhalten" $?
    pruefe "altes Buendel entfernt" test ! -f "${QUICKSTART_DIR}/docker-compose.yml"
}

# What: data bind mounts of all containers
# Why: M2 keeps the data at its old place
datenmounts() {
    local alle
    alle=$(docker ps -aq | xargs -r docker inspect -f '{{range .Mounts}}{{if eq .Type "bind"}}{{println .Source}}{{end}}{{end}}') || return 1
    grep -E "^${WURZEL}/(cache|pdns|pdns-filter-state|kea|ca|ntp|syslog-ng)(/|\$)|^/srv/" <<< "${alle}" | sort -u
}

# What: V018, 0.4.x with code in the state root
# Why: new layout, data stays at its place
_m2() {
    local mounts_neu mounts_alt
    braucht ZIEL_IMAGE_TAG || return
    [[ -e "${WURZEL}/.git" && -f "${WURZEL}/setup.sh" && ! -e "${WURZEL}/current" ]] || { offen "Snapshot 0.4.x fehlt"; return; }
    warte_gesund 300 || { offen "Altstand nicht gesund"; return; }
    datenmounts > "${FALL_DIR}/mounts-alt.txt" || { offen "keine Datenmounts im Altstand erkannt"; return; }
    geheim_summen "${WURZEL}/deploy/prod/.env" > "${FALL_DIR}/geheim-alt.txt" || { fehler "Geheimnisse lesen"; return; }
    docker volume ls -q | sort > "${FALL_DIR}/volumes-alt.txt"
    lauf -- env "${ZIELENV[@]}" bash "${WURZEL}/setup.sh" update
    pruefe "rc 0" rc_ist 0
    pruefe "current ist ein Link" test -L "${WURZEL}/current"
    pruefe "Commit ist der Zielcommit" commit_ist "${ZIEL_COMMIT}"
    pruefe "gesund" warte_gesund 300
    mounts_neu=$(datenmounts) || { fehler "Datenmounts nachher"; return; }
    mounts_alt=$(cat "${FALL_DIR}/mounts-alt.txt") || { fehler "mounts-alt"; return; }
    pruefe "Daten am alten Ort" test "${mounts_neu}" = "${mounts_alt}"
    volumes_erhalten >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Volumes erhalten" $?
    geheimnisse_erhalten >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Geheimnisse erhalten" $?
}

# What: V017, migration fails its health check
# Why: the quickstart must run again
_m3() {
    local vorher danach
    nur_vm D || return
    quickstart_merken || return
    vorher=$(docker ps --format '{{.Names}}' | sort) || return
    AUFRAEUM+=('docker ps -q --filter status=paused | xargs -r docker unpause')
    quickstart_update --exec-on "Verifying the Admin UI is healthy" "docker pause LanCache-NG-ui" \
        --exec-on "did not become healthy in time" "docker unpause LanCache-NG-ui"
    (( LAUF_MARKEN == 2 )) || { offen "Zeitfenster verfehlt (${LAUF_MARKEN} Marken)"; return; }
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Rueckweg gemeldet" ausgabe_hat "runs again and nothing counts as migrated"
    sleep 60
    danach=$(docker ps --format '{{.Names}}' | sort) || { fehler "docker ps"; return; }
    pruefe "Quickstart-Container laufen wieder" test "${danach}" = "${vorher}"
    pruefe "Buendel noch da" test -f "${QUICKSTART_DIR}/docker-compose.yml"
}

# What: opens case $1 and runs its body
# Why: one place maps names to snapshots
waehle() {
    case "$1" in
        M1) fall_anfang M1 quickstart; _m1 ;;
        M2) fall_anfang M2 v04; _m2 ;;
        M3) fall_anfang M3 quickstart; _m3 ;;
        *) printf 'Unbekannter Fall: %s\n' "$1" >&2; exit 2 ;;
    esac
}

hauptprogramm "$@"
