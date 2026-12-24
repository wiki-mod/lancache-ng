#!/usr/bin/env bash
# What: cases P1-P8, call and preflight, snapshot leer
# Why: task list of vm-faelle.md section 3.1
set -uo pipefail
[[ -f /root/WEGWERF-VM ]] || { printf 'Abbruch: /root/WEGWERF-VM fehlt.\n' >&2; exit 3; }
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh" || exit 3
FAELLE="P1 P2 P3 P4 P5 P6 P7 P8"

# What: downloads the setup.sh under test once per case
# Why: some cases call a local file, not the pipe
hole_setup() {
    ROH="${FALL_DIR}/setup.sh"
    curl -fsSL "${SETUP_URL}" -o "${ROH}" || { fehler "Download ${SETUP_URL}"; return 1; }
}

# What: V001, a non-bash shell gets a hint
# Why: the first check of setup.sh, before bash syntax
_p1() {
    braucht_leer || return
    hole_setup || return
    lauf --no-tty -- sh "${ROH}" install
    pruefe "rc 1" rc_ist 1
    pruefe "Hinweis auf bash" ausgabe_hat "setup.sh needs bash"
    pruefe_nichts_geaendert
}

# What: V002, help exits 0, unknown fails, no new file
# Why: compose is internal and has no help of its own
_p2() {
    local c
    braucht_leer || return
    hole_setup || return
    lauf --no-tty -- env "${ZIELENV[@]}" bash "${ROH}"
    pruefe "ohne Befehl rc 0" rc_ist 0
    lauf --no-tty -- env "${ZIELENV[@]}" bash "${ROH}" --help
    pruefe "--help rc 0" rc_ist 0
    for c in install install-requirements list-prompts update auto-update update-ip \
        configure-upstream-dns debug create-logs-for-issue secondary backup restore \
        reset-to-last-known-good-config reset-sign-in; do
        lauf --no-tty -- env "${ZIELENV[@]}" bash "${ROH}" "${c}" --help
        pruefe "${c} --help rc 0" rc_ist 0
    done
    lauf --no-tty -- env "${ZIELENV[@]}" bash "${ROH}" quatsch
    pruefe "quatsch rc != 0" rc_ungleich_null
    pruefe "quatsch wird benannt" ausgabe_hat "Unknown command: quatsch"
    pruefe_nichts_geaendert
}

# What: V005, install as a normal user is refused
# Why: require_root_for_command runs before any step
_p3() {
    braucht_leer || return
    braucht TESTNUTZER || return
    lauf --no-tty -- su -s /bin/bash -c "curl -fsSL '${SETUP_URL}' | bash -s -- install" "${TESTNUTZER}"
    pruefe "rc != 0" rc_ungleich_null
    pruefe "klare Meldung" ausgabe_hat "This command must be run as root"
    pruefe_nichts_geaendert
}

# What: V006, no terminal stops before any change
# Why: requirements are installed before the first ask
_p4() {
    braucht_leer || return
    paketliste > "${FALL_DIR}/pakete-vorher.txt"
    lauf --no-tty -- env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Meldung nennt das Terminal" ausgabe_hat "setup.sh needs a terminal to ask"
    paketliste > "${FALL_DIR}/pakete-nachher.txt"
    pruefe "keine Pakete installiert" cmp "${FALL_DIR}/pakete-vorher.txt" "${FALL_DIR}/pakete-nachher.txt"
    pruefe_nichts_geaendert
}

# What: the installed packages of Debian or Alpine
# Why: shows what setup.sh added
paketliste() {
    if command -v dpkg-query > /dev/null; then
        dpkg-query -W -f '${Package}\n' | sort
    else
        apk info | sort
    fi
}

# What: V003 and V004, pipe with sudo, asks on the tty
# Why: Docker is missing; code must be cloned once
_p5() {
    local klone
    braucht_leer || return
    braucht IP_HTTP || return
    paketliste > "${FALL_DIR}/pakete-vorher.txt"
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" -- \
        bash -c "curl -fsSL \"\$0\" | sudo env \"\$@\" bash -s -- install" "${SETUP_URL}" "${ZIELENV[@]}"
    pruefe "rc 0" rc_ist 0
    pruefe "fragt nach der Server-IP" ausgabe_hat "Server IP (HTTP mode)"
    paketliste > "${FALL_DIR}/pakete-nachher.txt"
    diff "${FALL_DIR}/pakete-vorher.txt" "${FALL_DIR}/pakete-nachher.txt" > "${FALL_DIR}/pakete.diff"
    klone=$(grep -c "^Cloning into" "${LAUF_LOG}")
    pruefe "Code genau einmal geklont" test "${klone}" = 1
    pruefe "Commit ist der Zielcommit" commit_ist "${ZIEL_COMMIT}"
    pruefe "Stack gesund" warte_gesund 300
    offen "pakete.diff von Hand gegen die genannten Voraussetzungen pruefen (V004)"
}

# What: V013, bad input asks again; "n" at the end
# Why: empty input takes the default, a wrong one asks again
_p6() {
    local datei laufend
    braucht_leer || return
    braucht IP_HTTP || return
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    datei=$(antworten p6 \
        'Server IP (HTTP mode)' 999.1.1.1 \
        'Server IP (HTTP mode)' "${IP_HTTP}" \
        'Cache size in GiB' abc \
        'Cache size in GiB' @default \
        'Start now?' n)
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${datei}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
    pruefe "rc 0 nach n" rc_ist 0
    pruefe "ungueltige IP abgelehnt" ausgabe_hat "Invalid IPv4 address: 999.1.1.1"
    pruefe "ungueltige Zahl abgelehnt" ausgabe_hat "Not a positive number: abc"
    pruefe "Not started" ausgabe_hat "Not started"
    laufend=$(docker ps -q) || { fehler "docker ps"; return; }
    pruefe "kein laufender Container" test -z "${laufend}"
    offen "vm-faelle erwartet 'n aendert nichts': setup.sh schreibt .env und schaltet die Units fuer den Systemstart ein, startet aber nichts"
    offen "fremde IP: setup.sh nimmt jede gueltige IPv4 und bietet 'Add now?' an; keine Wiederholung"
}

# What: V012, a busy port 53 or 80 is reported
# Why: requirements are installed before this check
_p7() {
    local datei port dateien
    braucht_leer || return
    braucht IP_HTTP || return
    for port in 53 80; do
        python3 -I -c 'import socket,sys,time
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind((sys.argv[1], int(sys.argv[2]))); s.listen(); time.sleep(3600)' "${IP_HTTP}" "${port}" &
        STROM_PIDS+=("$!")
        sleep 1
        antworten_install "${ANTWORTEN_DIR}/basis.tsv"
        datei=$(antworten "p7-${port}" 'Use another bind IP' @eof)
        lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${datei}" -- \
            env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
        pruefe "Port ${port}: rc != 0" rc_ungleich_null
        pruefe "Port ${port}: Konflikt gemeldet" ausgabe_hat "Ports of the stack are already in use"
        dateien=$(env_dateien)
        pruefe "Port ${port}: keine .env" test -z "${dateien}"
        strom_stop
    done
    offen "vm-faelle erwartet Meldung vor der ersten Aenderung: Docker und Pakete werden vorher installiert"
}

# What: V012, the IP of the other VM stops the run
# Why: arping check before the first ip addr add
_p8() {
    local datei dateien
    braucht_leer || return
    braucht IP_ANDERE_VM || return
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    datei=$(antworten p8 'Server IP (HTTP mode)' "${IP_ANDERE_VM}")
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${datei}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
    pruefe "rc != 0" rc_ungleich_null
    pruefe "fremder Rechner gemeldet" ausgabe_hat "belongs to another device in the LAN"
    dateien=$(env_dateien)
    pruefe "keine .env" test -z "${dateien}"
}

# What: opens case $1 and runs its body
# Why: one place maps names to snapshots
waehle() {
    case "$1" in
        P1) fall_anfang P1 leer; _p1 ;;
        P2) fall_anfang P2 leer; _p2 ;;
        P3) fall_anfang P3 leer; _p3 ;;
        P4) fall_anfang P4 leer; _p4 ;;
        P5) fall_anfang P5 leer; _p5 ;;
        P6) fall_anfang P6 leer; _p6 ;;
        P7) fall_anfang P7 leer; _p7 ;;
        P8) fall_anfang P8 leer; _p8 ;;
        *) printf 'Unbekannter Fall: %s\n' "$1" >&2; exit 2 ;;
    esac
}

hauptprogramm "$@"
