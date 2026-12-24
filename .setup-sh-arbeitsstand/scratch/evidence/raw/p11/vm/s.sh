#!/usr/bin/env bash
# What: cases S1-S9, secondary
# Why: task list of vm-faelle.md section 3.3
set -uo pipefail
[[ -f /root/WEGWERF-VM ]] || { printf 'Abbruch: /root/WEGWERF-VM fehlt.\n' >&2; exit 3; }
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh" || exit 3
FAELLE="NK S1-gefuehrt S1-argumente S2 S3 S4 S5 S6 S7 S8 S9-primary S9-secondary"

# What: the answers of a secondary run to file $1
# Why: texts are the prompts of cmd_secondary
antworten_secondary() {
    printf '%s\t%s\n' \
        'Name of this secondary' "${SECONDARY_NAME}" \
        'Primary Admin-UI URL (' "$2" \
        'Registration token' "$3" \
        'Release channel [' "$4" \
        'Install from ' y \
        'DNS IP of this secondary' "$5" \
        'The primary serves HTTPS on' n \
        'Add now?' '*y' \
        'Change it and restart Docker now?' '*y' > "$1"
}

# What: curl | bash secondary with $2.. and answers $1
# Why: a new secondary starts from the one-liner
secondary_neu() {
    local datei="$1"
    shift
    lauf --answers "${datei}" "${SCHALTER[@]}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" secondary "$@"
}
SCHALTER=()

# What: rotate of the installed secondary, answers $1
# Why: the installed code is the one an operator runs
rotieren() { lauf --answers "$1" -- env "${ZIELENV[@]}" bash "${SETUP}" secondary --name "${SECONDARY_NAME}" --rotate; }

# What: values every secondary case needs
# Why: without them nothing can be registered
grundwerte() { braucht PRIMARY_URL PRIMARY_TOKEN PRIMARY_IP SECONDARY_NAME SECONDARY_IP; }
braucht_secondary() {
    grundwerte || return 1
    [[ -f "${WURZEL}/secondary/.env" && -f "${SETUP}" ]] || { offen "Vorbedingung: installierte Secondary fehlt"; return 1; }
}

# What: checks zone and answers of the secondary
# Why: an AXFR shows as SOA and record answers
pruefe_secondary_dns() {
    local zone="${LAN_DOMAIN:-lancache-ng.lan}" soa
    pruefe "Secondary gesund" warte_gesund 300
    pruefe_commit
    soa=$(dig +short +time=3 +tries=3 "@${SECONDARY_IP}" SOA "${zone}") || soa=""
    pruefe "Zone ${zone} da (SOA)" test -n "${soa}"
    pruefe "dig an der Secondary antwortet" dns_liefert "${SECONDARY_IP}" "${CDN_NAME}" "${PRIMARY_IP}"
}

# What: negative control on the secondary
# Why: S2 claims no interruption
_nk() { braucht_secondary || return; negativkontrolle "${SECONDARY_IP}"; }

# What: V009 guided
# Why: every value is answered at the prompt
_s1g() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_leer || return
    grundwerte || return
    antworten_secondary "${a}" "${PRIMARY_URL}" @env:PRIMARY_TOKEN "${KANAL}" "${SECONDARY_IP}"
    secondary_neu "${a}"
    pruefe "rc 0" rc_ist 0
    pruefe "laeuft" ausgabe_hat "Secondary DNS '${SECONDARY_NAME}' is running"
    pruefe_secondary_dns
}

# What: V009 with arguments
# Why: the Admin UI command passes them
_s1a() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_leer || return
    grundwerte || return
    antworten_secondary "${a}" "${PRIMARY_URL}" @env:PRIMARY_TOKEN "${KANAL}" "${SECONDARY_IP}"
    secondary_neu "${a}" --primary "${PRIMARY_URL}" --token "${PRIMARY_TOKEN}" \
        --name "${SECONDARY_NAME}" --listen-ip "${SECONDARY_IP}"
    pruefe "rc 0" rc_ist 0
    pruefe_secondary_dns
}

# What: V010, rotate while the primary is off
# Why: the running secondary must go on answering
_s2() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_secondary || return
    braucht PRIMARY_AUS || return
    antworten_secondary "${a}" @default @env:PRIMARY_TOKEN @default @default
    beobachte "${FALL_DIR}/vorher.txt"
    strom_start "${SECONDARY_IP}"
    rotieren "${a}"
    sleep 5
    strom_stop
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Meldung" ausgabe_hat "Failed to connect to primary server"
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container unveraendert" unveraendert container
    pruefe ".env unveraendert" unveraendert env
    pruefe_keine_unterbrechung
}

# What: V011, wrong token
# Why: the primary refuses and nothing changes
_s3() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_secondary || return
    antworten_secondary "${a}" @default falsches-wegwerf-token @default @default
    beobachte "${FALL_DIR}/vorher.txt"
    rotieren "${a}"
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Meldung" ausgabe_hat "Primary server rejected the registration request"
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container unveraendert" unveraendert container
    pruefe ".env unveraendert" unveraendert env
    offen "Liste der Secondaries in der UI vorher und nachher vergleichen"
}

# What: V015, the same answers again
# Why: without --rotate setup.sh refuses, line 11688
_s4() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_secondary || return
    antworten_secondary "${a}" @default @env:PRIMARY_TOKEN @default @default
    beobachte "${FALL_DIR}/vorher.txt"
    rotieren "${a}"
    pruefe "rc 0" rc_ist 0
    pruefe_commit
    pruefe "gesund" warte_gesund 300
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container-ID gleich" unveraendert container
}

# What: ids of dns ($1 = dns) or of all other containers
# Why: only the dns container may be new
ids() {
    local alle
    alle=$(docker ps -a --format '{{.Names}} {{.ID}}' | sort) || return 1
    awk -v art="$1" '($1 == "LanCache-NG-dns") == (art == "dns")' <<< "${alle}"
}

# What: V030, rotate after a new key on the primary
# Why: only the DNS container may change
_s5() {
    local a="${ANTWORTEN_DIR}/s.tsv" dns_alt rest_alt dns_neu rest_neu
    braucht_secondary || return
    braucht S5_SCHLUESSEL_NEU || return
    antworten_secondary "${a}" @default @env:PRIMARY_TOKEN @default @default
    dns_alt=$(ids dns) || { fehler "docker ps"; return; }
    rest_alt=$(ids rest) || { fehler "docker ps"; return; }
    rotieren "${a}"
    pruefe "rc 0" rc_ist 0
    pruefe_secondary_dns
    dns_neu=$(ids dns) || { fehler "docker ps"; return; }
    rest_neu=$(ids rest) || { fehler "docker ps"; return; }
    pruefe "DNS-Container neu" test "${dns_neu}" != "${dns_alt}"
    pruefe "uebrige Container gleich" test "${rest_neu}" = "${rest_alt}"
}

# What: V030, move of the old layout ./<name>
# Why: zones stay; old copies leave on the next run
_s6() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    grundwerte || return
    braucht ALT_SEC_ELTERN || return
    [[ -f "${ALT_SEC_ELTERN}/${SECONDARY_NAME}/.env" ]] || { offen "Snapshot mit altem Aufbau fehlt"; return; }
    pruefe "Zone vorher da" dns_liefert "${SECONDARY_IP}" "${CDN_NAME}" "${PRIMARY_IP}"
    antworten_secondary "${a}" @default @env:PRIMARY_TOKEN "${KANAL}" @default
    cd "${ALT_SEC_ELTERN}" || { fehler "cd"; return; }
    secondary_neu "${a}" --name "${SECONDARY_NAME}" --rotate
    pruefe "erster Lauf rc 0" rc_ist 0
    pruefe_secondary_dns
    pruefe "alte Kopie noch da" test -f "${ALT_SEC_ELTERN}/${SECONDARY_NAME}/.env"
    rotieren "${a}"
    pruefe "zweiter Lauf rc 0" rc_ist 0
    pruefe "alte Kopie weg" test ! -f "${ALT_SEC_ELTERN}/${SECONDARY_NAME}/.env"
    pruefe_secondary_dns
    offen "Erhalt der Zonendaten (Volume) ueber die DNS-Antwort hinaus von Hand"
}

# What: V030, the same name moves from D to A
# Why: the primary must keep one entry
_s7() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    nur_vm A || return
    braucht_leer || return
    grundwerte || return
    braucht S7_D_SECONDARY_AUS || return
    antworten_secondary "${a}" "${PRIMARY_URL}" @env:PRIMARY_TOKEN "${KANAL}" "${SECONDARY_IP}"
    secondary_neu "${a}"
    pruefe "rc 0" rc_ist 0
    pruefe_secondary_dns
    offen "in der UI des Primary: genau ein Eintrag ${SECONDARY_NAME}, Adresse ${SECONDARY_IP}"
}

# What: V032, Ctrl-C after registration, before start
# Why: the next run must finish the job
_s8() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_leer || return
    grundwerte || return
    antworten_secondary "${a}" "${PRIMARY_URL}" @env:PRIMARY_TOKEN "${KANAL}" "${SECONDARY_IP}"
    SCHALTER=(--signal-on "Pulling images" INT)
    secondary_neu "${a}"
    SCHALTER=()
    (( LAUF_MARKEN == 1 )) || { offen "Zeitfenster verfehlt"; return; }
    pruefe "rc 130" rc_ist 130
    pruefe "Registrierung war erfolgt" ausgabe_hat "Registering secondary"
    antworten_secondary "${a}" "${PRIMARY_URL}" @env:PRIMARY_TOKEN "${KANAL}" "${SECONDARY_IP}"
    secondary_neu "${a}"
    pruefe "naechster Lauf rc 0" rc_ist 0
    pruefe_secondary_dns
    offen "in der UI des Primary: genau ein Eintrag ${SECONDARY_NAME}"
}

# What: V005, secondary on a primary
# Why: immediate abort, nothing changed
_s9p() {
    local a="${ANTWORTEN_DIR}/s.tsv"
    braucht_stack || return
    grundwerte || return
    antworten_secondary "${a}" "${PRIMARY_URL}" @env:PRIMARY_TOKEN "${KANAL}" "${SECONDARY_IP}"
    beobachte "${FALL_DIR}/vorher.txt"
    secondary_neu "${a}" --primary "${PRIMARY_URL}" --token "${PRIMARY_TOKEN}" --name "${SECONDARY_NAME}"
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Meldung" ausgabe_hat "This host holds a LanCache-NG install"
    pruefe_nichts_geaendert
}

# What: V005, primary install on a secondary
# Why: immediate abort, nothing changed
_s9s() {
    braucht_secondary || return
    beobachte "${FALL_DIR}/vorher.txt"
    installiere
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Meldung" ausgabe_hat "This host runs a secondary DNS node"
    pruefe_nichts_geaendert
}

# What: opens case $1 and runs its body
# Why: one place maps names to snapshots
waehle() {
    case "$1" in
        NK) fall_anfang NK secondary; _nk ;;
        S1-gefuehrt) fall_anfang S1-gefuehrt leer; _s1g ;;
        S1-argumente) fall_anfang S1-argumente leer; _s1a ;;
        S2) fall_anfang S2 secondary; _s2 ;;
        S3) fall_anfang S3 secondary; _s3 ;;
        S4) fall_anfang S4 secondary; _s4 ;;
        S5) fall_anfang S5 secondary; _s5 ;;
        S6) fall_anfang S6 alt-secondary; _s6 ;;
        S7) fall_anfang S7 leer; _s7 ;;
        S8) fall_anfang S8 leer; _s8 ;;
        S9-primary) fall_anfang S9-primary installiert; _s9p ;;
        S9-secondary) fall_anfang S9-secondary secondary; _s9s ;;
        *) printf 'Unbekannter Fall: %s\n' "$1" >&2; exit 2 ;;
    esac
}

hauptprogramm "$@"
