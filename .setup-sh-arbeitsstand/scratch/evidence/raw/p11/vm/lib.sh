# shellcheck shell=bash
# What: shared observation, driver and protocol code
# Why: all case groups must judge the same way
set -uo pipefail
[[ -f /root/WEGWERF-VM ]] || { printf 'Abbruch: /root/WEGWERF-VM fehlt.\n' >&2; exit 3; }
(( EUID == 0 )) || { printf 'Abbruch: als root starten.\n' >&2; exit 3; }
export LANG=C LC_ALL=C

# What: every value werte.env may set, empty at first
# Why: an unset value means not run
: "${VM:=}" "${ZIEL_COMMIT:=}" "${ZIEL_IMAGE_TAG:=}" "${KANAL:=}"
: "${KANAL2:=}" "${PROTO_ROOT:=}" "${IP_HTTP:=}" "${IP_HTTPS:=}"
: "${IP_NEU:=}" "${IP_ANDERE_VM:=}" "${TESTNUTZER:=}" "${CDN_NAME:=}"
: "${CDN_TEST_URL:=}" "${LAN_DOMAIN:=}" "${CACHE_GB:=}" "${UI_PORT:=}"
: "${DNS_GUT:=}" "${DNS_GUT_NAME:=}" "${DNS_GUT_ERWARTET:=}" "${DNS_FALSCH:=}"
: "${FREMD_DHCP_LAEUFT:=}" "${FREMD_DHCP_IP:=}" "${DHCP_SUBNET:=}" "${DHCP_GATEWAY:=}"
: "${DHCP_VON:=}" "${DHCP_BIS:=}" "${R16_STATE_DIR:=}" "${PRIMARY_URL:=}"
: "${PRIMARY_IP:=}" "${PRIMARY_TOKEN:=}" "${SECONDARY_NAME:=}" "${SECONDARY_IP:=}"
: "${PRIMARY_AUS:=}" "${S5_SCHLUESSEL_NEU:=}" "${S7_D_SECONDARY_AUS:=}" "${ALT_SEC_ELTERN:=}"
: "${QUICKSTART_DIR:=}" "${LEASE_DATEI_ALT:=}" "${LEASE_DATEI_NEU:=}" "${FAELLE:=}"
SKRIPTDIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 3
WERTE="${WERTE:-${SKRIPTDIR}/werte.env}"
[[ -f "${WERTE}" ]] || { printf 'Abbruch: %s fehlt.\n' "${WERTE}" >&2; exit 3; }
# shellcheck source=/dev/null
source "${WERTE}" || exit 3
for _pflicht in VM ZIEL_COMMIT KANAL PROTO_ROOT; do
    [[ -n "${!_pflicht:-}" ]] || { printf 'Abbruch: %s ist in werte.env leer.\n' "${_pflicht}" >&2; exit 3; }
done
[[ "${ZIEL_COMMIT}" =~ ^[0-9a-f]{40}$ ]] || { printf 'Abbruch: ZIEL_COMMIT braucht 40 Hexzeichen.\n' >&2; exit 3; }

WURZEL=/opt/lancache-ng
STACK="${WURZEL}/current/deploy/prod"
SETUP="${WURZEL}/current/setup.sh"
export SICHERUNGEN=/var/backups/lancache-ng
SETUP_URL="https://raw.githubusercontent.com/wiki-mod/lancache-ng/${ZIEL_COMMIT}/setup.sh"
CDN_NAME="${CDN_NAME:-content1.steampowered.com}"
CACHE_GB="${CACHE_GB:-5}"
ANTWORTEN_DIR="${PROTO_ROOT}/antworten"
mkdir -p -- "${PROTO_ROOT}" "${ANTWORTEN_DIR}" || exit 3
chmod 700 -- "${PROTO_ROOT}" || exit 3

# What: the variables that pin the code under test
# Why: without them the channel code runs, not the commit
if [[ -n "${ZIEL_IMAGE_TAG:-}" ]]; then
    ZIELENV=("LANCACHE_IMAGE_TAG=${ZIEL_IMAGE_TAG}" "LANCACHE_SETUP_GIT_REF=${ZIEL_IMAGE_TAG#sha-}")
else
    ZIELENV=("LANCACHE_SETUP_GIT_REF=${ZIEL_COMMIT}")
fi

FALL="" FALL_DIR="" AUFRAEUM=() STROM_PIDS=()

# What: the pseudo terminal driver of the setup runs
# Why: setup.sh asks on /dev/tty; secrets leave the log
TREIBER=$(cat <<'PY'
import glob, os, pty, re, select, signal, subprocess, sys, time

def opts(argv):
    o = {"answers": [], "signal": [], "exec": [], "senv": [], "sglob": [], "remove": [],
         "tty": True, "timeout": 2400}
    i = 0
    while argv[i] != "--":
        a = argv[i]
        if a == "--no-tty":
            o["tty"] = False; i += 1
        elif a in ("--signal-on", "--exec-on"):
            o[a[2:-3]].append([argv[i + 1], argv[i + 2], False]); i += 3
        elif a == "--answers":
            o["answers"].append(argv[i + 1]); i += 2
        elif a == "--secret-env":
            o["senv"].append(argv[i + 1]); i += 2
        elif a == "--secret-glob":
            o["sglob"].append(argv[i + 1]); i += 2
        elif a == "--remove-after":
            o["remove"].append(argv[i + 1]); i += 2
        elif a == "--timeout":
            o["timeout"] = int(argv[i + 1]); i += 2
        else:
            o[a[2:]] = argv[i + 1]; i += 2
    o["cmd"] = argv[i + 1:]
    return o

def load(files):
    queues = {}
    for name in files:
        fresh = {}
        with open(name, encoding="utf-8") as fh:
            for line in fh:
                line = line.rstrip("\n")
                if line and not line.startswith("#"):
                    key, value = line.split("\t", 1)
                    fresh.setdefault(key, []).append(value)
        queues.update(fresh)
    return queues

def clean(raw):
    text = raw.decode("utf-8", "replace")
    return re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", text).replace("\r", "")

def redact(text, o):
    values = set()
    for name in o["senv"]:
        values.add(os.environ.get(name, ""))
    for pattern in o["sglob"]:
        for path in glob.glob(pattern):
            if os.path.isfile(path):
                with open(path, encoding="utf-8", errors="replace") as fh:
                    for line in fh:
                        m = re.match(r"^\s*(?:export\s+)?[A-Z0-9_]*(?:TOKEN|_KEY|PASSWORD|HASH|SECRET|COMMUNITY)[A-Z0-9_]*=(.*)$", line.rstrip("\n"))
                        if m:
                            values.add(m.group(1).strip().strip("\"'"))
    text = re.sub(r"(Password:\s+)\S+", r"\1<geschwaerzt>", text)
    text = re.sub(r"(Secondary DNS token:\s*)\S+", r"\1<geschwaerzt>", text)
    text = re.sub(r"(--token[ =])\S+", r"\1<geschwaerzt>", text)
    for value in sorted(values, key=len, reverse=True):
        if len(value) >= 4 and value not in ("true", "false"):
            text = text.replace(value, "<geschwaerzt>")
    return text

def main():
    o = opts(sys.argv[1:])
    queues = load(o["answers"])
    out = bytearray()
    state, fired, rc = "ok", 0, None
    deadline = time.time() + o["timeout"]
    if o["tty"]:
        pid, fd = pty.fork()
        if pid == 0:
            os.execvp(o["cmd"][0], o["cmd"])
    else:
        proc = subprocess.Popen(o["cmd"], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, start_new_session=True)
        pid, fd = proc.pid, proc.stdout.fileno()
    answered = -1
    while True:
        if time.time() > deadline:
            state = "zeitablauf"
            break
        ready, _, _ = select.select([fd], [], [], 1.0)
        if not ready:
            continue
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        out += chunk
        text = clean(bytes(out))
        for hook in o["signal"]:
            if not hook[2] and hook[0] in text:
                hook[2] = True; fired += 1
                if hook[1] == "INT" and o["tty"]:
                    os.write(fd, b"\x03")
                else:
                    os.kill(pid, getattr(signal, "SIG" + hook[1]))
        for hook in o["exec"]:
            if not hook[2] and hook[0] in text:
                hook[2] = True; fired += 1
                res = subprocess.run(["bash", "-c", hook[1]], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                out += b"\n[HAKEN rc=%d] " % res.returncode + res.stdout + b"\n"
                if res.returncode != 0:
                    state = "haken-fehler"
                text = clean(bytes(out))
        tail = text.split("\n")[-1]
        m = re.match(r"^ {2}(.*) \[([^\]]*)\]: $", tail)
        if o["tty"] and m and len(out) != answered:
            prompt = m.group(1)
            keys = [k for k in queues if prompt.startswith(k)]
            if not keys:
                state = "unbekannte-frage: " + prompt
                break
            queue = queues[max(keys, key=len)]
            if not queue:
                state = "antworten-aufgebraucht: " + prompt
                break
            value = queue[0] if queue[0].startswith("*") else queue.pop(0)
            value = value[1:] if value.startswith("*") else value
            if value == "@default":
                data = b"\n"
            elif value == "@eof":
                data = b"\x04"
            elif value.startswith("@env:"):
                data = os.environ[value[5:]].encode() + b"\n"
            else:
                data = value.encode() + b"\n"
            answered = len(out)
            os.write(fd, data)
    if state.split(":")[0] in ("zeitablauf", "unbekannte-frage", "antworten-aufgebraucht"):
        os.kill(pid, signal.SIGKILL)
    _, status = os.waitpid(pid, 0)
    rc = os.WEXITSTATUS(status) if os.WIFEXITED(status) else 128 + os.WTERMSIG(status)
    for path in o["remove"]:
        if os.path.exists(path):
            os.remove(path)
    with open(o["log"], "w", encoding="utf-8") as fh:
        fh.write(redact(clean(bytes(out)), o))
    with open(o["status"], "w", encoding="utf-8") as fh:
        fh.write("%d\n%d\n%s\n" % (rc, fired, redact(state, o)))

main()
PY
) || exit 3

export LAUF_MARKEN=0
LAUF_RC="" LAUF_LOG="" LAUF_NR=0

# What: runs a command under the driver; keeps the log
# Why: every action is recorded with its real exit status
lauf() {
    local -a schalter=() befehl=()
    local status aktion
    while [[ $# -gt 0 && "$1" != -- ]]; do schalter+=("$1"); shift; done
    shift
    befehl=("$@")
    LAUF_NR=$(( LAUF_NR + 1 ))
    LAUF_LOG="${FALL_DIR}/lauf-${LAUF_NR}.log"
    status="${FALL_DIR}/lauf-${LAUF_NR}.status"
    printf -v aktion '%q ' "${befehl[@]}"
    [[ -z "${PRIMARY_TOKEN:-}" ]] || aktion="${aktion//"${PRIMARY_TOKEN}"/<geschwaerzt>}"
    printf 'Aktion %s: %s\n' "${LAUF_NR}" "${aktion}" >> "${FALL_DIR}/protokoll.txt"
    export PRIMARY_TOKEN="${PRIMARY_TOKEN:-}"
    if ! python3 -I -c "${TREIBER}" --log "${LAUF_LOG}" --status "${status}" \
        --secret-env PRIMARY_TOKEN \
        --secret-glob "${WURZEL}/*/deploy/prod/.env*" --secret-glob "${WURZEL}/deploy/prod/.env*" \
        --secret-glob "${WURZEL}/secondary/.env*" \
        --secret-glob "${QUICKSTART_DIR:-/nicht-gesetzt}/.env*" \
        --secret-glob "${R16_STATE_DIR:-/nicht-gesetzt}/secondary/.env*" \
        "${schalter[@]}" -- "${befehl[@]}"; then
        LAUF_RC=255 LAUF_MARKEN=0
        fehler "Treiber in Lauf ${LAUF_NR} gescheitert"
        return 1
    fi
    local treiber_stand
    { read -r LAUF_RC; read -r LAUF_MARKEN; read -r treiber_stand; } < "${status}" || return 1
    printf 'rc %s: %s, Treiber: %s, Ausgabe: %s\n' "${LAUF_NR}" "${LAUF_RC}" "${treiber_stand}" "${LAUF_LOG##*/}" \
        >> "${FALL_DIR}/protokoll.txt"
    [[ "${treiber_stand}" = ok ]] || fehler "Lauf ${LAUF_NR}: ${treiber_stand}"
}

# What: adds one failed finding to the case
# Why: every failure stays visible in the protocol
fehler() { FAELLE_FEHLER=$(( FAELLE_FEHLER + 1 )); printf 'FEHLER %s\n' "$*" | tee -a "${FALL_DIR}/protokoll.txt"; }

# What: counts check $1 with exit status $2
# Why: OK only for checks that really ran
melde() {
    local text="$1" rc="$2"
    PRUEFUNGEN=$(( PRUEFUNGEN + 1 ))
    if (( rc == 0 )); then
        printf 'OK %s\n' "${text}" | tee -a "${FALL_DIR}/protokoll.txt"
    else
        fehler "${text} (rc ${rc})"
    fi
}

# What: runs $2.. as one check named $1
# Why: output of the check goes to its own file
pruefe() {
    local text="$1" rc=0
    shift
    "$@" >> "${FALL_DIR}/pruefungen.txt" 2>&1 || rc=$?
    melde "${text}" "${rc}"
}

# What: notes a part nobody or nothing checked
# Why: such a case must never end as OK
offen() { OFFEN+=("$*"); printf 'OFFEN %s\n' "$*" | tee -a "${FALL_DIR}/protokoll.txt"; }

# What: 0 if all named values are set, else notes why
# Why: a missing value means not run, never passed
braucht() {
    local name fehlt=0
    for name in "$@"; do
        [[ -n "${!name:-}" ]] || { offen "Wert ${name} fehlt in werte.env"; fehlt=1; }
    done
    return "${fehlt}"
}

# What: 0 if this VM is $1 (D or A)
# Why: a case bound to one system must not pass elsewhere
nur_vm() { [[ "${VM}" = "$1" ]] || { offen "Fall nur auf VM $1, hier ${VM}"; return 1; }; }

# What: 0 if a stack is installed under current
# Why: cases start from a named snapshot state
braucht_stack() { [[ -f "${SETUP}" && -f "${STACK}/.env" ]] || { offen "Vorbedingung: installierter Primary fehlt"; return 1; }; }

# What: 0 if nothing of LanCache-NG is on this host
# Why: snapshot leer cases need an untouched host
braucht_leer() {
    [[ ! -e "${WURZEL}" ]] || { offen "Vorbedingung Snapshot leer: ${WURZEL} existiert"; return 1; }
    ! command -v docker > /dev/null || { offen "Vorbedingung Snapshot leer: Docker ist installiert"; return 1; }
}

# What: the .env files whose keys and sums are compared
# Why: values of .env never enter a protocol
env_dateien() {
    local f
    for f in "${WURZEL}"/*/deploy/prod/.env "${WURZEL}"/*/deploy/prod/.env.local \
        "${WURZEL}"/deploy/prod/.env "${WURZEL}"/secondary/.env "${WURZEL}"/secondary/.env.local; do
        [[ ! -f "${f}" || -L "${f%/deploy/prod/*}" ]] || printf '%s\n' "${f}"
    done
}

# What: writes the state of section 2 into file $1
# Why: before and after are compared per section
beobachte() {
    local ziel="$1" namen f dateien
    dateien=$(env_dateien)
    {
        printf '== container\n'
        if command -v docker > /dev/null; then
            if namen=$(docker ps -a --format '{{.Names}}'); then
                [[ -z "${namen}" ]] || sort <<< "${namen}" | xargs -r docker inspect -f \
                    '{{.Name}} {{.Id}} {{.State.StartedAt}} {{.RestartCount}} {{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{end}}' \
                    || printf 'BEOBACHTUNG-FEHLER inspect\n'
            else
                printf 'BEOBACHTUNG-FEHLER docker ps\n'
            fi
        else
            printf 'docker: nicht installiert\n'
        fi
        printf '== current\n'
        if [[ -L "${WURZEL}/current" ]]; then readlink "${WURZEL}/current"; else printf 'kein Link\n'; fi
        printf '== wurzel\n'
        if [[ -d "${WURZEL}" ]]; then ls -A "${WURZEL}" || printf 'BEOBACHTUNG-FEHLER ls\n'; else printf 'fehlt\n'; fi
        printf '== env\n'
        while IFS= read -r f; do
            [[ -n "${f}" ]] || continue
            sha256sum "${f}" || printf 'BEOBACHTUNG-FEHLER sha256sum\n'
            sed -n 's/^\([A-Za-z_][A-Za-z0-9_]*\)=.*/\1/p' "${f}" | sort || printf 'BEOBACHTUNG-FEHLER keys\n'
        done <<< "${dateien}"
        printf '== volumes\n'
        if command -v docker > /dev/null; then
            docker volume ls -q | sort || printf 'BEOBACHTUNG-FEHLER volume ls\n'
        else
            printf 'docker: nicht installiert\n'
        fi
        printf '== units\n'
        units_stand
    } > "${ziel}" 2>&1
}

# What: unit state of systemd or OpenRC
# Why: each init system has its own tool
units_stand() {
    local u zustand
    if [[ -d /run/systemd/system ]]; then
        systemctl list-unit-files 'lancache*' --no-legend --no-pager || printf 'keine lancache-Unit-Dateien\n'
        for u in lancache.service lancache-converge.timer lancache-auto-update.timer; do
            zustand=$(systemctl is-active "${u}" 2>&1)
            printf '%s %s\n' "${u}" "${zustand}"
        done
    elif command -v rc-status > /dev/null; then
        rc-status -a || printf 'BEOBACHTUNG-FEHLER rc-status\n'
        rc-update show default || printf 'BEOBACHTUNG-FEHLER rc-update\n'
    else
        printf 'BEOBACHTUNG-FEHLER weder systemd noch OpenRC\n'
    fi
}

# What: prints section $2 of observation file $1
# Why: each comparison looks at one kind of state
abschnitt() { awk -v s="== $2" '$0 == s { an = 1; next } /^== / { an = 0 } an' "$1"; }

# What: 0 if section $1 is the same before and after
# Why: proves that nothing changed there
unveraendert() {
    local a b
    a=$(abschnitt "${FALL_DIR}/vorher.txt" "$1") || return 2
    b=$(abschnitt "${FALL_DIR}/nachher.txt" "$1") || return 2
    [[ "$1" != container ]] || {
        a=$(awk '{ print $1, $2, $3, $4 }' <<< "${a}") || return 2
        b=$(awk '{ print $1, $2, $3, $4 }' <<< "${b}") || return 2
    }
    [[ "${a}" = "${b}" ]] || { printf 'vorher:\n%s\nnachher:\n%s\n' "${a}" "${b}"; return 1; }
}

# What: checks that the product state did not change
# Why: every abort case expects an untouched product
pruefe_nichts_geaendert() {
    beobachte "${FALL_DIR}/nachher.txt"
    local teil
    for teil in container current wurzel env volumes; do
        pruefe "unveraendert: ${teil}" unveraendert "${teil}"
    done
}

# What: 0 if the log of the last run holds text $1
# Why: messages are compared as fixed text
ausgabe_hat() { grep -F -q -- "$1" "${LAUF_LOG}"; }
ausgabe_ohne() { ! grep -F -q -- "$1" "${LAUF_LOG}"; }
rc_ist() { [[ "${LAUF_RC}" = "$1" ]] || { printf 'rc=%s\n' "${LAUF_RC}"; return 1; }; }
rc_ungleich_null() { [[ "${LAUF_RC}" != 0 ]]; }

# What: 0 if the installed code is commit $1
# Why: a run of other code proves nothing about the PR
commit_ist() {
    local head
    head=$(git -C "${WURZEL}/current" rev-parse HEAD) || return 2
    [[ "${head}" = "$1" ]] || { printf 'HEAD=%s erwartet=%s\n' "${head}" "$1"; return 1; }
}

# What: one check: installed code is the target commit
# Why: every install, update and join must prove it
pruefe_commit() { pruefe "Commit ist der Zielcommit" commit_ist "${ZIEL_COMMIT}"; }

# What: 0 if the log holds one of the given texts
# Why: an error must come from the injected fault
ausgabe_hat_eins() {
    local text
    for text in "$@"; do
        ! grep -F -q -- "${text}" "${LAUF_LOG}" || return 0
    done
    return 1
}

# What: 0 if the containers of this role run healthy
# Why: a cleanly stopped stack must not count as healthy
alle_gesund() {
    local namen name zeile dienst
    local -a soll=(services proxy dns ui)
    [[ ! -f "${WURZEL}/secondary/.env" ]] || soll=(dns)
    namen=$(docker ps -a --format '{{.Names}}' --filter name=LanCache-NG) || return 2
    for dienst in "${soll[@]}"; do
        grep -x -F -q "LanCache-NG-${dienst}" <<< "${namen}" || { printf 'fehlt: %s\n' "${dienst}"; return 1; }
    done
    while IFS= read -r name; do
        zeile=$(docker inspect -f '{{.State.Status}} {{.State.ExitCode}} {{if .State.Health}}{{.State.Health.Status}}{{end}}' "${name}") || return 2
        case "${zeile}" in
            'running 0 healthy' | 'running 0 ') ;;
            'created '* | 'exited 0 '*) [[ "${name}" = *-dhcp ]] || { printf '%s: %s\n' "${name}" "${zeile}"; return 1; } ;;
            *) printf '%s: %s\n' "${name}" "${zeile}"; return 1 ;;
        esac
    done <<< "${namen}"
}

# What: waits up to $1 s for a healthy stack
# Why: health checks need a while after a start
warte_gesund() {
    local ende=$(( SECONDS + ${1:-300} ))
    until alle_gesund > "${FALL_DIR}/gesund.txt"; do
        (( SECONDS < ende )) || { cat "${FALL_DIR}/gesund.txt"; return 1; }
        sleep 5 || return 2
    done
}

# What: 0 if the DNS at $1 answers $2 with address $3
# Why: proves where clients are sent
dns_liefert() {
    local antwort
    antwort=$(dig +short +time=3 +tries=2 "@$1" "$2" A) || return 2
    grep -x -F -q -- "$3" <<< "${antwort}" || { printf 'Antwort: %s\n' "${antwort}"; return 1; }
}

# What: starts event and DNS streams against IP $1
# Why: interruptions show only while a case runs
strom_start() {
    local ip="$1"
    if ! command -v docker > /dev/null || ! command -v dig > /dev/null; then
        offen "Stroeme nicht gestartet: docker oder dig fehlt"
        return 1
    fi
    docker events --filter type=container --format '{{.Time}} {{.Action}} {{.Actor.Attributes.name}}' \
        > "${FALL_DIR}/ereignisse.txt" 2>&1 &
    STROM_PIDS+=("$!")
    (
        while :; do
            if antwort=$(dig +short +time=1 +tries=1 "@${ip}" "${CDN_NAME}" A) && [[ -n "${antwort}" ]]; then
                jetzt=$(date +%s); printf '%s ok\n' "${jetzt}"
            else
                jetzt=$(date +%s); printf '%s LUECKE\n' "${jetzt}"
            fi
            sleep 1
        done
    ) > "${FALL_DIR}/dns-schleife.txt" 2>&1 &
    STROM_PIDS+=("$!")
}

# What: stops the streams of the case
# Why: they must not outlive it
strom_stop() {
    local pid
    for pid in "${STROM_PIDS[@]}"; do
        if kill -0 "${pid}" 2> /dev/null; then
            kill "${pid}" || fehler "Strom ${pid} liess sich nicht beenden"
            wait "${pid}"
        else
            fehler "Strom ${pid} lief nicht bis zum Ende"
        fi
    done
    STROM_PIDS=()
}

# What: 0 if the DNS loop ran and showed no gap
# Why: an empty loop proves nothing
keine_luecke() {
    grep -q ' ok$' "${FALL_DIR}/dns-schleife.txt" && ! grep -q LUECKE "${FALL_DIR}/dns-schleife.txt"
}

# What: checks "no interruption" with its own control
# Why: valid only after the control saw a real restart
pruefe_keine_unterbrechung() {
    if [[ -f "${PROTO_ROOT}/negativkontrolle-${VM}.ok" ]]; then
        pruefe "DNS-Schleife ohne Luecke" keine_luecke
    else
        offen "Negativkontrolle auf VM ${VM} nicht bestanden; keine Aussage zur Unterbrechung"
    fi
}

# What: a restart by hand must show in both streams
# Why: else "no interruption" means nothing
negativkontrolle() {
    local ip="$1" dns="LanCache-NG-dns"
    strom_start "${ip}" || return 1
    sleep 5
    docker restart "${dns}" >> "${FALL_DIR}/pruefungen.txt" || fehler "docker restart ${dns}"
    sleep 20
    strom_stop
    pruefe "Ereignisliste zeigt den Neustart" grep -F -q "restart ${dns}" "${FALL_DIR}/ereignisse.txt"
    pruefe "DNS-Schleife zeigt eine Luecke" grep -q LUECKE "${FALL_DIR}/dns-schleife.txt"
    if (( FAELLE_FEHLER == 0 )); then
        : > "${PROTO_ROOT}/negativkontrolle-${VM}.ok" || fehler "Merker nicht geschrieben"
    fi
}

# What: writes versions and fixed facts of the case
# Why: a protocol without them does not count
kopf() {
    local v kern
    kern=$(uname -r) || kern="unbekannt"
    printf 'Fall: %s\nZielcommit: %s\nImage-Tag: %s\nVM: %s\nSnapshot: %s\n' \
        "${FALL}" "${ZIEL_COMMIT}" "${ZIEL_IMAGE_TAG:-keiner}" "${VM}" "$1"
    printf 'Kernel: %s\nbash: %s\n' "${kern}" "${BASH_VERSION}"
    if command -v docker > /dev/null; then
        v=$(docker version --format '{{.Server.Version}}' 2>&1)
        printf 'Docker: %s\n' "${v}"
        v=$(docker compose version --short 2>&1)
        printf 'Compose: %s\n' "${v}"
    else
        printf 'Docker: nicht installiert\n'
    fi
}

# What: opens case $1 from snapshot $2
# Why: one frame gives every case the same protocol
fall_anfang() {
    FALL="$1"
    FALL_DIR="${PROTO_ROOT}/${FALL}-${VM}"
    local jetzt
    jetzt=$(date +%s) || exit 3
    [[ ! -e "${FALL_DIR}" ]] || mv -- "${FALL_DIR}" "${FALL_DIR}.alt-${jetzt}" || exit 3
    mkdir -p -- "${FALL_DIR}" || exit 3
    FAELLE_FEHLER=0 PRUEFUNGEN=0 OFFEN=() LAUF_NR=0
    printf 'NICHT GELAUFEN (abgebrochen)\n' > "${FALL_DIR}/ergebnis" || exit 3
    kopf "$2" > "${FALL_DIR}/protokoll.txt"
    : > /root/marke || exit 3
    beobachte "${FALL_DIR}/vorher.txt"
}

# What: writes the comparison and the result of the case
# Why: OK needs checks, no failure and no open part
fall_ende() {
    local ergebnis grund="" diff_rc=0
    ruecknahme
    beobachte "${FALL_DIR}/nachher.txt"
    if [[ -d "${WURZEL}" ]]; then
        find "${WURZEL}" /etc -xdev -newer /root/marke -type f | sort > "${FALL_DIR}/neuer.txt" || fehler "find"
    else
        find /etc -xdev -newer /root/marke -type f | sort > "${FALL_DIR}/neuer.txt" || fehler "find"
    fi
    diff -u "${FALL_DIR}/vorher.txt" "${FALL_DIR}/nachher.txt" > "${FALL_DIR}/vergleich.diff" || diff_rc=$?
    (( diff_rc <= 1 )) || fehler "diff rc ${diff_rc}"
    ! grep -q BEOBACHTUNG-FEHLER "${FALL_DIR}/vorher.txt" "${FALL_DIR}/nachher.txt" || offen "Beobachtung unvollstaendig"
    if (( FAELLE_FEHLER > 0 )); then
        ergebnis=FEHLER GESAMT_FEHLER=1
    elif (( PRUEFUNGEN == 0 || ${#OFFEN[@]} > 0 )); then
        ergebnis="NICHT GELAUFEN" GESAMT_OFFEN=1
        grund=" (${OFFEN[*]:-keine Pruefung}; bestandene Pruefungen: ${PRUEFUNGEN})"
    else
        ergebnis=OK
    fi
    printf '%s%s\n' "${ergebnis}" "${grund}" > "${FALL_DIR}/ergebnis"
    printf 'Ergebnis %s: %s%s\n' "${FALL}" "${ergebnis}" "${grund}" | tee -a "${FALL_DIR}/protokoll.txt"
}

GESAMT_FEHLER=0 GESAMT_OFFEN=0

# What: undoes injected faults, newest first
# Why: the next case must not inherit a fault
ruecknahme() {
    local i
    for (( i = ${#AUFRAEUM[@]} - 1; i >= 0; i-- )); do
        bash -c "${AUFRAEUM[i]}" || fehler "Ruecknahme: ${AUFRAEUM[i]}"
    done
    AUFRAEUM=()
}

# What: stops streams and undoes faults after an abort
# Why: a fault must not stay on the host
aufraeumen() {
    local rc=$?
    [[ "${#STROM_PIDS[@]}" -eq 0 ]] || strom_stop
    [[ "${#AUFRAEUM[@]}" -eq 0 ]] || ruecknahme
    return "${rc}"
}
trap aufraeumen EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# What: runs the cases named on the command line
# Why: snapshots and reboots lie between cases
hauptprogramm() {
    local id
    if [[ $# -eq 0 ]]; then
        printf 'Aufruf: bash %s <Fall> ...\nFaelle: %s\n' "$0" "${FAELLE}"
        exit 2
    fi
    command -v python3 > /dev/null || { printf 'Abbruch: python3 fehlt.\n' >&2; exit 3; }
    for id in "$@"; do
        [[ " ${FAELLE} " = *" ${id} "* ]] || { printf 'Unbekannter Fall: %s\n' "${id}" >&2; exit 2; }
    done
    for id in "$@"; do
        waehle "${id}"
        fall_ende
    done
    (( GESAMT_FEHLER == 0 )) || exit 1
    (( GESAMT_OFFEN == 0 )) || exit 2
    exit 0
}

# What: writes the answers of a plain install to file $1
# Why: texts are the prompts of setup.sh, start of line
antworten_install() {
    local ziel="$1"
    printf '%s\t%s\n' \
        'Release channel [' "${KANAL}" \
        'Install from ' y \
        'Overwrite?' y \
        'Move them to ' n \
        'Server IP (HTTP mode)' "${IP_HTTP}" \
        'Enable HTTPS mode?' n \
        'Data folder (not the install folder)' @default \
        'Cache directory (absolute path)' @default \
        'Cache size in GiB' "${CACHE_GB:-5}" \
        'RAM for the cache index in MB' @default \
        'Enable scheduled automatic updates?' y \
        'LAN domain' @default \
        'Additional LAN domains' @default \
        'DHCP mode (' off \
        'Answer private reverse lookups locally?' @default \
        'Use an external DNS server?' n \
        'Enable LanCache-NG-NTP?' @default \
        'Protect Admin-UI with password?' y \
        'Username' @default \
        'Add now?' '*y' \
        'Change it and restart Docker now?' '*y' \
        'Start now?' y > "${ziel}"
}

# What: the answer file for one case: base plus changes
# Why: a case names only the answers it changes
antworten() {
    local ziel="${ANTWORTEN_DIR}/${FALL}-$1.tsv"
    shift
    : > "${ziel}" || return 1
    [[ $# -eq 0 ]] || printf '%s\t%s\n' "$@" > "${ziel}"
    printf '%s\n' "${ziel}"
}

# What: the curl | bash call of setup.sh with arguments
# Why: the same one-liner an operator types
EINZEILER="curl -fsSL \"\$0\" | bash -s -- \"\$@\""

# What: installs the target code with the given answers
# Why: many cases start with an install
installiere() {
    antworten_install "${ANTWORTEN_DIR}/basis.tsv" || return 1
    lauf --answers "${ANTWORTEN_DIR}/basis.tsv" -- \
        env "${ZIELENV[@]}" bash -c "${EINZEILER}" "${SETUP_URL}" install "${KANAL}"
}
