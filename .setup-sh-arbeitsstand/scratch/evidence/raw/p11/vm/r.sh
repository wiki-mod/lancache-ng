#!/usr/bin/env bash
# What: cases R1-R21, primary
# Why: task list of vm-faelle.md section 3.2
set -uo pipefail
[[ -f /root/WEGWERF-VM ]] || { printf 'Abbruch: /root/WEGWERF-VM fehlt.\n' >&2; exit 3; }
# shellcheck source=lib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.sh" || exit 3
FAELLE="NK R1 R2 R3-vor R3-nach R4 R5 R6 R7 R8-pull-INT R8-pull-TERM R8-start-INT R8-start-TERM R8-rueckweg-INT R8-rueckweg-TERM R9 R10-clone R10-pull R11-voll R11-ro R12 R13 R14 R15 R16 R17 R18 R19 R20 R21-vor R21-nach"

# What: negative control of the observation on this VM
# Why: vm-faelle.md section 2 demands it first
_nk() { braucht_stack || return; negativkontrolle "${IP_HTTP}"; }

# What: 0 if the second request is served from cache
# Why: proves download through the proxy
zweiter_abruf_hit() {
    local nr kopf host="${CDN_TEST_URL#*://}"
    host="${host%%/*}"
    for nr in 1 2; do
        kopf=$(curl -s -S -o /dev/null -D - --resolve "${host}:80:${IP_HTTP}" "${CDN_TEST_URL}") || return 2
        printf 'Abruf %s:\n%s\n' "${nr}" "${kopf}"
    done
    grep -i -q '^X-Cache-Status: *HIT' <<< "${kopf}"
}

# What: V007 and V034, HTTP install from an empty host
# Why: one IP only, DNS and proxy answer
_r1() {
    braucht_leer || return
    braucht IP_HTTP CDN_TEST_URL || return
    installiere
    pruefe "rc 0" rc_ist 0
    pruefe "keine zweite IP verlangt" ausgabe_ohne "Second LAN IP"
    pruefe "Commit ist der Zielcommit" commit_ist "${ZIEL_COMMIT}"
    pruefe "alle Container gesund" warte_gesund 300
    pruefe "dig liefert die Cache-IP" dns_liefert "${IP_HTTP}" "${CDN_NAME}" "${IP_HTTP}"
    zweiter_abruf_hit >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "zweiter Abruf HIT" $?
}

# What: 0 if the TLS answer verifies against the own CA
# Why: V008 asks for the certificate of the own CA
zertifikat_der_eigenen_ca() {
    local ca antwort
    ca=$(find "${WURZEL}/ca" -maxdepth 1 -type f \( -name '*.crt' -o -name '*.pem' \) ! -name '*key*' -print -quit) || return 2
    [[ -n "${ca}" ]] || { printf 'keine CA-Datei unter %s/ca\n' "${WURZEL}"; return 1; }
    antwort=$(openssl s_client -connect "${IP_HTTPS}:443" -servername "${CDN_NAME}" \
        -CAfile "${ca}" -verify_return_error < /dev/null 2>&1) || { printf '%s\n' "${antwort}"; return 1; }
    printf '%s\n' "${antwort}"
    grep -q 'Verify return code: 0' <<< "${antwort}"
}

# What: V008, HTTPS install with a second IP
# Why: the proxy must serve the own certificate
_r2() {
    local datei
    braucht_leer || return
    braucht IP_HTTP IP_HTTPS || return
    command -v openssl > /dev/null || { offen "openssl fehlt"; return; }
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    datei=$(antworten r2 'Enable HTTPS mode?' y 'Second LAN IP (HTTPS mode)' "${IP_HTTPS}")
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${datei}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
    pruefe "rc 0" rc_ist 0
    pruefe_commit
    pruefe "zweite IP verlangt" ausgabe_hat "Second LAN IP (HTTPS mode)"
    pruefe "alle Container gesund" warte_gesund 300
    zertifikat_der_eigenen_ca >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Zertifikat der eigenen CA" $?
}

# What: stores the state before the reboot
# Why: R3 is split by the reboot of the VM
_r3vor() {
    braucht_stack || return
    pruefe "gesund vor dem Neustart" warte_gesund 120
    cat /proc/sys/kernel/random/boot_id > "${PROTO_ROOT}/r3-bootid-${VM}"
    offen "erste Haelfte; jetzt die VM neu starten, dann R3-nach"
}

# What: the unit files of the stack, one set only
# Why: V034, no duplicate units after the reboot
ein_satz_units() {
    local ist soll anzahl
    if [[ -d /run/systemd/system ]]; then
        ist=$(systemctl list-unit-files 'lancache*' --no-legend --no-pager | awk '{ print $1 }' | sort) || return 2
        soll=$(printf '%s\n' lancache-auto-update.service lancache-auto-update.timer \
            lancache-converge.service lancache-converge.timer lancache.service)
        printf 'ist:\n%s\n' "${ist}"
        [[ "${ist}" = "${soll}" ]] && systemctl is-active lancache.service lancache-converge.timer
    else
        ist=$(find /etc/init.d -maxdepth 1 -name 'lancache*' | sort) || return 2
        printf 'ist:\n%s\n' "${ist}"
        anzahl=$(grep -c . <<< "${ist}") || return 2
        (( anzahl == 3 )) || return 1
        rc-status default | grep lancache
    fi
}

# What: V034, stack and timers come up by themselves
# Why: second half of R3 after the reboot
_r3nach() {
    local alt neu
    braucht_stack || return
    [[ -f "${PROTO_ROOT}/r3-bootid-${VM}" ]] || { offen "R3-vor fehlt"; return; }
    alt=$(cat "${PROTO_ROOT}/r3-bootid-${VM}")
    neu=$(cat /proc/sys/kernel/random/boot_id)
    pruefe "VM wurde neu gestartet" test "${alt}" != "${neu}"
    pruefe "Stack gesund ohne Eingriff" warte_gesund 600
    ein_satz_units >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "genau ein Satz Units" $?
    [[ -d /run/systemd/system ]] || offen "OpenRC: die erwartete Zahl 3 Dienste (stack, converge, auto-update) am System gegenlesen"
}

# What: V014, the same answers change nothing
# Why: AG-OP-006, ids and .env stay
_r4() {
    braucht_stack || return
    pruefe "gesund vorher" warte_gesund 120
    beobachte "${FALL_DIR}/vorher.txt"
    installiere
    pruefe "rc 0" rc_ist 0
    pruefe_commit
    pruefe "gesund nachher" warte_gesund 300
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container-ID und StartedAt gleich" unveraendert container
    pruefe ".env bytegleich" unveraendert env
}

# What: "service hash" and "service id" lists into $1
# Why: compose's own hash says which service must change
dienststand() {
    bash "${SETUP}" compose "${STACK}" config --hash '*' | sort > "$1.hash" || return 1
    docker ps -a --filter label=com.docker.compose.project \
        --format '{{.Label "com.docker.compose.service"}} {{.ID}}' | sort > "$1.id"
}

# What: 0 if exactly the changed services got new ids
# Why: V014, only affected containers are recreated
nur_betroffene_neu() {
    local hash id
    hash=$(join "${FALL_DIR}/a.hash" "${FALL_DIR}/b.hash" | awk '$2 != $3 { print $1 }') || return 2
    id=$(join "${FALL_DIR}/a.id" "${FALL_DIR}/b.id" | awk '$2 != $3 { print $1 }') || return 2
    printf 'Hash neu: %s\nID neu: %s\n' "${hash}" "${id}"
    [[ -n "${hash}" && "${hash}" = "${id}" ]]
}

# What: V014, one changed answer
# Why: only the affected containers may be new
_r5() {
    local datei
    braucht_stack || return
    dienststand "${FALL_DIR}/a" || { fehler "Dienststand vorher"; return; }
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    datei=$(antworten r5 'Cache size in GiB' 6)
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${datei}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
    pruefe "rc 0" rc_ist 0
    pruefe_commit
    pruefe "gesund" warte_gesund 300
    dienststand "${FALL_DIR}/b" || { fehler "Dienststand nachher"; return; }
    nur_betroffene_neu >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "nur betroffene Container neu" $?
}

# What: 0 if an older state than the target runs
# Why: update cases start from the snapshot alt
braucht_alt() {
    braucht_stack || return 1
    braucht ZIEL_IMAGE_TAG || return 1
    ALT_HEAD=$(git -C "${WURZEL}/current" rev-parse HEAD) || { offen "Commit des alten Stands unlesbar"; return 1; }
    [[ "${ALT_HEAD}" != "${ZIEL_COMMIT}" ]] || { offen "Snapshot alt steht schon auf dem Zielcommit"; return 1; }
    warte_gesund 300 || { offen "alter Stand ist nicht gesund"; return 1; }
}

# What: number of config backups
# Why: an update must have written one
sicherungen_zahl() {
    local liste
    [[ -d "${SICHERUNGEN}" ]] || { printf '0\n'; return; }
    liste=$(find "${SICHERUNGEN}" -maxdepth 1 -name 'lancache-ng-config-*') || return 1
    grep -c . <<< "${liste}"
}

# What: update to the target, extra driver switches first
# Why: several cases run the same update
aktualisiere() { lauf "$@" -- env "${ZIELENV[@]}" bash "${SETUP}" update; }

# What: V020, update from the older state
# Why: healthy, backup made, current moved
_r6() {
    local vorher nachher
    braucht_alt || return
    vorher=$(sicherungen_zahl)
    strom_start "${IP_HTTP}"
    aktualisiere
    strom_stop
    nachher=$(sicherungen_zahl)
    pruefe "rc 0" rc_ist 0
    pruefe "gesund" warte_gesund 300
    pruefe "Sicherung angelegt" test "${nachher}" -gt "${vorher}"
    pruefe "current auf dem Zielcommit" commit_ist "${ZIEL_COMMIT}"
}

# What: V022, the ui is paused during its health check
# Why: the update must roll back to the old state
_r7() {
    braucht_alt || return
    AUFRAEUM+=('docker ps -q --filter status=paused | xargs -r docker unpause')
    aktualisiere --exec-on "Verifying the Admin UI is healthy" "docker pause LanCache-NG-ui" \
        --exec-on "did not become healthy in time" "docker unpause LanCache-NG-ui"
    (( LAUF_MARKEN == 2 )) || { offen "Zeitfenster verfehlt (${LAUF_MARKEN} Marken)"; return; }
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Rueckweg gemeldet" ausgabe_hat "was rolled back to the pre-update backup"
    pruefe "alter Commit" commit_ist "${ALT_HEAD}"
    pruefe "alter Stack gesund" warte_gesund 300
}

# What: V032, signal $2 in phase $1 of an update
# Why: the old state runs; the next run tidies up
_r8() {
    local phase="$1" sig="$2" code=130
    [[ "${sig}" = INT ]] || code=143
    braucht_alt || return
    AUFRAEUM+=('docker ps -q --filter status=paused | xargs -r docker unpause')
    case "${phase}" in
        pull) aktualisiere --signal-on "Pulling selected images" "${sig}" ;;
        start) aktualisiere --signal-on "Starting Admin UI (first)" "${sig}" ;;
        rueckweg)
            aktualisiere --exec-on "Verifying the Admin UI is healthy" "docker pause LanCache-NG-ui" \
                --exec-on "did not become healthy in time" "docker unpause LanCache-NG-ui" \
                --signal-on "did not become healthy in time" "${sig}"
            (( LAUF_MARKEN == 3 )) || { offen "Zeitfenster verfehlt (${LAUF_MARKEN} Marken)"; return; }
            ;;
        *) fehler "unbekannte Phase ${phase}"; return ;;
    esac
    (( LAUF_MARKEN >= 1 )) || { offen "Marke der Phase ${phase} nie erschienen"; return; }
    pruefe "rc ${code}" rc_ist "${code}"
    pruefe "alter Commit" commit_ist "${ALT_HEAD}"
    pruefe "alter Stack gesund" warte_gesund 300
    aktualisiere
    pruefe "naechster Lauf rc 0" rc_ist 0
    pruefe "naechster Lauf auf dem Zielcommit" commit_ist "${ZIEL_COMMIT}"
    pruefe "naechster Lauf gesund" warte_gesund 300
}

# What: V021, other runs while an update holds the lock
# Why: only one may change the stack
_r9() {
    local haken rc_update rc_tick
    braucht_alt || return
    haken="bash '${SETUP}' update > '${FALL_DIR}/p-update.txt' 2>&1; echo \$? > '${FALL_DIR}/p-update.rc'"
    haken+="; bash '${SETUP}' auto-update > '${FALL_DIR}/p-auto.txt' 2>&1; echo \$? > '${FALL_DIR}/p-auto.rc'"
    haken+="; bash '${SETUP}' converge-tick '${STACK}' > '${FALL_DIR}/p-tick.txt' 2>&1; echo \$? > '${FALL_DIR}/p-tick.rc'"
    aktualisiere --exec-on "Creating pre-update rollback backup" "${haken}"
    (( LAUF_MARKEN == 1 )) || { offen "Zeitfenster verfehlt"; return; }
    pruefe "erstes Update rc 0" rc_ist 0
    pruefe "zweites Update abgewiesen" grep -F -q "Another setup.sh run is in progress" "${FALL_DIR}/p-update.txt"
    rc_update=$(cat "${FALL_DIR}/p-update.rc") || { fehler "p-update.rc"; return; }
    rc_tick=$(cat "${FALL_DIR}/p-tick.rc") || { fehler "p-tick.rc"; return; }
    pruefe "zweites Update rc != 0" test "${rc_update}" != 0
    pruefe "Converge-Tick rc 0" test "${rc_tick}" = 0
    grep -F -q "Another setup.sh run is in progress" "${FALL_DIR}/p-auto.txt" \
        || offen "auto-update kam nicht bis zur Sperre (siehe p-auto.txt); ohne Kanalbewegung endet es vorher"
    pruefe "gesund" warte_gesund 300
}

# What: sends name $1 into the void until the case ends
# Why: cuts the network without cutting SSH
sperre_name() {
    cp -p /etc/hosts "${FALL_DIR}/hosts.sicherung" || return 1
    AUFRAEUM+=("cp -p '${FALL_DIR}/hosts.sicherung' /etc/hosts")
    printf '127.0.0.9 %s\n::1 %s\n' "$1" "$1" >> /etc/hosts
}

# What: V031, host $1 unreachable during an update
# Why: the running stack must stay as it is
_r10() {
    braucht_alt || return
    beobachte "${FALL_DIR}/vorher.txt"
    strom_start "${IP_HTTP}"
    sperre_name "$1" || { offen "hosts nicht aenderbar"; return; }
    aktualisiere
    strom_stop
    pruefe "rc != 0" rc_ungleich_null
    shift
    pruefe "Fehler stammt von der Sperre" ausgabe_hat_eins "$@"
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container unveraendert" unveraendert container
    pruefe "current unveraendert" unveraendert current
    pruefe ".env unveraendert" unveraendert env
    pruefe_keine_unterbrechung
}

# What: V033, the file system fills during an update
# Why: free blocks include the ones reserved for root
_r11voll() {
    local fuell=/opt/.wegwerf-fuellung haken
    braucht_alt || return
    beobachte "${FALL_DIR}/vorher.txt"
    AUFRAEUM+=("rm -f ${fuell}")
    haken="frei=\$(stat -f -c %f /opt) && block=\$(stat -f -c %S /opt) && fallocate -l \$((frei * block)) ${fuell}"
    aktualisiere --exec-on "Update needed" "${haken}" --remove-after "${fuell}"
    (( LAUF_MARKEN == 1 )) || { offen "Zeitfenster verfehlt"; return; }
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Fehler ist die volle Platte" ausgabe_hat "No space left on device"
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe ".env unbeschaedigt" unveraendert env
}

# What: V033, the target directory is read only
# Why: an error, and .env stays
_r11ro() {
    braucht_alt || return
    beobachte "${FALL_DIR}/vorher.txt"
    AUFRAEUM+=("if mountpoint -q '${WURZEL}'; then umount '${WURZEL}'; fi")
    mount -o bind "${WURZEL}" "${WURZEL}" || { offen "bind mount gescheitert"; return; }
    mount -o remount,bind,ro "${WURZEL}" || { offen "remount ro gescheitert"; return; }
    aktualisiere
    pruefe "rc != 0" rc_ungleich_null
    pruefe "Fehler ist der Schreibschutz" ausgabe_hat "Read-only file system"
    umount "${WURZEL}" || fehler "umount"
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe ".env unveraendert" unveraendert env
}

# What: V027, change the IP and back, upstream DNS
# Why: dig shows the effect; a dead server is undone
_r12() {
    local hin her gut falsch weg
    braucht_stack || return
    braucht IP_NEU DNS_GUT DNS_GUT_NAME DNS_GUT_ERWARTET DNS_FALSCH || return
    hin=$(antworten ip-hin 'New HTTP mode IP' "${IP_NEU}" 'Apply changes?' y 'Add now?' '*y' 'Change it and restart Docker now?' y)
    lauf --answers "${hin}" -- bash "${SETUP}" update-ip
    pruefe "update-ip hin rc 0" rc_ist 0
    pruefe "dig auf neuer IP" dns_liefert "${IP_NEU}" "${CDN_NAME}" "${IP_NEU}"
    her=$(antworten ip-her 'New HTTP mode IP' "${IP_HTTP}" 'Apply changes?' y 'Add now?' '*y')
    lauf --answers "${her}" -- bash "${SETUP}" update-ip
    pruefe "update-ip zurueck rc 0" rc_ist 0
    pruefe "dig auf alter IP" dns_liefert "${IP_HTTP}" "${CDN_NAME}" "${IP_HTTP}"
    gut=$(antworten dns-gut 'Answer private reverse lookups locally?' @default \
        'Use an external DNS server?' y 'DNS server IPs' "${DNS_GUT}" \
        'Forward all names, or only some domains?' all 'Private domains without DNSSEC' @default 'Apply changes?' y)
    lauf --answers "${gut}" -- bash "${SETUP}" configure-upstream-dns
    pruefe "DNS setzen rc 0" rc_ist 0
    pruefe "dig belegt die Wirkung" dns_liefert "${IP_HTTP}" "${DNS_GUT_NAME}" "${DNS_GUT_ERWARTET}"
    falsch=$(antworten dns-falsch 'Answer private reverse lookups locally?' @default \
        'Use an external DNS server?' y 'DNS server IPs' "${DNS_FALSCH}" \
        'A server did not answer. Try it anyway' y \
        'Forward all names, or only some domains?' all 'Private domains without DNSSEC' @default 'Apply changes?' y)
    lauf --answers "${falsch}" -- bash "${SETUP}" configure-upstream-dns
    pruefe "falscher Server: rc != 0" rc_ungleich_null
    pruefe "falscher Server: zurueckgenommen" ausgabe_hat "the previous setting is active again"
    pruefe "vorige Wirkung besteht" dns_liefert "${IP_HTTP}" "${DNS_GUT_NAME}" "${DNS_GUT_ERWARTET}"
    weg=$(antworten dns-weg 'Answer private reverse lookups locally?' @default \
        'Use an external DNS server?' n 'Apply changes?' y)
    lauf --answers "${weg}" -- bash "${SETUP}" configure-upstream-dns
    pruefe "DNS entfernen rc 0" rc_ist 0
    pruefe ".env ohne Server" grep -q '^DNS_UPSTREAM_SERVERS=$' "${STACK}/.env"
    pruefe "gesund" warte_gesund 120
}

# What: state of the dhcp container
# Why: no unwanted activation may happen
dhcp_status() { docker inspect -f '{{.State.Status}}' LanCache-NG-dhcp; }
dhcp_nicht_aktiv() { local s; s=$(dhcp_status) || return 2; [[ "${s}" != running ]]; }
dhcp_aktiv() { local s; s=$(dhcp_status) || return 2; [[ "${s}" = running ]]; }

# What: install again with DHCP answers $1 (file)
# Why: the wizard is setup.sh's way to switch the mode
dhcp_lauf() {
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "$1" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
}

# What: V028 and V029, DHCP modes with a foreign server
# Why: a warning or a question, never silent activation
_r13() {
    local kea proxy relay aus
    nur_vm D || return
    braucht_stack || return
    braucht FREMD_DHCP_LAEUFT FREMD_DHCP_IP DHCP_SUBNET DHCP_GATEWAY DHCP_VON DHCP_BIS || return
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    kea=$(antworten kea 'DHCP mode (' kea 'Kea data directory' @default 'DHCP subnet (CIDR)' "${DHCP_SUBNET}" \
        'Gateway' "${DHCP_GATEWAY}" 'IP pool start' "${DHCP_VON}" 'IP pool end' "${DHCP_BIS}" \
        'Continue with Kea activation anyway?' n)
    beobachte "${FALL_DIR}/vorher.txt"
    dhcp_lauf "${kea}"
    pruefe "kea: fremder Server gemeldet" ausgabe_hat "An existing DHCP server answered"
    pruefe "kea: abgebrochen" ausgabe_hat "Cancelled DHCP activation"
    dhcp_nicht_aktiv >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "kea: nicht aktiv" $?
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "kea: .env zurueck" unveraendert env
    proxy=$(antworten proxy 'DHCP mode (' dnsmasq-proxy 'Continue with experimental dnsmasq-proxy mode?' y \
        'DHCP subnet start for dnsmasq-proxy' @default 'Primary DNS option' @default 'Secondary DNS option' @default \
        'Configure additional dnsmasq relay/proxy options now?' n 'Configure PXE boot-pointer support now?' n)
    dhcp_lauf "${proxy}"
    pruefe "proxy: rc 0" rc_ist 0
    pruefe_commit
    dhcp_aktiv >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "proxy: aktiv" $?
    relay=$(antworten relay 'DHCP mode (' dnsmasq-relay "This relay's own IP" @default \
        'Upstream DHCP server IP' "${FREMD_DHCP_IP}")
    dhcp_lauf "${relay}"
    pruefe "relay: rc 0" rc_ist 0
    pruefe_commit
    dhcp_aktiv >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "relay: aktiv" $?
    aus=$(antworten aus 'DHCP mode (' off)
    dhcp_lauf "${aus}"
    pruefe "off: rc 0" rc_ist 0
    pruefe_commit
    dhcp_nicht_aktiv >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "off: nicht aktiv" $?
    offen "Moduswechsel ueber die Admin-UI und Leases am Client nicht geprueft"
}

# What: mountpoint of the ui data volume
# Why: a marker file stands for volume content
ui_volume() {
    local name
    name=$(docker volume ls -q | grep '_ui-data$') || return 1
    docker volume inspect -f '{{.Mountpoint}}' "${name}"
}

# What: V023 and V024, backup, change, restore
# Why: values, zones and volumes come back
_r14() {
    local art ablage archiv summe danach marke zone dns=LanCache-NG-dns
    braucht_stack || return
    zone="${LAN_DOMAIN:-lancache-ng.lan}"
    marke="$(ui_volume)/vm-marke" || { offen "Volume ui-data nicht gefunden"; return; }
    docker exec "${dns}" pdnsutil add-record "${zone}" vmtest A 192.0.2.77 >> "${FALL_DIR}/pruefungen.txt" 2>&1 \
        || { offen "pdnsutil add-record gescheitert; Zonenprobe nicht moeglich"; return; }
    printf 'vorher\n' > "${marke}"
    AUFRAEUM+=("rm -rf -- /root/p11-sicherungen")
    (umask 077 && mkdir -p /root/p11-sicherungen) || { fehler "Ablage fuer Sicherungen"; return; }
    for art in config full; do
        ablage="/root/p11-sicherungen/${art}"
        summe=$(sha256sum "${STACK}/.env")
        lauf -- bash "${SETUP}" backup "--${art}" --dest "${ablage}"
        pruefe "${art}: backup rc 0" rc_ist 0
        archiv=$(find "${ablage}" -maxdepth 1 -type f -name "lancache-ng-${art}-*" -print -quit)
        [[ -n "${archiv}" ]] || { fehler "${art}: kein Archiv"; return; }
        printf 'geaendert\n' > "${marke}"
        sed -i 's/^CACHE_MAX_GB=.*/CACHE_MAX_GB=7/;t;$a CACHE_MAX_GB=7' "${STACK}/.env" || { fehler "sed .env"; return; }
        docker exec "${dns}" pdnsutil delete-rrset "${zone}" vmtest A >> "${FALL_DIR}/pruefungen.txt" 2>&1 \
            || { fehler "${art}: Zone nicht aenderbar"; return; }
        lauf -- bash "${SETUP}" restore "${archiv}"
        pruefe "${art}: restore rc 0" rc_ist 0
        pruefe "${art}: gesund" warte_gesund 300
        danach=$(sha256sum "${STACK}/.env") || { fehler "sha256sum"; return; }
        pruefe "${art}: .env wie vorher" test "${danach}" = "${summe}"
        pruefe "${art}: Volume wie vorher" grep -x -q vorher "${marke}"
        pruefe "${art}: Zone wie vorher" dns_liefert "${IP_HTTP}" "vmtest.${zone}" 192.0.2.77
    done
}

# What: V016, channel change by install <channel>
# Why: code and images of the channel
_r15() {
    local ziel
    braucht_stack || return
    braucht KANAL2 || return
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL2}"
    pruefe "rc 0" rc_ist 0
    ziel=$(readlink "${WURZEL}/current") || { fehler "readlink current"; return; }
    pruefe "current zeigt auf ${KANAL2}" test "${ziel}" = "${KANAL2}"
    pruefe ".env nennt den Kanal" grep -q "^LANCACHE_IMAGE_CHANNEL=${KANAL2}\$" "${STACK}/.env"
    pruefe "Commit ist der Zielcommit" commit_ist "${ZIEL_COMMIT}"
    pruefe "gesund" warte_gesund 300
    offen "Kanalcommit ohne LANCACHE_SETUP_GIT_REF (passt zu git log) erst nach dem Merge pruefbar"
}

# What: 0 if no container mounts data below the default
# Why: all data must lie in the chosen folder
daten_nur_dort() {
    local quellen
    quellen=$(docker ps -aq | xargs -r docker inspect -f '{{range .Mounts}}{{println .Source}}{{end}}') || return 2
    printf '%s\n' "${quellen}"
    grep -q "^${R16_STATE_DIR}/" <<< "${quellen}" || return 1
    ! grep -E -q "^${WURZEL}/(cache|pdns|pdns-filter-state|kea|ca|ntp|syslog-ng)(/|\$)" <<< "${quellen}"
}

# What: V019, own data folder
# Why: all paths lie there
_r16() {
    local datei
    braucht_leer || return
    braucht R16_STATE_DIR || return
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    datei=$(antworten r16 'Data folder (not the install folder)' "${R16_STATE_DIR}")
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${datei}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
    pruefe "rc 0" rc_ist 0
    pruefe_commit
    pruefe "gesund" warte_gesund 300
    pruefe ".env nennt den Ordner" grep -q "^LANCACHE_STATE_DIR=${R16_STATE_DIR}\$" "${STACK}/.env"
    daten_nur_dort >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Datenpfade liegen dort" $?
    offen "eigener Installationsordner: der Assistent fragt nur nach dem Datenordner"
}

# What: 0 if no secret value of .env is in directory $1
# Why: the bundle goes into a public issue
ohne_geheimnisse() {
    local muster="${FALL_DIR}/.muster" treffer rc=0
    (umask 077 && sed -n -E 's/^[A-Z0-9_]*(TOKEN|_KEY|PASSWORD|HASH|SECRET|COMMUNITY)[A-Z0-9_]*=["'\'']?([^"'\'']{4,})["'\'']?$/\2/p' \
        "${STACK}/.env" > "${muster}") || return 2
    [[ -s "${muster}" ]] || { printf 'keine Vergleichswerte\n'; rm -f "${muster}"; return 2; }
    treffer=$(grep -r -l -F -f "${muster}" "$1") || rc=$?
    rm -f "${muster}" || return 2
    (( rc == 1 )) || { printf 'Treffer oder Fehler (rc %s): %s\n' "${rc}" "${treffer}"; return 1; }
}

# What: V035, debug and the issue bundle
# Why: no secrets and no change
_r17() {
    local archiv
    braucht_stack || return
    beobachte "${FALL_DIR}/vorher.txt"
    lauf -- bash "${SETUP}" debug
    pruefe "debug rc 0" rc_ist 0
    lauf -- bash "${SETUP}" create-logs-for-issue --dest "${FALL_DIR}/buendel"
    pruefe "create-logs-for-issue rc 0" rc_ist 0
    archiv=$(find "${FALL_DIR}/buendel" -maxdepth 1 -type f -name 'lancache-ng-issue-logs-*' -print -quit)
    [[ -n "${archiv}" ]] || { fehler "kein Archiv"; return; }
    mkdir -p "${FALL_DIR}/entpackt" || { fehler "mkdir"; return; }
    tar -xf "${archiv}" -C "${FALL_DIR}/entpackt" || { fehler "Entpacken"; return; }
    ohne_geheimnisse "${FALL_DIR}/entpackt" >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Archiv ohne Geheimnisse" $?
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container unveraendert" unveraendert container
    pruefe ".env unveraendert" unveraendert env
}

# What: V036, the old command spellings
# Why: they must act like the current command
_r18() {
    local antw
    braucht_stack || return
    antw=$(antworten ip-nein 'New HTTP mode IP' @default 'Apply changes?' n)
    beobachte "${FALL_DIR}/vorher.txt"
    lauf --answers "${antw}" -- bash "${SETUP}" update-ip
    pruefe "update-ip rc 0" rc_ist 0
    cp "${LAUF_LOG}" "${FALL_DIR}/heute.log"
    antw=$(antworten ip-nein2 'New HTTP mode IP' @default 'Apply changes?' n)
    lauf --answers "${antw}" -- bash "${SETUP}" --reconfigure
    pruefe "--reconfigure rc 0" rc_ist 0
    pruefe "gleiche Ausgabe wie update-ip" cmp "${FALL_DIR}/heute.log" "${LAUF_LOG}"
    lauf -- bash "${SETUP}" install-requirements-primary
    pruefe "install-requirements-primary rc 0" rc_ist 0
    lauf -- bash "${SETUP}" install-requirements-secondary
    pruefe "install-requirements-secondary rc 0" rc_ist 0
    beobachte "${FALL_DIR}/nachher.txt"
    pruefe "Container unveraendert" unveraendert container
    pruefe ".env unveraendert" unveraendert env
}

# What: 0 if compose reads the value of .env.local as is
# Why: quotes, blanks and $ must survive
compose_liest_wert() {
    local json
    json=$(bash "${SETUP}" compose "${STACK}" config --format json) || return 2
    VM_JSON="${json}" VM_SOLL="$1" python3 -I -c 'import json, os
dienste = json.loads(os.environ["VM_JSON"])["services"]
werte = [d.get("environment", {}).get("UI_AUTH_USER") for d in dienste.values()]
werte = [w.replace("$$", "$") for w in werte if w is not None]
raise SystemExit(0 if os.environ["VM_SOLL"] in werte else 1)'
}

# What: V025 and V026, special characters in .env.local
# Why: compose and setup.sh must read one value
_r19() {
    local wert="vm a \"b\" \$c"
    braucht_stack || return
    [[ ! -e "${STACK}/.env.local" ]] || { offen ".env.local existiert schon"; return; }
    AUFRAEUM+=("rm -f '${STACK}/.env.local'")
    printf "UI_AUTH_USER='%s'\n" "${wert}" > "${STACK}/.env.local" || { fehler ".env.local"; return; }
    compose_liest_wert "${wert}" >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "Compose liest den Wert unveraendert" $?
    rm -f "${STACK}/.env.local" || fehler ".env.local entfernen"
    offen "setup.sh gibt keinen Wert aus; seine Lesart desselben Werts ist nicht beobachtbar"
    offen "zwei gleichzeitige Schreiber (UI und update-ip) von Hand"
}

# What: 0 if the Admin UI answers without a login
# Why: reset-sign-in turns the sign-in off
ui_offen() {
    local code ende=$(( SECONDS + 120 ))
    until code=$(curl -s -o /dev/null -w '%{http_code}' "http://${IP_HTTP}:${UI_PORT:-8080}/") && [[ "${code}" = 200 ]]; do
        (( SECONDS < ende )) || { printf 'HTTP %s\n' "${code}"; return 1; }
        sleep 3 || return 2
    done
}

# What: reset-sign-in after a lockout
# Why: asks first, then the UI is open
_r20() {
    local antw
    braucht_stack || return
    antw=$(antworten aus 'Turn the Admin UI sign-in off now?' y)
    lauf --answers "${antw}" -- bash "${SETUP}" reset-sign-in
    pruefe "rc 0" rc_ist 0
    pruefe "Meldung" ausgabe_hat "Admin UI sign-in is off"
    pruefe "ALLOW_INSECURE_UI=true" grep -q '^ALLOW_INSECURE_UI=true$' "${STACK}/.env"
    ui_offen >> "${FALL_DIR}/pruefungen.txt" 2>&1
    melde "UI ohne Anmeldung" $?
    offen "neues Kennwort in der UI setzen und Anmeldung danach pruefen (Handarbeit)"
}

# What: V037 before the first start of the stack
# Why: a clear message is expected
_r21vor() {
    local antw s
    local -a teile
    braucht_leer || return
    antworten_install "${ANTWORTEN_DIR}/basis.tsv"
    antw=$(antworten r21 'Start now?' n)
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" --answers "${antw}" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
    pruefe "Installation ohne Start rc 0" rc_ist 0
    pruefe_commit
    for s in stack kea "dns ${LAN_DOMAIN:-lancache-ng.lan}"; do
        read -r -a teile <<< "${s}"
        lauf -- bash "${SETUP}" reset-to-last-known-good-config "${teile[@]}" --yes
        pruefe "${s}: rc != 0" rc_ungleich_null
        pruefe "${s}: Meldung" ausgabe_hat "✗"
    done
    offen "Klarheit der drei Meldungen von Hand lesen"
}

# What: V037 on the running stack
# Why: the rollback must reach a saved state
_r21nach() {
    braucht_stack || return
    pruefe "gesund" warte_gesund 120
    lauf -- bash "${SETUP}" reset-to-last-known-good-config stack --yes
    pruefe "stack: rc 0" rc_ist 0
    pruefe "gesund danach" warte_gesund 300
    offen "Rueckkehr zum Stand: vorher in der UI aendern und vergleichen; kea und dns <zone> mit vorhandenem Snapshot"
}

# What: opens case $1 and runs its body
# Why: one place maps names to snapshots
waehle() {
    case "$1" in
        NK) fall_anfang NK installiert; _nk ;;
        R1) fall_anfang R1 leer; _r1 ;;
        R2) fall_anfang R2 leer; _r2 ;;
        R3-vor) fall_anfang R3-vor installiert; _r3vor ;;
        R3-nach) fall_anfang R3-nach installiert; _r3nach ;;
        R4) fall_anfang R4 installiert; _r4 ;;
        R5) fall_anfang R5 installiert; _r5 ;;
        R6) fall_anfang R6 alt; _r6 ;;
        R7) fall_anfang R7 alt; _r7 ;;
        R8-pull-INT) fall_anfang R8-pull-INT alt; _r8 pull INT ;;
        R8-pull-TERM) fall_anfang R8-pull-TERM alt; _r8 pull TERM ;;
        R8-start-INT) fall_anfang R8-start-INT alt; _r8 start INT ;;
        R8-start-TERM) fall_anfang R8-start-TERM alt; _r8 start TERM ;;
        R8-rueckweg-INT) fall_anfang R8-rueckweg-INT alt; _r8 rueckweg INT ;;
        R8-rueckweg-TERM) fall_anfang R8-rueckweg-TERM alt; _r8 rueckweg TERM ;;
        R9) fall_anfang R9 alt; _r9 ;;
        R10-clone) fall_anfang R10-clone alt; _r10 github.com "Failed to refresh repository metadata" ;;
        R10-pull) fall_anfang R10-pull alt; _r10 ghcr.io "127.0.0.9" "[::1]:443" ;;
        R11-voll) fall_anfang R11-voll alt; _r11voll ;;
        R11-ro) fall_anfang R11-ro alt; _r11ro ;;
        R12) fall_anfang R12 installiert; _r12 ;;
        R13) fall_anfang R13 installiert; _r13 ;;
        R14) fall_anfang R14 installiert; _r14 ;;
        R15) fall_anfang R15 installiert; _r15 ;;
        R16) fall_anfang R16 leer; _r16 ;;
        R17) fall_anfang R17 installiert; _r17 ;;
        R18) fall_anfang R18 installiert; _r18 ;;
        R19) fall_anfang R19 installiert; _r19 ;;
        R20) fall_anfang R20 installiert; _r20 ;;
        R21-vor) fall_anfang R21-vor leer; _r21vor ;;
        R21-nach) fall_anfang R21-nach installiert; _r21nach ;;
        *) printf 'Unbekannter Fall: %s\n' "$1" >&2; exit 2 ;;
    esac
}

hauptprogramm "$@"
