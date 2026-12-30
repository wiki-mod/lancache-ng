#!/bin/bash
# LanCache-NG (https://github.com/wiki-mod/lancache-ng)
# SPDX-License-Identifier: AGPL-3.0-or-later
# What: lifecycle CLI; subcommands dispatched at file end
# Why: one customer file for install and every later change
# From: Issue #1683 | PR #1858

# What: stop under a non-bash shell with a clear hint
# Why: sh or dash fails later with cryptic syntax errors
# From: Issue #1683 | PR #1980
if test -z "${BASH_VERSION:-}"; then
    echo "setup.sh needs bash: run it as ./setup.sh or bash setup.sh." >&2
    exit 1
fi
# What: unset names stop setup; a pipe fails with any part
# Why: each command names its failure; set -e misses some
# From: Issue #1683 | PR #2017
set -uo pipefail
# What: a fixed C locale for every tool this script calls
# Why: parsed tool output must not change with the host
# From: Issue #1683 | PR #2017
export LANG=C LC_ALL=C
# What: a fixed umask for every file and folder made here
# Why: containers must read them; nobody else may write
# From: Issue #1683 | PR #2020
umask 022 || exit $?

# What: directory of this setup.sh; /dev/null from a pipe
# Why: no path built on it may exist when run from a pipe
# From: Issue #1683 | PR #2017
SCRIPT_DIR=/dev/null
if [[ -f "${BASH_SOURCE[0]:-}" ]]; then
    SCRIPT_DIR=$(dirname -- "${BASH_SOURCE[0]}") || exit $?
    SCRIPT_DIR=$(cd -- "${SCRIPT_DIR}" && pwd) || exit $?
fi
# What: the units this script manages
# Why: one owner for every unit name
# From: Issue #1683 | PR #1858
STACK_UNIT="lancache.service"
CONVERGE_SERVICE_UNIT="lancache-converge.service"
CONVERGE_TIMER_UNIT="lancache-converge.timer"
# What: the units every install enables and starts
# Why: enable, start and the start hint name one list
# From: Issue #1683
STACK_UNITS=("${STACK_UNIT}" "${CONVERGE_TIMER_UNIT}")
AUTO_UPDATE_SERVICE_UNIT="lancache-auto-update.service"
AUTO_UPDATE_TIMER_UNIT="lancache-auto-update.timer"
DOCKER_UNIT="docker.service"
# What: the OpenRC services that stand for those units
# Why: Alpine has no systemd; one loop service per timer
# From: Issue #1683 | PR #1858
OPENRC_STACK_SERVICE="lancache"
OPENRC_CONVERGE_SERVICE="lancache-converge"
OPENRC_AUTO_UPDATE_SERVICE="lancache-auto-update"
OPENRC_DOCKER_SERVICE="docker"
# What: one host-wide lock for runs that change the stack
# Why: two runs at once stop, write and start each other
# From: Issue #1683
readonly OPERATION_LOCK_DIR=/run/lancache-ng
readonly OPERATION_LOCK_FILE="${OPERATION_LOCK_DIR}/operation.lock"
readonly OPERATION_LOCK_STARTS="; units may start the stack"
OPERATION_LOCK_HOLDER=""
# What: mark of OpenRC: the stack stopped along with Docker
# Why: the next tick starts it again, unlike a stop by hand
# From: Issue #1683 | PR #2017
readonly STACK_STOPPED_BY_DOCKER="${OPERATION_LOCK_DIR}/stopped-by-docker"
# What: curl gives up on a dead link, not on a slow one
# Why: without a limit setup.sh waits for a reply forever
# From: Issue #1683 | PR #2044
readonly -a CURL_LIMITS=(--connect-timeout 10 --speed-limit 1 --speed-time 60)
# What: the directory that holds the backups
# Why: rollback must find what update and backup wrote
# From: Issue #1683 | PR #1858
BACKUP_ROOT="${LANCACHE_BACKUP_ROOT:-/var/backups/lancache-ng}"
# What: name start of a backup and its line with the folder
# Why: rollback and restore look for what backup wrote
# From: Issue #1683 | PR #2044
readonly BACKUP_NAME=lancache-ng BACKUP_DIR_LINE="Install directory"
# What: bootstrap copy of the SOT LANCACHE_REPO_URL
# Why: curl | bash clones before any SOT file exists
# From: Issue #1683 | PR #1912
LANCACHE_REPO_URL="https://github.com/wiki-mod/lancache-ng"
# What: owner and name of the repository
# Why: image prefix and raw file URL read one value
# From: Issue #1683
LANCACHE_REPO_SLUG="${LANCACHE_REPO_URL#https://github.com/}"
# What: tag of a source archive; git fills it at export
# Why: an archive has no .git; the tag is its version
# From: Issue #1683 | PR #1858
read -r LANCACHE_ARCHIVE_REF <<'EOF' || exit $?
$Format:%(describe:tags=true)$
EOF
# What: Docker's repo root and Docker CE package names
# Why: apt, rpm, conflict guard and prompts share them
# From: Issue #1683 | PR #1858
DOCKER_REPO_URL="https://download.docker.com/linux"
DOCKER_COMPOSE_PLUGIN="docker-compose-plugin"
DOCKER_BUILDX_PLUGIN="docker-buildx-plugin"
DOCKER_CE_CLI="docker-ce-cli"
DOCKER_CE_PACKAGES=(docker-ce "${DOCKER_CE_CLI}" containerd.io)
DOCKER_RPM_PACKAGES=("${DOCKER_CE_PACKAGES[@]}" "${DOCKER_BUILDX_PLUGIN}" "${DOCKER_COMPOSE_PLUGIN}")
# What: distro Docker package names per package manager
# Why: lookups, install sets, hints and prompts share them
# From: Issue #1683 | PR #1858
APT_DOCKER_ENGINE="docker.io"
APT_DOCKER_CLI="docker-cli"
APT_LEGACY_COMPOSE="docker-compose"
APT_COMPOSE_PACKAGES=("${DOCKER_COMPOSE_PLUGIN}" docker-compose-v2 "${APT_LEGACY_COMPOSE}")
APT_BUILDX_PACKAGES=("${DOCKER_BUILDX_PLUGIN}" docker-buildx)
# What: Fedora's own Docker with its Compose and Buildx
# Why: Docker's own packages conflict with each of them
# From: Issue #1683
FEDORA_DOCKER_ENGINE="moby-engine"
FEDORA_COMPOSE="docker-compose"
FEDORA_BUILDX="docker-buildx"
PACMAN_COMPOSE="docker-compose"
PACMAN_BUILDX="docker-buildx"
PACMAN_DOCKER_PACKAGES=(docker "${PACMAN_COMPOSE}" "${PACMAN_BUILDX}")
# What: Alpine Docker packages
# Why: lookups, install sets, hints and prompts share them
# From: Issue #1683 | PR #1858
APK_COMPOSE="docker-cli-compose"
APK_BUILDX="docker-cli-buildx"
APK_DOCKER_PACKAGES=(docker "${APK_COMPOSE}" "${APK_BUILDX}")
# What: 1 once the root table named the command
# Why: only such a command may install a missing tool
# From: Issue #1683
COMMAND_CHANGES_HOST=0
# What: the exit frame: its shell, handler, end flag, files
# Why: after a signal $? may be 0; the flag proves the end
# From: Issue #1683 | PR #2017
EXIT_FRAME_PID=""
EXIT_HANDLER=""
EXIT_COMPLETE=0
WORK_PATHS=()
# What: names stack_compose removes from compose's env
# Why: compose takes them from the env files, not the shell
# From: Issue #1683 | PR #2020
readonly -a STACK_COMPOSE_UNSET_NAMES=(LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX LANCACHE_IMAGE_CHANNEL
    LANCACHE_IMAGE_TAG)
# What: the exit frame that paused convergence; empty: none
# Why: a backup inside an update leaves its pause alone
# From: Issue #1683 | PR #2017
CONVERGENCE_PAUSED_BY=""
ROLLBACK_RUNS=0
# What: replaced settings: file, its copy, override copy
# Why: install and secondary go back the same way
# From: Issue #1683 | PR #2017
SETTINGS_FILE="" SETTINGS_COPY="" SETTINGS_OVERRIDE_COPY=""
SETTINGS_COMPLETE=1
# What: files the run added next to them
# Why: a failed run must not leave them behind
# From: Issue #1683 | PR #2017
SETTINGS_ADDED=()
# What: env file and old rows of a key change under way
# Why: a run that stops in between puts them back
# From: Issue #1683
ENV_CHANGE_FILE="" ENV_CHANGE_ROWS=()
# What: name and primary once the registration was sent
# Why: a failed run then says what the primary may list
# From: Issue #1683
SECONDARY_ENTRY=""
# What: the commit prepare_code_move has tried
# Why: a push during the backup must not slip in untested
# From: Issue #1683 | PR #2017
_UPDATE_TESTED_COMMIT=""
# What: folder of a secondary's settings in the state root
# Why: a channel switch then swaps code, never settings
# From: Issue #1683 | PR #2017
SECONDARY_SETTINGS_NAME=secondary
# What: results of the last env file read; [i] is one line
# Why: subshells per key would make an update slow
# From: Issue #1683
_ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_VALUE=() _ENV_P_FIRST=() _ENV_P_LAST=() _ENV_P_SET=()
_ENV_P_ERROR="" _ENV_P_PROC="" _ENV_P_VALUE_OUT=""
# What: the lines of one key, and the one that counts
# Why: the last line wins, as in compose
# From: Issue #1683
_ENV_S_RAW=() _ENV_S_VALUE=() _ENV_S_PICK=-1
# What: first commit no remote holds; empty: none
# Why: such work must not be lost by a move or a cleanup
# From: Issue #1683
UNPUSHED_COMMIT=""
# What: what the requirements step installs, as one text
# Why: result line and help name one list; wrapped for help
# From: Issue #1683 | PR #2017
REQUIREMENTS_TEXT="curl, jq, dig, ip, flock, the tools that generate secrets, Docker with
the Compose v2 and Buildx plugins, and on Alpine the GNU tools setup.sh uses"
# What: the characters no value of a .env may hold
# Why: the check and its messages read this one set
# From: Issue #1683 | PR #2017
readonly ENV_UNSAFE_CHARS="\$\`\"'\\#"
readonly ENV_UNSAFE_CHARS_TEXT="a line break or one of ${ENV_UNSAFE_CHARS}"
# What: fixed pre-v0.1 state paths, used for migration
# Why: backup, update and restore must find legacy data
# From: Issue #1683 | PR #1858
readonly LEGACY_STATE_ROOT="/srv/lancache"
readonly -a LEGACY_STATE_CHILDREN=(cache pdns pdns-ssl pdns-filter-state kea nats nats-conf)
# What: the PowerDNS data folder name of 1.x installs
# Why: legacy move and PDNS_DIR rename read one name
# From: Issue #1683 | PR #2020
readonly LEGACY_PDNS_SUBDIR=pdns-standard
# What: per-service health baseline, filled before update
# Why: gate fails only on healthy-to-unhealthy regressions
# From: Issue #1683 | PR #1858
declare -A _UPDATE_HEALTH_BASELINE=()
# What: where git keeps the branches of the origin
# Why: every lookup of an origin branch names one place
# From: Issue #1683
readonly ORIGIN_BRANCHES=refs/remotes/origin
# What: name of the link to the running channel's code
# Why: every reader of the link takes it from here
# From: Issue #1683
readonly CHANNEL_LINK_NAME=current
# What: names of the operator's compose override file
# Why: the first one found is loaded; a move takes both
# From: Issue #1683
readonly -a COMPOSE_OVERRIDE_FILES=(docker-compose.override.yml docker-compose.override.yaml)
# What: the .env keys of the external DNS setting
# Why: change and way back name the same keys
# From: Issue #1683
readonly -a DNS_UPSTREAM_KEYS=(DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES)
# What: stack files a channel switch carries along
# Why: switch and rollback must name the same files
# From: Issue #1683 | PR #1858
CHANNEL_STACK_FILES=(.env .env.local "${COMPOSE_OVERRIDE_FILES[@]}")
# What: the form of a primary URL, as texts show it
# Why: help, question and error name the same example
# From: Issue #1683 | PR #2017
PRIMARY_URL_EXAMPLE='http://<primary-ip>:<ui-port>'
# What: the path of the SOT inside the repository
# Why: one name for the local read and the download
# From: Issue #1683 | PR #1912
LANCACHE_SOT=.github/yaml/build-manifest.yml

# What: colours of stdout; the command part fills them
# Why: many functions print them; a pipe gets none
# From: Issue #1683 | PR #2044
BOLD="" RESET=""

# What: REPLY holds the last answer of ask()
# Why: set -u needs the name before the first question
# From: Issue #1683 | PR #2017
REPLY=""

# What: list-prompts makes ask()/confirm() record prompts
# Why: one shared recorder keeps the prompt walk in sync
# From: Issue #1683 | PR #1858
WIZARD_INTROSPECT_MODE=0

# What: fd 9 is the optional list-prompts answers file
# Why: unset means every prompt takes its default
# From: Issue #1683 | PR #1858
WIZARD_INTROSPECT_ANSWERS_FD=""

# What: the previous prompt of the list-prompts walk
# Why: finds a validation loop that cannot converge
# From: Issue #1683 | PR #1858
WIZARD_INTROSPECT_LAST_PROMPT=""

# What: what the pause found, for the resume
# Why: the setup.sh of moved code gets the values by export
# From: Issue #1683 | PR #2017
if [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]]; then
    CONVERGENCE_TIMER_WAS_ACTIVE=0
    CONVERGENCE_TIMER_WAS_ENABLED=0
fi

# What: plain globals hold the current update flow state
# Why: nested namerefs are fragile; no concurrent updates
# From: Issue #1683 | PR #1858
_UPDATE_ENV_FILE=""
_UPDATE_STACK_DIR=""

# What: 1 = this host has systemd or OpenRC services
# Why: a host without them gets the commands to type instead
# From: Issue #1683 | PR #1983
HOST_SERVICES_AVAILABLE=0
# What: values that load_script_dir_sot reads from the SOT
# Why: every command uses them; moved code reloads them
# From: Issue #1683 | PR #1912
LANCACHE_SOT_TEXT="" RUNTIME_DEFAULTS_ROWS=""
PROD_COMPOSE_REL="" PROD_STACK_REL="" PROD_COMPOSE="" PROD_STACK_DIR=""
DEFAULT_INSTALL_DIR="${DEFAULT_INSTALL_DIR:-}"
# What: the .env this run holds the lock of, and the wait
# Why: a nested write must not wait for its own lock
# From: Issue #1683 | PR #2017
_ENV_LOCK_HELD="" _ENV_LOCK_WAIT=""
# What: folder and command that undo a stopped update
# Why: the exit path runs them after the function is gone
# From: Issue #1683 | PR #1983
_UPDATE_ROLLBACK_DIR="" _UPDATE_ROLLBACK=()
# What: code of the chosen channel: folder, old commit, ours
# Why: one function gets the code, another one activates it
# From: Issue #1683 | PR #2017
CHANNEL_CODE_DIR="" CHANNEL_CODE_OLD="" CHANNEL_CODE_IN_PLACE=0
# What: command of this run and what its command line asks
# Why: the lock and the messages name the command
# From: Issue #1683 | PR #1912
setup_command="" help_asked=0 usage_asked=0 command_help="" channel_problem=""

# What: sets $1 to ANSI code $3 when fd $2 is a terminal
# Why: logs and pipes must not get escape codes
# From: Issue #1683 | PR #1858
ansi_for_fd() {
    local -n _ansi_ref="$1"
    _ansi_ref=""
    [[ ! -t "$2" ]] || printf -v _ansi_ref '\033[%sm' "$3"
}
# What: one output format for steps, results and errors
# Why: stdout and stderr can differ: terminal or file
# From: Issue #1683 | PR #1858
print_marked() {
    local colour="$1" mark="$2" on off
    shift 2
    ansi_for_fd on 1 "${colour}"
    ansi_for_fd off 1 0
    printf '  %s%s%s %s\n' "${on}" "${mark}" "${off}" "$*"
}
print_step() {
    local bold on off
    ansi_for_fd bold 1 1
    ansi_for_fd on 1 '0;36'
    ansi_for_fd off 1 0
    printf '\n%s%s▶ %s%s\n' "${bold}" "${on}" "$*" "${off}"
}
print_ok()   { print_marked '0;32' ✓ "$*"; }
print_warn() { print_marked '0;33' ⚠ "$*"; }
print_error(){ print_marked '0;31' ✗ "$*" >&2; }
print_skip() { print_marked '0;33' ↷ "SKIP: $*" >&2; }
die()        { print_error "$*"; exit 1; }

# What: prints a rule of $1 frame characters
# Why: tr works on bytes and cannot repeat such a character
# From: Issue #1683 | PR #2017
rule_line() {
    local rule
    printf -v rule '%*s' "$1" ''
    printf '%s\n' "${rule// /${2:-═}}"
}

# What: prints "LanCache-NG — $1" in a frame; $1 is ASCII
# Why: under LANG=C, ${#title} counts bytes, not characters
# From: Issue #1683 | PR #2017
print_title_box() {
    local title="$1" inner=39 rule pad
    (( ${#title} + 18 <= inner )) || inner=$(( ${#title} + 18 ))
    pad=$(( inner - 16 - ${#title} ))
    rule=$(rule_line "${inner}") || exit $?
    printf '\n%s╔%s╗%s\n' "${BOLD}" "${rule}" "${RESET}"
    printf '%s║  LanCache-NG — %s%*s║%s\n' "${BOLD}" "${title}" "${pad}" '' "${RESET}"
    printf '%s╚%s╝%s\n\n' "${BOLD}" "${rule}" "${RESET}"
}

# What: prints a bold line "$1:" above a block
# Why: every such line looks the same
# From: Issue #1683
print_heading() {
    printf '  %s%s:%s\n' "${BOLD}" "$1" "${RESET}"
}

# What: result text $2 in colour $1 between green rules
# Why: every guided flow ends with the same look
# From: Issue #1683 | PR #2017
print_result_banner() {
    local text="$2" rule colour green
    ansi_for_fd colour 1 "$1"
    ansi_for_fd green 1 '0;32'
    rule=$(rule_line 50) || exit $?
    printf '\n%s%s%s%s\n' "${BOLD}" "${green}" "${rule}" "${RESET}"
    printf '%s%s  %s%s\n' "${BOLD}" "${colour}" "${text}" "${RESET}"
    printf '%s%s%s%s\n\n' "${BOLD}" "${green}" "${rule}" "${RESET}"
}

# What: array $1 = items of $2 split at commas, blanks, LF
# Why: an unquoted split would expand * to file names
# From: Issue #1683 | PR #2017
list_items_into() {
    local -n _items_ref="$1"
    read -ra _items_ref <<< "${2//[,[:space:]]/ }" || exit $?
}

# What: the lines of text $2 as one line, joined by $1
# Why: one owner for messages, hints and wrapped secrets
# From: Issue #1683 | PR #2017
lines_joined() {
    local sep="$1" out="" line first=1
    while IFS= read -r line; do
        if (( first )); then
            out="${line}" first=0
        else
            out+="${sep}${line}"
        fi
    done <<< "$2"
    printf '%s\n' "${out}"
}

# What: true if $1 equals a non-empty item; text = lines
# Why: one membership owner for arrays, words and lines
# From: Issue #1683 | PR #2017
list_has() {
    local needle="$1" item
    local -a items=("${@:2}")
    if (( ${#items[@]} == 1 )) && [[ "${items[0]}" == *$'\n'* ]]; then
        mapfile -t items <<< "${items[0]}" || return $?
    fi
    for item in "${items[@]}"; do
        [[ -z "${item}" || "${item}" != "${needle}" ]] || return 0
    done
    return 1
}

# What: rest of the first line of $3 after key $1 and sep $2
# Why: one lookup for all "key value" rows; rc 1 = no row
# From: Issue #1683
row_value() {
    local line
    while IFS= read -r line; do
        [[ "${line}" == *"$2"* && "${line%%"$2"*}" == "$1" ]] || continue
        printf '%s\n' "${line#*"$2"}"
        return 0
    done <<< "$3"
    return 1
}

# What: the UTC time now; for names, or "iso" for records
# Why: backups, bundles and records stamp in one notation
# From: Issue #1683 | PR #2017
utc_stamp() {
    local format='+%Y%m%dT%H%M%SZ'
    [[ "${1:-name}" = name ]] || format='+%Y-%m-%dT%H:%M:%SZ'
    date -u "${format}" || die "date failed (exit $?)."
}

# What: prints PROMPT; REPLY from answer fd, else default
# Why: one code path, so the walk matches the real wizard
# From: Issue #1683 | PR #1858
wizard_introspect_record_prompt() {
    local prompt="$1" default="$2" line="" answered=0
    printf 'PROMPT\t%s\t%s\n' "${prompt}" "${default}"
    # What: an unterminated last line still counts
    # Why: read fails at EOF even when it read text
    # From: Issue #1683 | PR #1858
    if [[ -n "${WIZARD_INTROSPECT_ANSWERS_FD}" ]] \
        && { IFS= read -r line <&"${WIZARD_INTROSPECT_ANSWERS_FD}" || [[ -n "${line}" ]]; }; then
        answered=1
    fi
    # What: a re-asked prompt without a new answer fails
    # Why: a rejected default never changes; no endless walk
    # From: Issue #1683 | PR #1858
    [[ "${answered}" = 1 || "${prompt}" != "${WIZARD_INTROSPECT_LAST_PROMPT}" ]] \
        || die "list-prompts: '${prompt}' rejected its answer; add a valid one to the answers file."
    WIZARD_INTROSPECT_LAST_PROMPT="${prompt}"
    REPLY="${line:-${default}}"
}

# What: 0 when /dev/tty opens, so setup.sh can ask
# Why: curl ... | bash: stdin is the script, not the user
# From: Issue #1683 | PR #2017
terminal_available() {
    { : < /dev/tty; } 2>/dev/null
}

# What: no terminal for question $1 stops with an error
# Why: a failed tty read must not take the default
# From: Issue #1683 | PR #1858
require_terminal() {
    terminal_available \
        || die "setup.sh needs a terminal to ask '$1'; run it in an interactive shell (for SSH: ssh -t)."
}

# What: ask() reads from /dev/tty, not stdin
# Why: curl ... | bash occupies stdin with the script body
# From: Issue #1683 | PR #1858
ask() {
    local prompt="$1" default="${2:-}"
    if [[ "${WIZARD_INTROSPECT_MODE}" = "1" ]]; then
        wizard_introspect_record_prompt "${prompt}" "${default}"
        return
    fi
    local tty_fd
    require_terminal "${prompt}"
    exec {tty_fd}< /dev/tty || die "Failed to open /dev/tty to ask '${prompt}' (exit $?)."
    printf '  %s%s%s [%s]: ' "${BOLD}" "${prompt}" "${RESET}" "${default}"
    local read_rc=0
    read -r REPLY <&"${tty_fd}" || read_rc=$?
    exec {tty_fd}<&-
    # What: input that ends without an answer stops setup
    # Why: an empty answer would else pass for the default
    # From: Issue #1683
    [[ "${read_rc}" -eq 0 || -n "${REPLY}" ]] \
        || die "No answer to '${prompt}': the input ended (Ctrl-D?). setup.sh stops here; run it again to go on."
    REPLY="${REPLY:-${default}}"
}

# What: asks until the answer passes a check function
# Why: one owner of the ask, check and retry loop
# From: Issue #1683 | PR #1912
ask_checked() {
    local -n _ask_checked_ref="$1"
    local prompt="$2" default="$3" check="$4" error="$5" optional="${6:-0}" normalize="${7:-}" retry_default="$3"
    local reason reason_file
    shift $(( $# < 7 ? $# : 7 ))
    [[ "${optional}" != 1 ]] || retry_default=""
    # What: a failed check may print its reason to stdout
    # Why: the error names it; the check runs in this shell
    # From: Issue #1683 | PR #2017
    work_path reason_file
    ask "${prompt}" "${default}"
    while true; do
        _ask_checked_ref="${REPLY}"
        # What: function $7 reshapes the answer first
        # Why: the check must see the value that is stored
        # From: Issue #1683 | PR #2017
        [[ -z "${normalize}" ]] || _ask_checked_ref=$("${normalize}" "${REPLY}") || exit $?
        [[ "${optional}" = 1 && -z "${_ask_checked_ref}" ]] && break
        "${check}" "${_ask_checked_ref}" "$@" > "${reason_file}" && break
        reason=$(<"${reason_file}") || exit $?
        print_error "${error}: ${reason:-${_ask_checked_ref}}"
        ask "${prompt}" "${retry_default}"
    done
    rm -f -- "${reason_file}" || print_error "Failed to remove ${reason_file} (exit $?)."
}

# What: splits list answer $2; the word $3 means none
# Why: check and result read the answer one way
# From: Issue #1683
list_answer_into() {
    if [[ -n "$3" && "${2,,}" = "$3" ]]; then
        list_items_into "$1" ""
    else
        list_items_into "$1" "$2"
    fi
}

# What: false and the first problem of a list answer
# Why: ask_checked needs one check for the whole list
# From: Issue #1683
_list_answer_ok() {
    local text="$1" label="$2" none_word="$3" optional="$4" check="$5" entry key problem=""
    local -a items=() seen=()
    shift 5
    list_answer_into items "${text}" "${none_word}"
    (( ${#items[@]} > 0 || optional == 1 )) || problem="enter at least one ${label}"
    for entry in "${items[@]}"; do
        [[ -z "${problem}" ]] || break
        problem=$("${check}" "${entry}" "$@") || exit $?
        # What: the same value twice is refused
        # Why: a list names each server or domain once
        # From: Issue #1683
        key=$(dns_name_normalized "${entry}") || return $?
        [[ -n "${problem}" ]] || ! list_has "${key}" "${seen[@]}" || problem="'${entry}' is listed twice"
        seen+=("${key}")
    done
    [[ -z "${problem}" ]] && return 0
    printf '%s\n' "${problem}"
    return 1
}

# What: asks for a list; its items go to array $1
# Why: ask_checked knows one value, not a list
# From: Issue #1683
ask_list() {
    local optional=0 none_word="" answer
    while [[ "${1:-}" = --* ]]; do
        case "$1" in
            --optional) optional=1; shift ;;
            --none) none_word="$2"; optional=1; shift 2 ;;
            *) die "ask_list: unknown option $1" ;;
        esac
    done
    local -n _ask_list_ref="$1"
    local prompt="$2" default="$3" label="$4" check="$5"
    shift 5
    ask_checked answer "${prompt}" "${default}" _list_answer_ok "Invalid ${label}" 0 "" \
        "${label}" "${none_word}" "${optional}" "${check}" "$@"
    list_answer_into _ask_list_ref "${answer}" "${none_word}"
}

# What: the SOT default of yes/no key $1 as 1 or 0
# Why: prompts and .env lines compare the same form
# From: Issue #1683
sot_flag() {
    local value
    value=$(prod_env_default "$1") || exit $?
    bool_word "$1" "${value}"
}

# What: a SOT 0/1 or true/false default as Y or N
# Why: the SOT owns each default; a prompt only shows it
# From: Issue #1683 | PR #1912
yn_default() {
    local value
    value=$(sot_flag "$1") || exit $?
    flag_yn "${value}"
}

# What: the prompt default Y or N of flag $1
# Why: a SOT default and a stored flag ask the same way
# From: Issue #1683
flag_yn() {
    if [[ "$1" = 1 ]]; then printf 'Y\n'; else printf 'N\n'; fi
}

# What: Y or N as the word a prompt text shows
# Why: one wording for every default a text names
# From: Issue #1683
yn_word() {
    if [[ "$1" = Y ]]; then printf 'enabled\n'; else printf 'disabled\n'; fi
}

# What: drops the blanks around the value of variable $1
# Why: read -r would keep CR, VT and FF at both ends
# From: Issue #1683
trim_blanks() {
    local -n _trim_ref="$1"
    _trim_ref="${_trim_ref#"${_trim_ref%%[![:space:]]*}"}"
    _trim_ref="${_trim_ref%"${_trim_ref##*[![:space:]]}"}"
}

# What: 1 or 0 for yes/no text $2 of key $1, else dies
# Why: same words as Rust parse_bool; empty reads as off
# From: Issue #1683
bool_word() {
    local key="$1" word="${2,,}"
    trim_blanks word
    case "${word}" in
        ""|false|0|no|off) printf '0\n' ;;
        true|1|yes|on) printf '1\n' ;;
        *) die "${key}: \"$2\" is no bool; use 1 or 0." ;;
    esac
}

# What: yes/no key $1 of env file $2 (or SOT default) as 1/0
# Why: one bool reader with the schema's words
# From: Issue #1683
env_flag() {
    local value
    value=$(env_or_sot_default "$1" "$2") || exit $?
    bool_word "$1" "${value}"
}

# What: dies unless setup.sh runs as root; $1 = command
# Why: one owner of the root check of every command
# From: Issue #1683 | PR #2017
require_root() {
    (( EUID == 0 )) || die "This command must be run as root (sudo ./setup.sh $1)."
}

# What: root check of command $1 before its first step
# Why: help and reading commands must work without root
# From: Issue #1683
require_root_for_command() {
    case "$1" in
        install | install-requirements | update | auto-update | backup | restore | secondary \
            | update-ip | configure-upstream-dns | reset-to-last-known-good-config | reset-sign-in \
            | prepare-update | converge-reconcile | converge-tick | openrc-loop)
            require_root "$1"
            COMMAND_CHANGES_HOST=1
            ;;
        *) ;;
    esac
}

# What: dies when dir $2 is a secondary; $1 = command
# Why: primary-only commands would rewrite a secondary
# From: Issue #1683 | PR #2017
require_primary_dir() {
    local what="$1" dir="$2" name
    if install_dir_is secondary "${dir}"; then
        name=$(secondary_name_of "${dir}") || name="<name>"
        die "${dir} is a secondary DNS node; setup.sh ${what} runs only on a primary. Change a secondary with: setup.sh secondary --name ${name} --rotate (asks for a new token). Nothing was changed."
    fi
}

# What: function $1 (empty: none) runs when this shell exits
# Why: a subshell opens its own frame, never its parent's
# From: Issue #1683 | PR #2017
on_exit() {
    if [[ "${EXIT_FRAME_PID}" != "${BASHPID}" ]]; then
        EXIT_FRAME_PID="${BASHPID}"
        WORK_PATHS=()
        trap exit_frame EXIT
        trap 'exit_on_signal HUP 129' HUP
        trap 'exit_on_signal INT 130' INT
        trap 'exit_on_signal TERM 143' TERM
    fi
    EXIT_HANDLER="${1:-}"
    EXIT_COMPLETE=0
}

# What: names the signal and exits with 128 + its number
# Why: the abort must not read as a success or a mere error
# From: Issue #1683 | PR #2017
exit_on_signal() {
    (( BASH_SUBSHELL > 0 )) || print_error "Stopped by signal $1 before the end."
    exit "$2"
}

# What: runs the exit handler, then removes the work files
# Why: the handler is a subshell; its exit skips no cleanup
# From: Issue #1683 | PR #2017
exit_frame() {
    local rc=$? signal_rc="" path left=""
    trap - EXIT
    # What: a signal from here on keeps the work files
    # Why: it may end the handler; one may be the last copy
    # From: Issue #1683
    trap 'signal_rc=129' HUP
    trap 'signal_rc=130' INT
    trap 'signal_rc=143' TERM
    [[ -z "${EXIT_HANDLER}" ]] || ( "${EXIT_HANDLER}" "${rc}" "${EXIT_COMPLETE}" ) || rc=$?
    [[ -n "${signal_rc}" ]] || remove_work_paths
    for path in "${WORK_PATHS[@]}"; do
        [[ ! -e "${path}" ]] || left+=" ${path}"
    done
    [[ -z "${left}" ]] || print_error "Stopped by a signal during the cleanup; these work files stay:${left}"
    exit "${signal_rc:-${rc}}"
}

# What: a temporary file or dir; its path goes to var $1
# Why: the exit frame removes it on every way out (V-83)
# From: Issue #1683 | PR #2017
work_path() {
    local -n _work_path_ref="$1"
    shift
    [[ "${EXIT_FRAME_PID}" = "${BASHPID}" ]] || on_exit ""
    _work_path_ref=$(mktemp "$@") || die "Failed to create a temporary file (exit $?): mktemp $*"
    WORK_PATHS+=("${_work_path_ref}")
}

# What: removes the work files of this shell
# Why: exec runs no EXIT trap, so the files would stay
# From: Issue #1683 | PR #2017
remove_work_paths() {
    (( ${#WORK_PATHS[@]} > 0 )) || return 0
    [[ "${EXIT_FRAME_PID}" = "${BASHPID}" ]] || return 0
    rm -rf -- "${WORK_PATHS[@]}" || print_error "Failed to remove temporary files (exit $?): ${WORK_PATHS[*]}"
    WORK_PATHS=()
}

# What: true while this run or its caller holds the lock
# Why: an exec or a nested setup.sh inherits the open fd
# From: Issue #1683
holds_operation_lock() {
    local fd="${LANCACHE_OPERATION_LOCK_FD:-}"
    uint_in_range "${fd}" 0 && [[ "/dev/fd/${fd}" -ef "${OPERATION_LOCK_FILE}" ]]
}

# What: takes the operation lock for $1; 1 when it is held
# Why: an exec or a nested setup.sh must not block itself
# From: Issue #1683 | PR #2017
try_operation_lock() {
    local what="$1" fd stamp
    # What: a nested call or the next setup.sh keeps it
    # Why: flock on its own held fd succeeds again
    # From: Issue #1683
    if holds_operation_lock; then
        flock -n "${LANCACHE_OPERATION_LOCK_FD}" && return 0
    else
        install_missing_tools flock </dev/null
        [[ -e "${OPERATION_LOCK_DIR}" ]] || mkdir -m 0755 -- "${OPERATION_LOCK_DIR}" || die "Failed to create ${OPERATION_LOCK_DIR} (exit $?)."
        [[ -d "${OPERATION_LOCK_DIR}" && ! -L "${OPERATION_LOCK_DIR}" && -O "${OPERATION_LOCK_DIR}" ]] \
            || die "${OPERATION_LOCK_DIR} is not a directory owned by root; remove it, then run setup.sh ${what} again. Nothing was changed."
        exec {fd}>>"${OPERATION_LOCK_FILE}" || die "Cannot open ${OPERATION_LOCK_FILE} (exit $?)."
        if flock -n "${fd}"; then
            stamp=$(utc_stamp iso) || exit $?
            note_operation_lock "${what} (pid $$, since ${stamp})"
            export LANCACHE_OPERATION_LOCK_FD="${fd}"
            return 0
        fi
        exec {fd}>&-
    fi
    OPERATION_LOCK_HOLDER=$(cat -- "${OPERATION_LOCK_FILE}") || OPERATION_LOCK_HOLDER=""
    return 1
}

# What: writes who holds the operation lock into its file
# Why: a refused or waiting run names the holder
# From: Issue #1683 | PR #2017
note_operation_lock() {
    printf '%s\n' "$1" > "${OPERATION_LOCK_FILE}" || die "Failed to write ${OPERATION_LOCK_FILE} (exit $?)."
}

# What: the operation lock for $1, else dies; $2=1 waits
# Why: two commands would change the same stack at once
# From: Issue #1683 | PR #2017
hold_operation_lock() {
    local what="$1" is_start="${2:-0}" told=0
    until try_operation_lock "${what}"; do
        # What: a start waits, or leaves it to the holder
        # Why: the holder may wait for this very start
        # From: Issue #1683 | PR #2017
        if [[ "${is_start}" = 1 ]]; then
            [[ "${OPERATION_LOCK_HOLDER}" != *"${OPERATION_LOCK_STARTS}" ]] || return 0
        elif [[ ! "${OPERATION_LOCK_HOLDER}" =~ ^(converge-tick|compose)\  ]]; then
            die "Another setup.sh run is in progress: ${OPERATION_LOCK_HOLDER:-unknown}. Wait for it to end, then run setup.sh ${what} again; the stack was not changed."
        fi
        (( told )) || print_ok "Waiting for: ${OPERATION_LOCK_HOLDER:-another setup.sh run}"
        told=1
        sleep 1 || return $?
    done
}

# What: runs $@ while units may start the stack
# Why: units run setup.sh themselves and would wait for us
# From: Issue #1683 | PR #2017
let_units_start() {
    local note rc=0
    if ! holds_operation_lock; then
        "$@"
        return
    fi
    note=$(cat -- "${OPERATION_LOCK_FILE}") || die "Failed to read ${OPERATION_LOCK_FILE} (exit $?)."
    note_operation_lock "${note}${OPERATION_LOCK_STARTS}"
    "$@" || rc=$?
    note_operation_lock "${note}"
    return "${rc}"
}

# What: runs $@ without the operation lock fd and its name
# Why: a started service would hold the lock for good
# From: Issue #1683
run_without_operation_lock() {
    if holds_operation_lock; then
        local fd="${LANCACHE_OPERATION_LOCK_FD}"
        env -u LANCACHE_OPERATION_LOCK_FD "$@" {fd}>&-
    else
        "$@"
    fi
}

# What: rejects a missing value or a flag as value
# Why: a flag would silently consume the next option
# From: Issue #1683 | PR #1858
require_value() {
    local option="$1" value="${2:-}"
    if [[ -z "${value}" || "${value}" == --* ]]; then
        die "${option} requires a value"
    fi
}

# What: true for a dotted IPv4, each octet 0 to 255
# Why: values are written to Docker and DNS config
# From: Issue #1683 | PR #1858
is_valid_ipv4() {
    local ip="$1"
    local octet='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'
    [[ "${ip}" =~ ^${octet}\.${octet}\.${octet}\.${octet}$ ]]
}

# What: true for a base-10 whole number from min to max
# Why: digit count first, so (( )) never overflows
# From: Issue #1683 | PR #1858
uint_in_range() {
    local value="${1:-}" min="$2" max="${3:-999999999999999999}" n
    [[ "${value}" =~ ^[0-9]+$ ]] || return 1
    n="${value#"${value%%[!0]*}"}"
    n="${n:-0}"
    (( ${#n} <= ${#max} )) && (( 10#${n} >= min && 10#${n} <= 10#${max} ))
}

# What: true for integers above zero, base-10 forced
# Why: ask_checked takes a check with one argument
# From: Issue #1683 | PR #1858
is_positive_integer() {
    uint_in_range "${1:-}" 1
}

# What: true if the value starts with /
# Why: cache and Kea data dirs must be absolute paths
# From: Issue #1683 | PR #1858
is_absolute_path() {
    [[ -n "${1:-}" && "$1" == /* ]]
}

# What: path $2 as absolute; a relative one is below dir $1
# Why: compose reads a relative path from the stack dir
# From: Issue #1683
path_from_dir() {
    if [[ -z "$2" ]] || is_absolute_path "$2"; then
        printf '%s\n' "$2"
    else
        realpath -m "$1/$2"
    fi
}

# What: true if the value is a valid IPv4 ending in .0
# Why: dnsmasq proxy-DHCP needs a subnet base address
# From: Issue #1683 | PR #1858
is_dnsmasq_subnet_start() {
    local ip="$1"

    is_valid_ipv4 "${ip}" && [[ "${ip}" == *".0" ]]
}

# What: true for an interface name of 1 to 64 characters
# Why: hand-edited .env fails as closed as Admin UI input
# From: Issue #450
is_valid_dhcp_proxy_interface() {
    [[ "${1:-}" =~ ^[A-Za-z0-9._-]{1,64}$ ]]
}

# What: true for a DNS name; labels 1-63, total up to 253
# Why: one rule for domains, zones, NTP and secondary names
# From: Issue #450 | PR #2017
is_valid_dns_name() {
    local domain="${1:-}"
    [[ -n "${domain}" && "${#domain}" -le 253 ]] || return 1
    local label
    local -a labels
    IFS='.' read -r -a labels <<< "${domain}" || return $?
    for label in "${labels[@]}"; do
        [[ "${label}" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] || return 1
    done
}

# What: a DNS name in lower case without its final dots
# Why: DNS names are equal in any case and with a dot
# From: Issue #1683 | PR #2017
dns_name_normalized() {
    local name="${1,,}"
    printf '%s\n' "${name%"${name##*[!.]}"}"
}

# What: true for one DHCP NTP entry: an IPv4 or a DNS name
# Why: a broken IPv4 like 1.2.3 must not pass as a name
# From: Issue #1683 | PR #1912
is_valid_dhcp_ntp_server() {
    local entry="${1:-}"
    is_valid_ipv4 "${entry}" && return 0
    [[ "${entry}" =~ ^[0-9.]+$ ]] && return 1
    is_valid_dns_name "${entry}"
}

# What: true for a comma-separated list of NTP entries
# Why: the services take host names too and resolve them
# From: Issue #1683 | PR #2017
is_valid_dhcp_ntp_list() {
    local entry
    local -a entries
    list_items_into entries "${1:-}"
    for entry in "${entries[@]}"; do
        is_valid_dhcp_ntp_server "${entry}" || return 1
    done
}

# What: splits an IPv4 CIDR into address and prefix 0-32
# Why: a prefix above 32 would shift by a negative count
# From: Issue #1683 | PR #1858
ipv4_cidr_split() {
    local -n _cidr_net_ref="$2" _cidr_bits_ref="$3"
    [[ "$1" == */* ]] || return 1
    _cidr_net_ref="${1%/*}" _cidr_bits_ref="${1#*/}"
    is_valid_ipv4 "${_cidr_net_ref}" && [[ "${_cidr_bits_ref}" =~ ^(0|[1-9][0-9]?)$ ]] \
        && (( _cidr_bits_ref <= 32 ))
}

# What: $2 = IPv4; ::ffff:IPv4 as IPv4; else IPv6 full
# Why: one parser and one value form for every comparison
# From: Issue #1918 | PR #2017
ip_value_form() {
    local -n _ipv_form_ref="$2"
    local _ipv_ip="${1:-}" _ipv_v4 _ipv_head _ipv_tail _ipv_g _ipv_n _ipv_fill _ipv_out="" _ipv_hi _ipv_lo
    local -a _ipv_parts=() _ipv_hg=() _ipv_tg=() _ipv_oct=()
    if is_valid_ipv4 "${_ipv_ip}"; then
        _ipv_form_ref="${_ipv_ip}"
        return 0
    fi
    [[ "${_ipv_ip}" == *:* && "${_ipv_ip}" =~ ^[0-9A-Fa-f:.]+$ && "${_ipv_ip}" != *:::* ]] || return 1
    [[ ( "${_ipv_ip}" != :* || "${_ipv_ip}" == ::* ) && ( "${_ipv_ip}" != *: || "${_ipv_ip}" == *:: ) ]] || return 1
    # What: a dotted IPv4 tail is the last two groups
    # Why: ::ffff:192.0.2.1 is an IPv6 address too
    # From: Issue #1918
    if [[ "${_ipv_ip##*:}" == *.* ]]; then
        _ipv_v4="${_ipv_ip##*:}"
        is_valid_ipv4 "${_ipv_v4}" || return 1
        IFS=. read -r -a _ipv_oct <<< "${_ipv_v4}" || return $?
        _ipv_ip="${_ipv_ip%:*}:$(printf '%x:%x' $(( _ipv_oct[0] * 256 + _ipv_oct[1] )) $(( _ipv_oct[2] * 256 + _ipv_oct[3] )))" || return $?
    fi
    if [[ "${_ipv_ip}" == *::* ]]; then
        _ipv_head="${_ipv_ip%%::*}" _ipv_tail="${_ipv_ip#*::}"
        [[ "${_ipv_tail}" != *::* ]] || return 1
        [[ -z "${_ipv_head}" ]] || IFS=: read -r -a _ipv_hg <<< "${_ipv_head}" || return $?
        [[ -z "${_ipv_tail}" ]] || IFS=: read -r -a _ipv_tg <<< "${_ipv_tail}" || return $?
        _ipv_fill=$(( 8 - ${#_ipv_hg[@]} - ${#_ipv_tg[@]} ))
        (( _ipv_fill >= 1 )) || return 1
        _ipv_parts=("${_ipv_hg[@]}")
        for (( _ipv_n = 0; _ipv_n < _ipv_fill; _ipv_n++ )); do _ipv_parts+=(0); done
        _ipv_parts+=("${_ipv_tg[@]}")
    else
        IFS=: read -r -a _ipv_parts <<< "${_ipv_ip}" || return $?
        (( ${#_ipv_parts[@]} == 8 )) || return 1
    fi
    for _ipv_g in "${_ipv_parts[@]}"; do
        [[ "${_ipv_g}" =~ ^[0-9A-Fa-f]{1,4}$ ]] || return 1
        _ipv_out+="${_ipv_out:+:}$(printf '%x' "$(( 16#${_ipv_g} ))")" || return $?
    done
    if [[ "${_ipv_out}" != 0:0:0:0:0:ffff:* ]]; then
        _ipv_form_ref="${_ipv_out}"
        return 0
    fi
    _ipv_lo="${_ipv_out##*:}" _ipv_hi="${_ipv_out%:*}"
    _ipv_hi="${_ipv_hi##*:}"
    printf -v _ipv_form_ref '%d.%d.%d.%d' $(( 16#${_ipv_hi} >> 8 )) $(( 16#${_ipv_hi} & 255 )) \
        $(( 16#${_ipv_lo} >> 8 )) $(( 16#${_ipv_lo} & 255 ))
}

# What: host:port of $1 and $2; an IPv6 host gets brackets
# Why: 2001:db8::1:53 does not show where the port begins
# From: Issue #1683 | PR #2020
host_port() {
    if [[ "$1" == *:* ]]; then
        printf '[%s]:%s\n' "$1" "$2"
    else
        printf '%s:%s\n' "$1" "$2"
    fi
}

# What: true if an IPv4 lies inside an IPv4 CIDR
# Why: LOOPBACK_NETS names loopback as nets, not as IPs
# From: Issue #1918 | PR #1858
ipv4_in_cidr() {
    local ip="$1" net bits a b c d n m
    is_valid_ipv4 "${ip}" && ipv4_cidr_split "$2" net bits || return 1
    IFS=. read -r a b c d <<< "${ip}" || return $?
    n=$(( (a << 24) | (b << 16) | (c << 8) | d ))
    IFS=. read -r a b c d <<< "${net}" || return $?
    m=$(( (a << 24) | (b << 16) | (c << 8) | d ))
    (( bits == 0 || (n >> (32 - bits)) == (m >> (32 - bits)) ))
}

# What: true if IP $1 lies in the SOT loopback nets
# Why: 127.0.0.2 is on every host but on no interface
# From: Issue #1683
is_loopback_ip() {
    local nets net addr other=""
    local -a loopback_nets
    ip_value_form "$1" addr || return 1
    nets=$(prod_env_default LOOPBACK_NETS) || exit $?
    read -r -a loopback_nets <<< "${nets}"
    for net in "${loopback_nets[@]}"; do
        if { ip_value_form "${net}" other && [[ "${other}" = "${addr}" ]]; } || ipv4_in_cidr "${addr}" "${net}"; then
            return 0
        fi
    done
    return 1
}

# What: host and port of one upstream DNS entry
# Why: [v6]:port, v4:port and a bare IP name one server
# From: Issue #1918 | PR #1858
dns_upstream_split() {
    local entry="$1"
    local -n _split_host_ref="$2" _split_port_ref="$3"
    _split_host_ref="${entry}" _split_port_ref=""
    if [[ "${entry}" == \[*\]:* ]]; then
        _split_host_ref="${entry#\[}" _split_port_ref="${entry##*\]:}"
        _split_host_ref="${_split_host_ref%%\]*}"
    elif [[ "${entry}" == *:* && "${entry}" != *:*:* ]]; then
        _split_host_ref="${entry%:*}" _split_port_ref="${entry#*:}"
    else
        return 0
    fi
    # What: rc 1 when a colon is followed by no port
    # Why: the dns service rejects "9.9.9.9:" at render
    # From: Issue #1918 | PR #1858
    [[ -n "${_split_port_ref}" ]]
}

# What: why one upstream server is unusable, else nothing
# Why: the prompt names the reason while the user types
# From: Issue #1918 | PR #1858
dns_upstream_server_problem() {
    local entry="$1" own="$2" host port net addr="" other=""
    local -a own_ips
    local split_rc=0
    dns_upstream_split "${entry}" host port || split_rc=$?
    list_items_into own_ips "${own}"
    if [[ "${split_rc}" != 0 ]] || { [[ -n "${port}" ]] && ! uint_in_range "${port}" 1 65535; }; then
        printf "'%s' has no port from 1 to 65535\n" "${entry}"
    elif ! ip_value_form "${host}" addr; then
        printf "'%s' is no IPv4 or IPv6 address\n" "${entry}"
    elif [[ "${addr}" = 0.0.0.0 || "${addr}" = 0:0:0:0:0:0:0:0 ]]; then
        printf "'%s' is the unspecified address, not a DNS server\n" "${entry}"
    else
        # What: own IPs and loopback nets compare by value
        # Why: 0::1 is ::1; ::ffff:192.0.2.1 is 192.0.2.1
        # From: Issue #1918 | PR #2017
        for net in "${own_ips[@]}"; do
            if ip_value_form "${net}" other && [[ "${other}" = "${addr}" ]]; then
                printf "'%s' is a LanCache-NG address; forwarding to it would loop\n" "${entry}"
                return 0
            fi
        done
        if is_loopback_ip "${addr}"; then
            printf "'%s' is this host itself, not an external DNS server\n" "${entry}"
        fi
    fi
}

# What: why one zone to forward is unusable, else nothing
# Why: the rule of Rust upstream_zones; "." is every name
# From: Issue #1683 | PR #2020
dns_forward_zone_problem() {
    local zone
    zone=$(dns_name_normalized "$1") || exit $?
    [[ -z "${zone}" ]] || dns_upstream_zone_problem "$1" "$2"
}

# What: true if name $1 is zone $2 or lies below it
# Why: every zone test counts both cases
# From: Issue #1683
name_is_in_zone() {
    [[ "$1" = "$2" || "$1" == *".$2" ]]
}

# What: why one upstream zone is unusable, else nothing
# Why: a forwarded LAN zone would hide the names of the LAN
# From: Issue #1918 | PR #1858
dns_upstream_zone_problem() {
    local raw="$1" lans="${2,,}" forwarded="${3:-}" zone inside=0 local_zone=0 item
    local -a forwarded_zones lan_zones
    zone=$(dns_name_normalized "${raw}") || exit $?
    list_items_into forwarded_zones "${forwarded}"
    for item in "${forwarded_zones[@]}"; do
        ! name_is_in_zone "${zone}" "${item}" || inside=1
    done
    # What: every LAN domain is answered here
    # Why: multi-domain: each one is a local zone
    # From: Issue #1683
    list_items_into lan_zones "${lans}"
    for item in "${lan_zones[@]}"; do
        item=$(dns_name_normalized "${item}") || exit $?
        ! name_is_in_zone "${zone}" "${item}" || local_zone=1
    done
    # What: "_" counts as a letter in zone names
    # Why: zone names like _msdcs.home.lan hold underscores
    # From: Issue #1918
    if ! is_valid_dns_name "${zone//_/a}"; then
        printf "'%s' is no valid domain name\n" "${raw}"
    elif [[ "${local_zone}" = 1 ]]; then
        printf "'%s' is answered by LanCache-NG itself\n" "${raw}"
    elif [[ -n "${forwarded}" && "${inside}" = 0 ]]; then
        printf "'%s' is not inside a forwarded domain\n" "${raw}"
    fi
}

# What: entries lower case, without final dot, comma-joined
# Why: .env keeps one spelling, so reruns compare equal
# From: Issue #1918 | PR #1858
dns_names_joined() {
    local item out=""
    for item in "$@"; do
        item=$(dns_name_normalized "${item}") || exit $?
        out+="${out:+,}${item}"
    done
    printf '%s\n' "${out}"
}

# What: the zones of text $1 as .env holds them; empty = all
# Why: "." names every zone, whatever else the list holds
# From: Issue #1683 | PR #2020
dns_forward_zones_form() {
    local item name
    local -a items=()
    list_items_into items "$1"
    for item in "${items[@]}"; do
        name=$(dns_name_normalized "${item}") || exit $?
        [[ -n "${name}" ]] || return 0
    done
    dns_names_joined "${items[@]}"
}

# What: the +short answer of one DNS query, else the error
# Why: the health check and the upstream probe ask alike
# From: Issue #1918 | PR #1858
dns_short_answer() {
    local server="$1" port="$2" type="$3" name="$4" answer rc=0
    local -a args=(+time=2 +tries=1 +short)
    [[ -z "${port}" ]] || args+=(-p "${port}")
    answer=$(dig "${args[@]}" @"${server}" "${type}" "${name}" 2>&1) || rc=$?
    if [[ "${rc}" -ne 0 || -z "${answer}" || "${answer}" == *";;"* ]]; then
        printf '%s\n' "${answer:-empty answer (exit ${rc})}"
        return 1
    fi
    printf '%s\n' "${answer}"
}

# What: one real DNS query to each upstream server
# Why: the user sees at once whether a server answers
# From: Issue #1918 | PR #1858
dns_upstream_answers() {
    local entry host port answer failed=0
    # What: list-prompts sends no query
    # Why: the walk must not touch the network
    # From: Issue #1918 | PR #1858
    if [[ "${WIZARD_INTROSPECT_MODE}" = 1 ]]; then
        return 0
    fi
    install_missing_tools dig
    for entry in "$@"; do
        if ! dns_upstream_split "${entry}" host port; then
            print_warn "${entry} has no port after the colon; not queried"
            failed=1
        elif answer=$(dns_short_answer "${host}" "${port}" NS .); then
            print_ok "${entry} answers DNS queries"
        else
            print_warn "${entry} did not answer a DNS query: ${answer}"
            failed=1
        fi
    done
    [[ "${failed}" = 0 ]]
}

# What: true for the answer all or domains
# Why: ask_checked takes its check as a function name
# From: Issue #1918 | PR #2017
is_dns_forward_scope() {
    [[ "$1" = all || "$1" = domains ]]
}

# What: why a LAN domain is unusable; $2 = main for extras
# Why: the ui refuses these names, so install must, too
# From: Issue #1683
lan_domain_problem() {
    local entry main="${2:-}"
    entry=$(dns_name_normalized "$1") || exit $?
    if ! is_valid_dns_name "${entry}"; then
        printf "'%s' is no valid domain name\n" "${entry}"
    elif [[ -n "${main}" && "${entry}" = "${main}" ]]; then
        printf "'%s' is the main LAN domain\n" "${entry}"
    elif [[ "${entry##*.}" = arpa ]]; then
        printf "'%s' is a reverse zone\n" "${entry}"
    # What: localhost and invalid are special-use names
    # Why: RFC 6761; resolvers never ask a server for them
    # From: Issue #1683
    elif [[ "${entry##*.}" = localhost || "${entry##*.}" = invalid ]]; then
        printf "'%s' ends in the special name %s\n" "${entry}" "${entry##*.}"
    fi
}

# What: true for a usable LAN domain; else prints the reason
# Why: ask_checked needs an exit code and the reason
# From: Issue #1683 | PR #2017
is_lan_domain() {
    local problem
    problem=$(lan_domain_problem "$1") || exit $?
    [[ -n "${problem}" ]] || return 0
    printf '%s\n' "${problem}"
    return 1
}

# What: asks the optional upstream DNS questions
# Why: install and configure-upstream-dns ask the same
# From: Issue #1918 | PR #1858
prompt_dns_upstream() {
    local servers="$1" zones="$2" unsigned="$3" own="$4" lan="$5" reverse="${6:-}"
    local use_yn="N" scope="all"
    local -a entries
    [[ -z "${servers}" ]] || use_yn="Y"
    [[ -z "${zones}" ]] || scope="domains"
    printf "  Names LanCache-NG does not know (for example your NAS) are\n"
    printf "  resolved from the internet. A router or firewall that knows\n"
    printf "  them can answer instead. Game CDN names stay with LanCache-NG.\n\n"
    DNS_UPSTREAM_SERVERS="" DNS_UPSTREAM_ZONES="" DNS_UPSTREAM_UNSIGNED_ZONES=""
    if ! confirm "Use an external DNS server?" "${use_yn}"; then
        return 0
    fi
    while true; do
        ask_list entries "DNS server IPs (space or comma separated)" "${servers}" "DNS server" dns_upstream_server_problem "${own}"
        dns_upstream_answers "${entries[@]}" && break
        confirm "A server did not answer. Try it anyway (rolled back if still dead)?" "N" && break
    done
    DNS_UPSTREAM_SERVERS=$(dns_names_joined "${entries[@]}") || exit $?
    printf "  all: every name LanCache-NG does not answer itself goes to\n"
    printf "  this server. domains: only the domains you list (for example\n"
    printf "  fritz.box or firma.local) go there; LanCache-NG looks up all\n"
    printf "  other names on the internet itself.\n"
    ask_checked scope "Forward all names, or only some domains? [all/domains]" "${scope}" is_dns_forward_scope "Not 'all' or 'domains'" 0 lower_case
    if [[ "${scope}" = domains ]]; then
        ask_list entries "Domains to forward (space or comma separated)" "${zones}" "domain" dns_forward_zone_problem "${lan} ${reverse}"
        DNS_UPSTREAM_ZONES=$(dns_forward_zones_form "${entries[*]}") || exit $?
    fi
    printf "  DNSSEC checks stay on. Private domains of your network have\n"
    printf "  no signature; name them here, or their lookups fail.\n"
    printf "  Example: fritz.box lan.local. With none, such names stop\n"
    printf "  resolving. Your own LAN zones (%s) always work.\n" "${lan}"
    ask_list --none none entries "Private domains without DNSSEC (space or comma, 'none')" "${unsigned:-none}" "private domain" \
        dns_upstream_zone_problem "${lan}" "${DNS_UPSTREAM_ZONES}"
    DNS_UPSTREAM_UNSIGNED_ZONES=$(dns_names_joined "${entries[@]}") || exit $?
}

# What: asks for local private PTR zones; kea needs them on
# Why: Kea writes its PTR records into these zones
# From: Issue #1918 | PR #1858
prompt_dns_local_reverse_zones() {
    local current="$1" dhcp_mode="$2" yn
    if [[ "${dhcp_mode}" = "kea" ]]; then
        DNS_LOCAL_REVERSE_ZONES=1
        print_ok "Local reverse zones on: Kea writes PTR records for its leases"
        return 0
    fi
    yn=$(flag_yn "${current}") || exit $?
    printf "  Reverse lookups (IP to name, PTR) of private networks go to\n"
    printf "  the external DNS server or the internet. LanCache-NG can\n"
    printf "  answer them itself instead, from its own reverse zones.\n\n"
    confirm_flag DNS_LOCAL_REVERSE_ZONES "Answer private reverse lookups locally?" "${yn}"
}

# What: true for a boot filename without blank or comma
# Why: dnsmasq dhcp-boot splits its fields at commas
# From: Issue #450
is_valid_dhcp_proxy_boot_filename() {
    local filename="${1:-}"
    [[ -n "${filename}" && "${#filename}" -le 255 ]] || return 1
    [[ "${filename}" != *[[:space:],]* ]] || return 1
    # What: rejects line breaks, shell or .env metachars
    # Why: a later .env write fails after earlier steps ran
    # From: Issue #1683 | PR #1858
    env_value_is_safe "${filename}"
}

# What: dies on a PXE server or filename without the other
# Why: dnsmasq answers no PXE client with a half missing
# From: Issue #1683 | PR #1858
require_complete_pxe_boot_pointer() {
    local server="$1" filenames="$2$3" where="$4" next="$5"
    [[ -z "${server}" || -n "${filenames}" ]] \
        || die "PXE boot-pointer support ${where} has the server ${server} but no boot filename. Set DHCP_PROXY_PXE_BOOT_FILENAME_BIOS or DHCP_PROXY_PXE_BOOT_FILENAME_UEFI, or leave DHCP_PROXY_PXE_BOOT_SERVER empty; ${next}"
    [[ -n "${server}" || -z "${filenames}" ]] \
        || die "PXE boot-pointer support ${where} has a boot filename but no server. Set DHCP_PROXY_PXE_BOOT_SERVER, or leave both boot filenames empty; ${next}"
}

# What: host IPv4 rows "ip prefix dev"; lan: SOT-skipped out
# Why: one parser; LANs may use 172.x, so skip by device
# From: Issue #1683 | PR #1858
host_ipv4_addresses() {
    local scope="${1:-all}" addrs rows skip line dev prefix
    local -a prefixes
    addrs=$(ip -4 addr show) || return $?
    rows=$(awk '
        /^[0-9]+: / { dev = $2; sub(/:$/, "", dev); sub(/@.*/, "", dev) }
        $1 == "inet" { split($2, a, "/"); print a[1], a[2], dev }
    ' <<< "${addrs}") || return $?
    if [[ "${scope}" != lan ]]; then
        [[ -z "${rows}" ]] || printf '%s\n' "${rows}"
        return 0
    fi
    skip=$(prod_env_default STATS_HOST_IF_SKIP) || exit $?
    list_items_into prefixes "${skip}"
    while read -r line; do
        [[ -n "${line}" ]] || continue
        dev=${line##* }
        for prefix in "${prefixes[@]}"; do
            [[ "${dev}" == "${prefix}"* ]] && continue 2
        done
        printf '%s\n' "${line}"
    done <<< "${rows}"
}

# What: prints rows of host_ipv4_addresses, indented
# Why: the operator picks the LAN IP from this list
# From: Issue #1683
print_host_addresses() {
    awk '{ print "    " $1 "/" $2 " dev " $3 }' <<< "$1" || exit $?
}

# What: address listing failed with $1; $2 = warn goes on
# Why: a caller that can ask for the IP may go on
# From: Issue #1683 | PR #2017
print_host_addresses_failed() {
    local text="Failed to list the IPv4 addresses of this host (exit $1)."
    if [[ "${2:-}" = warn ]]; then
        print_warn "${text}${3:+ $3}"
    else
        print_error "${text}"
    fi
}

# What: the next IPv4 address after $1 (last octet + 1)
# Why: one default for a second address of a host
# From: Issue #1683 | PR #2017
next_ipv4() {
    printf '%s.%s\n' "${1%.*}" "$((10#${1##*.} + 1))"
}

# What: $1 = free, taken or unknown: IP $2 in $3's LAN
# Why: an IP that two devices hold breaks both
# From: Issue #1683 | PR #2020
lan_ip_state_into() {
    local -n _ls_ref="$1"
    local ip="$2" dev="$3" version out rc=0
    _ls_ref=unknown
    install_missing_tools arping
    version=$(arping -V 2>&1) || rc=$?
    if [[ "${version}" == *iputils* ]]; then
        rc=0
        out=$(arping -D -c 2 -w 3 -I "${dev}" "${ip}" 2>&1) || rc=$?
        case "${rc}" in
            0) _ls_ref=free ;;
            1) _ls_ref=taken ;;
            *) ;;
        esac
    else
        # What: the arping of Thomas Habets; count decides
        # Why: -D is only a display option; errors exit 1
        # From: Issue #1683 | PR #2020
        rc=0
        out=$(timeout 10 arping -0 -c 2 -i "${dev}" "${ip}" 2>&1) || rc=$?
        if [[ "${out}" =~ ([0-9]+)\ packets\ received ]]; then
            _ls_ref=taken
            [[ "${BASH_REMATCH[1]}" != 0 ]] || _ls_ref=free
        fi
    fi
    [[ "${_ls_ref}" != unknown ]] || print_warn "arping gave no usable answer for ${ip} on ${dev} (exit ${rc}): ${out##*$'\n'}"
}

# What: offers ip addr add for each IP this host lacks
# Why: compose cannot bind an IP that no interface holds
# From: Issue #1683
ensure_host_ipv4() {
    local ref="" ip addrs="" found prefix="" dev="" state asks=1 by_hand
    local -a ref_ips=() missing_ips=() unsure=()
    list_items_into ref_ips "$1"
    shift
    # What: IPs go on the device of the first known one
    # Why: same link and subnet; no guessed device or mask
    # From: Issue #1683 | PR #2020
    addrs=$(host_ipv4_addresses) || print_host_addresses_failed "$?" warn
    for ip in "${ref_ips[@]}"; do
        found=$(row_value "${ip}" ' ' "${addrs}") || continue
        read -r prefix dev <<< "${found}" || exit $?
        ref="${ip}"
        break
    done
    [[ "${WIZARD_INTROSPECT_MODE}" = 1 ]] || terminal_available || asks=0
    # What: every IP is checked before the first is added
    # Why: a taken one stops the run with the host unchanged
    # From: Issue #1683 | PR #2020
    for ip in "$@"; do
        # What: an empty IP is one the stack does not use
        # Why: without HTTPS there is no second IP
        # From: Issue #1683
        [[ -n "${ip}" ]] || continue
        # What: loopback IPs count as present
        # Why: the kernel answers 127/8 without an entry
        # From: Issue #1683 | PR #2017
        if row_value "${ip}" ' ' "${addrs}" > /dev/null || is_loopback_ip "${ip}"; then
            print_ok "${ip} already assigned"
            continue
        fi
        print_warn "${ip} not yet assigned to an interface"
        missing_ips+=("${ip}")
        [[ "${asks}" = 1 ]] || continue
        # What: list-prompts, a missing link: no check
        # Why: introspection sends and installs nothing
        # From: Issue #1683 | PR #2020
        [[ -n "${dev}" && "${WIZARD_INTROSPECT_MODE}" != "1" ]] || continue
        lan_ip_state_into state "${ip}" "${dev}"
        [[ "${state}" != taken ]] \
            || die "${ip} belongs to another device in the LAN of ${dev}. Choose another IP; no IP was added."
        [[ "${state}" = free ]] || unsure+=("${ip}")
    done
    (( ${#missing_ips[@]} )) || return 0
    [[ "${asks}" = 1 ]] \
        || die "Not an address of this host: ${missing_ips[*]}. Add it to the interface of your LAN, then run the command again; no IP was added and nothing was registered."
    for ip in "${missing_ips[@]}"; do
        by_hand=0
        ! list_has "${ip}" "${unsure[@]}" || by_hand=1
        [[ "${by_hand}" = 0 ]] || print_warn "Check that no other device uses ${ip} before you add it."
        if [[ -z "${dev}" || "${by_hand}" = 1 ]]; then
            print_warn "Add ${ip} to the interface of your LAN${ref:+ (it carries ${ref})}."
            continue
        fi
        if confirm "Add now? (ip addr add ${ip}/${prefix} dev ${dev})" "Y"; then
            if [[ "${WIZARD_INTROSPECT_MODE}" = "1" ]]; then
                # What: introspection skips ip addr add
                # Why: list-prompts only walks the prompts
                # From: Issue #1176
                print_skip "Adding ${ip} to ${dev}: list-prompts changes nothing"
            elif ip addr add "${ip}/${prefix}" dev "${dev}"; then
                print_ok "${ip} added (not persistent)"
            else
                print_warn "Adding failed (exit $?) — please add manually"
            fi
        fi
    done
    printf "\n"
    print_warn "For persistent configuration after reboot:"
    printf "    netplan:    sudo nano /etc/netplan/01-netcfg.yaml\n"
    printf "    interfaces: sudo nano /etc/network/interfaces\n"
}

# What: internet-route source IP, else the first LAN IP
# Why: the route source is right on multi-homed hosts
# From: Issue #1683 | PR #1858
detect_lan_ip() {
    local ip routes addrs probe

    # What: the SOT probe target without its port
    # Why: ip route get takes an address; nothing is sent
    # From: Issue #1683 | PR #2017
    probe=$(prod_env_default ROUTE_PROBE_TARGET) || exit $?
    if routes=$(ip -4 route get "${probe%:*}"); then
        ip=$(awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}' <<< "${routes}") || exit $?
        if [[ -n "${ip}" ]] && is_valid_ipv4 "${ip}"; then
            printf '%s\n' "${ip}"
            return 0
        fi
    fi

    addrs=$(host_ipv4_addresses lan) \
        || { print_host_addresses_failed "$?"; return 2; }
    ip=$(awk 'NR == 1 { print $1 }' <<< "${addrs}") || exit $?
    if [[ -n "${ip}" ]] && is_valid_ipv4 "${ip}"; then
        printf '%s\n' "${ip}"
        return 0
    fi

    return 1
}

# What: fills array $1 with "ip port/proto" binds of a stack
# Why: compose owns ports and addresses; no list is copied
# From: Issue #1683 | PR #2020
stack_binds_into() {
    local -n _sb_ref="$1"
    local text
    shift
    text=$(stack_bind_rows "$@") || exit $?
    [[ -n "${text}" ]] || die "No service that $1 starts publishes a port; check SERVICES_STOPPED and the compose override."
    mapfile -t _sb_ref <<< "${text}" || exit $?
}

# What: binds of stack $1 with .env $2 and settings $3..
# Why: an answer is checked before any file holds it
# From: Issue #1683 | PR #2020
stack_bind_rows() (
    local dir="$1" env_file="$2" tmp stack file rows names svc bind settings
    local -a services=() wanted=()
    local -A runs=()
    shift 2
    work_path tmp -d
    stack="${tmp}/${PROD_STACK_REL}"
    mkdir -p -- "${stack}" || die "Failed to create ${stack} (exit $?)."
    settings=$(stack_settings_dir "${dir}") || exit $?
    for file in "${dir}/docker-compose.yml" "${COMPOSE_OVERRIDE_FILES[@]/#/"${settings}/"}"; do
        [[ ! -f "${file}" ]] || ln -s -- "${file}" "${stack}/" \
            || die "Failed to link ${file} (exit $?)."
    done
    # What: a value for each setting compose wants by name
    # Why: images and keys do not change a bind
    # From: Issue #1683 | PR #2020
    names=$(grep -oE '\$\{[A-Z][A-Z_]*(:\?|\})' "${dir}/docker-compose.yml" \
        | tr -cd 'A-Z_\n' | awk '!/^SOT_/ && !/_DIR$/ && $0 != "IP_HTTP" && !seen[$0]++ { print $0 "=preview" }') \
        || die "Failed to read the settings of ${dir}/docker-compose.yml (exit $?)."
    {
        for file in "${env_file}" "${env_file:+${env_file}.local}"; do
            [[ ! -f "${file}" ]] || { cat -- "${file}" && printf '\n'; } || exit $?
        done
        printf '%s\n' "${names}" "$@"
    } > "${stack}/.env" || die "Failed to write ${stack}/.env (exit $?)."
    rows=$(compose_config_value "${stack}" "${stack}/.env" \
        ".services | to_entries[] | .key as \$svc | .value.ports[]?
            | \"\(\$svc) \(.host_ip // \$any) \(.published)/\(.protocol)\"" --arg any 0.0.0.0) || exit $?
    [[ -n "${rows}" ]] || die "The compose config of ${dir} publishes no port."
    # What: a service that stays stopped binds nothing
    # Why: its port may serve another program
    # From: Issue #1683 | PR #2020
    names=$(cut -d" " -f1 <<< "${rows}" | sort -u) || exit $?
    mapfile -t services <<< "${names}" || exit $?
    wanted_stack_services wanted "${stack}/.env" "${services[@]}"
    for svc in "${wanted[@]}"; do runs["${svc}"]=1; done
    while read -r svc bind; do
        [[ -z "${runs["${svc}"]:-}" ]] || printf '%s\n' "${bind}"
    done <<< "${rows}"
)

# What: $1 = bound address $2 as plain IPv4; * is 0.0.0.0
# Why: ss and docker add brackets, %device and ::ffff:
# From: Issue #1683 | PR #2020
bind_address_form() {
    local -n _bf_ref="$1"
    local addr="$2"
    addr="${addr#\[}"
    addr="${addr%\]}"
    addr="${addr%%\%*}"
    [[ "${addr}" != ::ffff:*.* ]] || addr="${addr#::ffff:}"
    [[ "${addr}" != "*" ]] || addr=0.0.0.0
    _bf_ref="${addr}"
}

# What: true if plain bound address $1 covers IP $2
# Why: one owner; 0.0.0.0 holds the port of every IP
# From: Issue #1683 | PR #2020
bind_covers_ip() {
    [[ "$1" = "$2" || "$1" = 0.0.0.0 ]]
}

# What: $1 = who holds binds $4.. on IP $2 (or own), not $3
# Why: $3 are our own ports; a busy one fails only at start
# From: Issue #1683 | PR #2020
port_holders_into() {
    local -n _ph_ref="$1"
    local on="$2" own="$3" sockets proto addr rest bind ip form
    shift 3
    _ph_ref=""
    sockets=$(ss -H -ltnup) \
        || die "Failed to list the port listeners of this host (exit $?)."
    for bind in "$@"; do
        ip="${on:-${bind% *}}"
        ! list_has "${ip} ${bind#* }" "${own}" || continue
        while read -r proto _ _ _ addr rest; do
            [[ "${addr##*:}/${proto}" = "${bind#* }" ]] || continue
            bind_address_form form "${addr%:*}"
            if [[ "${ip}" = 0.0.0.0 ]] || bind_covers_ip "${form}" "${ip}"; then
                _ph_ref+="    ${bind#* } on ${ip}: ${addr} ${rest}"$'\n'
            fi
        done <<< "${sockets}"
    done
}

# What: $1 = first free IP for binds $4 of IP $2
# Why: a refused IP needs a suggestion that works
# From: Issue #1683 | PR #1858
free_bind_ip_into() {
    local -n _fi_ref="$1" _fi_all="$3" _fi_moving="$4"
    local current="$2" own="$5" loopback="${6:-0}" addrs candidate bind taken held n count
    local -a candidates=()
    _fi_ref=""
    addrs=$(host_ipv4_addresses lan) \
        || { print_host_addresses_failed "$?"; exit 2; }
    while read -r candidate _; do
        [[ -z "${candidate}" ]] || candidates+=("${candidate}")
    done <<< "${addrs}"
    # What: loopback IPs only where the caller allows them
    # Why: primary clients reach the stack over the LAN only
    # From: Issue #1683 | PR #2017
    if [[ "${loopback}" = 1 ]]; then
        addrs=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
        count=$(prod_env_default SECONDARY_LOOPBACK_CANDIDATES) || exit $?
        for (( n = 1; n <= count; n++ )); do candidates+=("${addrs%.*}.${n}"); done
    fi
    for candidate in "${candidates[@]}"; do
        [[ "${candidate}" != "${current}" ]] || continue
        taken=0
        for bind in "${_fi_moving[@]}"; do
            ! list_has "${candidate} ${bind#* }" "${_fi_all[@]}" || taken=1
        done
        [[ "${taken}" = 0 ]] || continue
        port_holders_into held "${candidate}" "${own}" "${_fi_moving[@]}"
        [[ -z "${held}" ]] || continue
        _fi_ref="${candidate}"
        return 0
    done
}

# What: checks the binds $2 on IP $1; asks if one is taken
# Why: in $(...) the prompt text would land in the value
# From: Issue #1683 | PR #1858
choose_bind_ip() {
    local -n _bind_ref="$1" _bind_all="$2"
    local own="$3" hint="$4" loopback="${5:-0}" held suggestion asked i
    local -a moving=()

    while true; do
        moving=()
        for i in "${!_bind_all[@]}"; do
            [[ "${_bind_all[i]% *}" != "${_bind_ref}" ]] || moving+=("${_bind_all[i]}")
        done
        # What: the stack's own binds are kept unchecked
        # Why: its running containers hold those ports
        # From: Issue #1683
        port_holders_into held "${_bind_ref}" "${own}" "${moving[@]}"
        [[ -n "${held}" ]] || return 0

        print_warn "Ports of the stack are already in use for bind IP ${_bind_ref}."
        printf '%s' "${held}" >&2

        # What: without a terminal the conflict ends the run
        # Why: another bind IP can only be offered by asking
        # From: Issue #1683 | PR #2017
        if ! terminal_available; then
            die "No usable bind IP: ${hint}"
        fi

        asked="${_bind_ref}"
        free_bind_ip_into suggestion "${asked}" "$2" moving "${own}" "${loopback}"
        ask_checked "$1" "Use another bind IP" "${suggestion:-${_bind_ref}}" is_valid_ipv4 "Invalid IPv4 address"
        for i in "${!_bind_all[@]}"; do
            [[ "${_bind_all[i]% *}" != "${asked}" ]] || _bind_all[i]="${_bind_ref} ${_bind_all[i]#* }"
        done
    done
}

# What: dies if a bind of $2.. is busy or needed twice
# Why: compose also binds addresses nobody was asked for
# From: Issue #1683 | PR #2020
require_free_binds() {
    local own="$1" held twice
    shift
    twice=$(printf '%s\n' "$@" | sort | uniq -d) || die "Failed to compare the port binds (exit $?)."
    if [[ -n "${twice}" ]]; then
        twice=$(lines_joined ', ' "${twice}") || exit $?
        die "The stack would bind the same address twice: ${twice}. Choose another IP; nothing was changed."
    fi
    port_holders_into held "" "${own}" "$@"
    [[ -n "${held}" ]] || return 0
    print_warn "Ports of the stack are already in use:"
    printf '%s' "${held}" >&2
    die "Free these ports or choose another IP; nothing was changed."
}

# What: $1 = the binds a stack holds now, one per line
# Why: its running containers may keep these ports
# From: Issue #1683 | PR #2017
own_binds_into() {
    local -n _ob_ref="$1"
    local -a _ob_rows=()
    shift
    stack_binds_into _ob_rows "$@" || exit $?
    printf -v _ob_ref '%s\n' "${_ob_rows[@]}"
}

# What: free ports for the LAN IPs $1 (http) and $2 (https)
# Why: install and update-ip check binds $3 the same way
# From: Issue #1683 | PR #2017
choose_lan_binds() {
    local -n _lb_binds="$3"
    choose_bind_ip "$1" "$3" "$4" "nothing was changed."
    if [[ -n "${!2}" ]]; then
        # What: equal IPs stop before the second question
        # Why: its answer would move the binds of both
        # From: Issue #1683
        require_separate_lan_ips "${!1}" "${!2}"
        choose_bind_ip "$2" "$3" "$4" "nothing was changed."
        require_separate_lan_ips "${!1}" "${!2}"
    fi
    require_free_binds "$4" "${_lb_binds[@]}"
}

# What: validates IPv4 CIDR with prefix 1-32
# Why: rejects bad masks before DHCP config is written
# From: Issue #1683 | PR #1858
is_valid_cidr() {
    local net bits
    ipv4_cidr_split "$1" net bits && (( bits >= 1 ))
}

# What: true for a DHCP_MODE value the SOT lists
# Why: unknown modes must be rejected, not defaulted
# From: Issue #1683 | PR #1858
is_valid_dhcp_mode() {
    local modes
    local -a known
    modes=$(prod_env_default DHCP_MODES) || exit $?
    list_items_into known "${modes}"
    list_has "$1" "${known[@]}"
}

# What: a DHCP mode in lower case; old disabled is off
# Why: one spelling for the answer and the stored value
# From: Issue #1683 | PR #2017
dhcp_mode_normalized() {
    local mode="${1,,}"
    [[ "${mode}" != "disabled" ]] || mode="off"
    printf '%s\n' "${mode}"
}

# What: a stored DHCP_MODE gets the answer spelling
# Why: the ui accepts only the SOT words
# From: Issue #1683 | PR #1980
migrate_dhcp_mode_for_update() {
    local env_file="$1" mode normalized
    mode=$(get_env_var DHCP_MODE "${env_file}" last only) || exit $?
    normalized=$(dhcp_mode_normalized "${mode}") || exit $?
    if [[ "${normalized}" != "${mode}" ]] && is_valid_dhcp_mode "${normalized}"; then
        set_env_key DHCP_MODE "${normalized}" "${env_file}" || exit $?
        print_ok "Migrated legacy DHCP_MODE=${mode} to ${normalized}"
    fi
}

# What: the session lifetime in .env $1, checked, or empty
# Why: a bad value must not yield a never-expiring cookie
# From: Issue #1683 | PR #1858
stored_ui_session_ttl() {
    local value max
    value=$(get_env_var UI_SESSION_TTL_SECONDS "$1") || exit $?
    max=$(prod_env_default UI_SESSION_TTL_MAX_SECONDS) || exit $?
    [[ -z "${value}" ]] || uint_in_range "${value}" 1 "${max}" \
        || die "UI_SESSION_TTL_SECONDS in $1 must be a whole number of seconds from 1 to ${max}."
    printf '%s\n' "${value}"
}

# What: writes the role and COMPOSE_PROFILES to the .env
# Why: compose starts only the services of these profiles
# From: Issue #1683 | PR #1912
set_compose_profiles() {
    local stack_dir="$1" env_file="$2" existing result
    if (( $# > 2 )); then
        existing="$3"
    else
        existing=$(get_env_var COMPOSE_PROFILES "${env_file}" last only) || exit $?
    fi
    result=$(compose_profiles_for "${stack_dir}" "${existing}") || exit $?
    set_env_key COMPOSE_PROFILES "${result}" "${env_file}" || return $?
    # What: the role itself, as one stored value
    # Why: install_dir_is reads it before path or LISTEN_IP
    # From: Issue #1683 | PR #2020
    set_env_key DNS_REPLICATION_ROLE "${result%%,*}" "${env_file}"
}

# What: the SOT role name of stack dir $1
# Why: profile and state dirs follow the same role
# From: Issue #1683
stack_role_name() {
    local key=DNS_REPLICATION_ROLE
    if [[ -n "$1" ]] && install_dir_is secondary "$1"; then
        key=DNS_REPLICATION_ROLE_SECONDARY
    fi
    prod_env_default "${key}"
}

# What: the role of a dir, then its own profiles, as text
# Why: the .env and every compose run name the same set
# From: Issue #1683 | PR #2020
compose_profiles_for() {
    local stack_dir="$1" existing="$2" profile result primary secondary
    local -a profiles kept
    # What: role names from the SOT; the .env tells which
    # Why: install_dir_is owns the role of a dir
    # From: Issue #1683 | PR #2017
    primary=$(prod_env_default DNS_REPLICATION_ROLE) || exit $?
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    result=$(stack_role_name "${stack_dir}") || exit $?
    kept=("${result}")

    list_items_into profiles "${existing}"
    for profile in "${profiles[@]}"; do
        case "${profile}" in
            ssl|dhcp-kea|dhcp-proxy|ntp|logging|"${primary}"|"${secondary}") continue ;;
            *) ;;
        esac
        ! list_has "${profile}" "${kept[@]}" || continue
        kept+=("${profile}")
        result+=",${profile}"
    done
    printf '%s\n' "${result}"
}

# What: yes/no prompt; y, yes, n or no, any case
# Why: one owner of the yes/no words and of the hint
# From: Issue #1683 | PR #1858
confirm() {
    local prompt="$1" default="${2:-N}" hint="[y/N]"
    # What: the capital letter of the hint marks the default
    # Why: built here, so hint and default cannot disagree
    # From: Issue #1683 | PR #2017
    [[ "${default}" != "Y" ]] || hint="[Y/n]"
    # What: ask again until the answer is y, yes, n or no.
    # Why: a typo must not count as no and skip the step.
    # From: Issue #1683
    local answer
    ask_checked answer "${prompt} ${hint}" "${default}" is_yes_no "Answer y or n" 0 lower_case
    is_yes "${answer}"
}

# What: true if answer $1 means yes
# Why: the check and the reading know the same words
# From: Issue #1683
is_yes() {
    [[ "$1" = y || "$1" = yes ]]
}

# What: true for y, yes, n or no (lower case)
# Why: any other word must be asked again
# From: Issue #1683
is_yes_no() {
    is_yes "$1" || [[ "$1" = n || "$1" = no ]]
}

# What: $1 in lower case
# Why: ask_checked takes its normalizer as a function name
# From: Issue #1683 | PR #2017
lower_case() {
    printf '%s\n' "${1,,}"
}

# What: sets $1 to 1 when a yes/no question gets a yes
# Why: one owner of an answer kept as a 1/0 setting
# From: Issue #1683 | PR #2017
confirm_flag() {
    local -n _confirm_flag_ref="$1"
    _confirm_flag_ref=0
    ! confirm "$2" "$3" || _confirm_flag_ref=1
}

# What: true if channel $1 is not the default channel
# Why: every other channel holds untested daily builds
# From: Issue #1683 | PR #1858
is_experimental_channel() {
    local default asked
    default=$(lancache_sot_value install_channel release) || exit $?
    default=$(lancache_stack_pointer_channel_for "${default}") || exit $?
    asked=$(lancache_stack_pointer_channel_for "$1") || exit $?
    [[ "${asked}" != "${default}" ]]
}

# What: warns that channel $1 holds untested builds
# Why: one owner of the warning text of such a channel
# From: Issue #1683 | PR #2017
warn_experimental_channel() {
    print_warn "The $1 channel is experimental: untested daily builds that may break the stack; not for production use."
}

# What: a new install from channel $1 asks once if untested
# Why: a preset and a typed channel take the same path
# From: Issue #1683
confirm_install_channel() {
    [[ "$2" = install && -z "${LANCACHE_CHANNEL_CONFIRMED:-}" ]] || return 0
    is_experimental_channel "$1" || return 0
    warn_experimental_channel "$1"
    confirm "Install from $1 anyway?" "N" || return 1
    export LANCACHE_CHANNEL_CONFIRMED=1
}

# What: sets LANCACHE_IMAGE_CHANNEL: preset, else asked
# Why: install and secondary ask the same question
# From: Issue #1683 | PR #2017
choose_lancache_channel() {
    local default="$1" role="$2" selectable channel_hint offered current
    selectable=$(lancache_selectable_channels) || exit $?
    if [[ -n "${LANCACHE_IMAGE_CHANNEL:-}" ]]; then
        validate_lancache_image_channel "${LANCACHE_IMAGE_CHANNEL}"
        # What: a former channel name gets its new name
        # Why: a former name has no stack tag of its own
        # From: Issue #1683 | PR #1858
        current=$(lancache_stack_pointer_channel_for "${LANCACHE_IMAGE_CHANNEL}") || exit $?
        if [[ "${current}" != "${LANCACHE_IMAGE_CHANNEL}" ]]; then
            print_warn "LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL} is now called ${current}; using ${current}."
            LANCACHE_IMAGE_CHANNEL="${current}"
        fi
        print_ok "Using the channel already set via LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL}."
        confirm_install_channel "${LANCACHE_IMAGE_CHANNEL}" "${role}" \
            || die "Install cancelled; nothing was changed."
        return 0
    fi
    list_has "${default}" "${selectable}" \
        || die "The default channel '${default}' is not a channel setup.sh offers."
    while IFS= read -r offered; do
        if is_experimental_channel "${offered}"; then
            printf "  %s — experimental daily builds; they may break; not for production.\n" "${offered}"
        else
            printf "  %s — tested releases; the recommended default.\n" "${offered}"
        fi
    done <<< "${selectable}"
    printf "\n"
    channel_hint=$(lines_joined / "${selectable}") || exit $?
    while true; do
        ask_checked LANCACHE_IMAGE_CHANNEL "Release channel [${channel_hint}]" "${default}" \
            is_offered_channel "Not a channel" 0 lower_case
        confirm_install_channel "${LANCACHE_IMAGE_CHANNEL}" "${role}" || continue
        print_ok "Using the ${LANCACHE_IMAGE_CHANNEL} channel."
        return 0
    done
}

# What: true for an offered channel; else prints the reason
# Why: prompt, argument and stored value get one text
# From: Issue #1683 | PR #2017
is_offered_channel() {
    local selectable reason
    selectable=$(lancache_selectable_channels) || exit $?
    list_has "$1" "${selectable}" && return 0
    reason=$(retired_channel_reason "$1") || exit $?
    selectable=$(lines_joined / "${selectable}") || exit $?
    printf "'%s' is %s; use one of: %s\n" "$1" "${reason:-not offered}" "${selectable}"
    return 1
}

# What: why channel $1 was retired; empty if it never was
# Why: the operator must learn why the name is refused
# From: Issue #1683 | PR #1858
retired_channel_reason() {
    local retired why
    retired=$(lancache_release_rows retired) || exit $?
    ! why=$(row_value "$1" ' ' "${retired}") || printf 'no longer supported (%s)\n' "${why}"
}

# What: runs a broadcast DHCP probe before Kea activation
# Why: stops or warns before a second DHCP server exists
# From: Issue #1683 | PR #1858
run_kea_dhcp_activation_preflight() {
    local env_file="$1" output="" count="" error="" running svc server_identifier="" probe_rc=0

    if [[ "${DHCP_MODE}" != "kea" ]]; then
        print_skip "DHCP activation preflight: DHCP_MODE is '${DHCP_MODE}', not kea"
        return 0
    fi

    print_step "DHCP activation preflight"
    printf "  Probe-only check: the dhcp container probes the LAN once; no DHCP server starts.\n"

    # What: the dhcp container runs the probe
    # Why: only it is on the host network
    # From: Issue #1683 | PR #1985
    svc=$(prod_env_default DHCP_SERVICE) || exit $?
    running=$(stack_container_ids "${INSTALL_DIR}" "${env_file}" --status running "${svc}") || exit $?
    if [[ -z "${running}" ]]; then
        DHCP_RUNLEVEL=off stack_compose "${INSTALL_DIR}" "${env_file}" up -d --no-deps "${svc}" \
            || die "Failed to start ${svc} for the DHCP probe (exit $?)."
    fi
    output=$(stack_compose "${INSTALL_DIR}" "${env_file}" exec -T "${svc}" lancache-ng ui dhcp-probe) || probe_rc=$?
    if [[ -z "${running}" ]]; then
        stack_compose "${INSTALL_DIR}" "${env_file}" stop "${svc}" || die "Failed to stop ${svc} again (exit $?)."
    fi
    if [[ "${probe_rc}" -ne 0 ]] || ! count=$(json_value '.servers | length' "${output}") \
        || ! error=$(json_value .error "${output}") || [[ -n "${error}" ]]; then
        print_warn "DHCP discovery preflight did not complete: ${error:-no probe answer}"
        print_warn "Kea activation will require an explicit confirmation because the safety check did not complete."
    # What: the server address of the first DHCP offer
    # Why: names the existing server in the warning
    # From: Issue #1683 | PR #1912
    elif [[ "${count}" != 0 ]]; then
        server_identifier=$(json_value '.servers[0].server' "${output}") || die "Cannot read the probe answer (exit $?)."
        print_warn "An existing DHCP server answered before Kea activation: ${server_identifier:-unknown}"
        print_warn "Kea would become a second active DHCP server if you continue."
    else
        print_ok "No DHCP server answer was detected before Kea activation."
        return 0
    fi
    confirm "Continue with Kea activation anyway?" "N" || die "Cancelled DHCP activation."
}

# What: true if the command resolves on PATH
# Why: command -v prints the path; callers need only the rc
# From: Issue #1683 | PR #1912
command_available() {
    command -v "$1" > /dev/null
}

# What: the host package manager; empty when none is known
# Why: one detection order for every install path
# From: Issue #1683 | PR #1858
host_package_manager() {
    local manager
    for manager in apt-get dnf yum pacman apk; do
        if command_available "${manager}"; then
            printf '%s\n' "${manager}"
            return 0
        fi
    done
}

# What: apt-get install without recommends, no prompt
# Why: one flag set for every apt install in this script
# From: Issue #1683 | PR #1858
apt_install() {
    apt-get install -y --no-install-recommends "$@"
}

# What: one info line before a package install
# Why: requirements are installed without a question
# From: Issue #1683
announce_install() {
    local reason="$1"
    shift
    print_step "Installing requirements: ${reason} ($*)"
}

# What: refreshes the apt index; $1 says what it stops
# Why: apt installs only what a fresh index names
# From: Issue #1683
apt_index_refresh() {
    apt-get update -y || die "apt-get update failed (exit $?); $1"
}

# What: installs RPM packages with manager $1
# Why: Docker and the tools take one command
# From: Issue #1683
rpm_install() {
    "$1" install -y "${@:2}" || die "Failed to install ${*:2} (exit $?)."
}

# What: installs packages via apt, dnf, yum, pacman or apk
# Why: one install path for every manager; unknown fails
# From: Issue #1683 | PR #1858
install_packages() {
    local reason="$1" manager
    shift
    local packages=("$@")

    announce_install "${reason}" "${packages[@]}"
    manager=$(host_package_manager) || return $?
    case "${manager}" in
        apt-get)
            apt_index_refresh "${packages[*]} not installed."
            apt_install "${packages[@]}"
            ;;
        dnf|yum) rpm_install "${manager}" "${packages[@]}" ;;
        pacman) pacman -Syu --noconfirm "${packages[@]}" ;;
        apk) apk_install "${packages[@]}" ;;
        *) die "No supported package manager found. Please install these packages manually, then rerun setup.sh: ${packages[*]}" ;;
    esac
}

# What: apk index refresh and install in one call
# Why: Docker sits in Alpine's community repository
# From: Issue #1683 | PR #1858
apk_install() {
    local out rc=0
    apk update || die "apk update failed (exit $?); nothing was installed."
    out=$(apk add "$@" 2>&1) || rc=$?
    printf '%s\n' "${out}"
    [[ "${rc}" -eq 0 ]] && return 0
    print_error "apk add $* failed (exit ${rc}). Docker needs the community repository enabled in /etc/apk/repositories."
    return 1
}

# What: true if apt has a candidate version for the package
# Why: an empty or (none) candidate cannot be installed
# From: Issue #1683 | PR #1858
apt_package_available() {
    local version
    version=$(apt_package_candidate_version "$1") \
        || die "Cannot read the apt candidate of $1 (exit $?)."
    [[ -n "${version}" && "${version}" != "(none)" ]]
}

# What: reads the version apt would install now
# Why: callers branch on version before installing
# From: Issue #1683 | PR #1858
apt_package_candidate_version() {
    local policy
    policy=$(apt-cache policy "$1") || die "apt-cache policy $1 failed (exit $?)."
    awk '/^[[:space:]]*Candidate:/ {print $2; exit}' <<< "${policy}"
}

# What: the first apt package that passes check $1
# Why: each list names the preferred package first
# From: Issue #1683
first_apt_package() {
    local check="$1" package
    shift
    for package in "$@"; do
        "${check}" "${package}" || continue
        printf '%s\n' "${package}"
        return 0
    done
}

# What: true if apt package $1 is an available Compose v2
# Why: Trixie ships Compose v2 under the legacy name
# From: Issue #1683 | PR #1858
apt_has_compose_v2() {
    local version
    apt_package_available "$1" || return 1
    [[ "$1" = "${APT_LEGACY_COMPOSE}" ]] || return 0
    version=$(apt_package_candidate_version "$1") \
        || die "Cannot read the apt candidate of $1 (exit $?)."
    [[ "${version}" =~ ^2[.:-] ]]
}

# What: dies unless the docker client and Compose v2 run
# Why: an install step can succeed without either binary
# From: Issue #1683 | PR #1858
verify_docker_installation() {
    local out
    command_available docker \
        || die "Docker client binary is missing after installation."

    out=$(compose_v2_version) \
        || die "Docker Compose v2 is missing after installation (exit $?): ${out}"
}

# What: the docker compose version text; rc 0 when v2 runs
# Why: one probe for "is Compose usable" and the final check
# From: Issue #1683
compose_v2_version() {
    docker compose version 2>&1
}

# What: installs docker-cli only if docker is still missing
# Why: Trixie's docker.io has no /usr/bin/docker
# From: Issue #1683 | PR #1858
ensure_apt_docker_client() {
    if command_available docker; then
        return 0
    fi

    if apt_package_available "${APT_DOCKER_CLI}"; then
        print_warn "${APT_DOCKER_ENGINE} did not provide /usr/bin/docker; installing ${APT_DOCKER_CLI} for the Docker client."
        apt_install "${APT_DOCKER_CLI}" || die "Failed to install ${APT_DOCKER_CLI} (exit $?)."
    fi

    command_available docker \
        || die "Docker client binary is missing after installation. Install ${APT_DOCKER_CLI} or ${DOCKER_CE_CLI} manually, then rerun setup.sh."
}

# What: one os-release field, empty if absent
# Why: read as data, never run; /etc first: os-release(5)
# From: Issue #1683 | PR #1858
os_release_field() {
    local file text value
    for file in /etc/os-release /usr/lib/os-release; do
        [[ -r "${file}" ]] || continue
        text=$(cat -- "${file}") || die "Failed to read $1 from ${file} (exit $?)."
        value=$(row_value "$1" = "${text}") || return 0
        value="${value#[\"\']}"
        printf '%s\n' "${value%[\"\']}"
        return 0
    done
}

# What: adds Docker's apt repo when no Compose v2 package
# Why: the distro index may lack a supported package
# From: Issue #1683 | PR #1858
install_docker_apt_repo() {
    local os_id="" codename="" repo_file="" dpkg_arch="" key_dir="" key_file=""

    os_id=$(os_release_field ID) || exit $?
    codename=$(os_release_field VERSION_CODENAME) || exit $?

    case "${os_id}" in
        debian|ubuntu) ;;
        *)
            die "Docker's apt repository is only configured automatically on Debian and Ubuntu. Please install Docker and Docker Compose manually, then rerun setup.sh."
            ;;
    esac

    # What: lsb_release gives the codename if it is empty
    # Why: the apt source line of Docker needs the codename
    # From: Issue #1683 | PR #1912
    if [[ -z "${codename}" ]] && command_available lsb_release; then
        codename=$(lsb_release -cs) || die "lsb_release -cs failed (exit $?)."
    fi
    [[ -n "${codename}" ]] \
        || die "Could not determine the apt distribution codename. Please install Docker and Docker Compose manually, then rerun setup.sh."

    repo_file="/etc/apt/sources.list.d/docker.list"
    key_dir="/etc/apt/keyrings"
    key_file="${key_dir}/docker.gpg"
    # What: each repo setup step dies with its own cause
    # Why: the caller's || die names what failed
    # From: Issue #1683 | PR #1858
    apt_index_refresh "Docker's repository was not added."
    apt_install ca-certificates curl gnupg \
        || die "Failed to install ca-certificates, curl and gnupg (exit $?)."
    install -m 0755 -d "${key_dir}" || die "Failed to create ${key_dir} (exit $?)."
    # What: gpg replaces an existing key without asking
    # Why: a rerun has no terminal for gpg's question
    # From: Issue #1683
    curl "${CURL_LIMITS[@]}" -fsSL "${DOCKER_REPO_URL}/${os_id}/gpg" \
        | gpg --batch --yes --dearmor -o "${key_file}" \
        || die "Failed to install Docker's apt signing key (exit $?)."
    chmod a+r "${key_file}" || die "Failed to make Docker's apt signing key readable (exit $?)."
    dpkg_arch=$(dpkg --print-architecture) || die "dpkg --print-architecture failed (exit $?)."
    printf 'deb [arch=%s signed-by=%s] %s/%s %s stable\n' \
        "${dpkg_arch}" "${key_file}" "${DOCKER_REPO_URL}" "${os_id}" "${codename}" > "${repo_file}" \
        || die "Failed to write ${repo_file} (exit $?)."
    apt_index_refresh "Docker's repository was just added."
}

# What: installs Docker and Compose v2 on Debian/Ubuntu
# Why: distro packages are preferred over Docker's own repo
# From: Issue #1683 | PR #1858
install_docker_apt() {
    local part="$1" what="Docker and the Docker Compose plugin" compose_package="" buildx_package=""
    local -a docker_packages=()

    [[ "${part}" != compose ]] || what="the Docker Compose plugin"
    [[ "${part}" != buildx ]] || what="Docker Buildx"
    apt_index_refresh "${what} was not installed."
    if [[ "${part}" != buildx ]]; then
        compose_package=$(first_apt_package apt_has_compose_v2 "${APT_COMPOSE_PACKAGES[@]}") || die "Cannot look up the Compose v2 apt package (exit $?)."
        if [[ -z "${compose_package}" ]]; then
            print_warn "No Compose v2 package was found in the configured apt repositories. Adding Docker's official apt repository."
            install_docker_apt_repo
            compose_package=$(first_apt_package apt_has_compose_v2 "${APT_COMPOSE_PACKAGES[@]}") || die "Cannot look up the Compose v2 apt package (exit $?)."
            [[ -n "${compose_package}" ]] \
                || die "No Docker Compose v2 package found. Please install ${what} manually, then rerun setup.sh."
        fi
    fi
    # What: a Compose-only install stops after the plugin
    # Why: Docker itself is already on the host
    # From: Issue #1683 | PR #1858
    if [[ "${part}" = compose ]]; then
        apt_install "${compose_package}" || die "Failed to install ${compose_package} (exit $?)."
        return 0
    fi

    # What: installs buildx when the apt index has it
    # Why: docker buildx is needed before the first pull
    # From: Issue #1683 | PR #1858
    buildx_package=$(first_apt_package apt_package_available "${APT_BUILDX_PACKAGES[@]}") || die "Cannot look up the Buildx apt package (exit $?)."
    # What: a Buildx-only install takes the index's package
    # Why: Docker itself is already on the host
    # From: Issue #1683
    if [[ "${part}" = buildx ]]; then
        [[ -n "${buildx_package}" ]] \
            || die "The apt index has no Buildx package (${APT_BUILDX_PACKAGES[*]}). Add Docker's apt repository or install Docker Buildx manually, then rerun setup.sh."
        apt_install "${buildx_package}" || die "Failed to install ${buildx_package} (exit $?)."
        return 0
    fi

    # What: Docker's plugin picks Docker CE, else the distro
    # Why: engine and plugin come from one package source
    # From: Issue #1683 | PR #1858
    if [[ "${compose_package}" = "${DOCKER_COMPOSE_PLUGIN}" ]]; then
        docker_packages=("${DOCKER_CE_PACKAGES[@]}")
    else
        docker_packages=("${APT_DOCKER_ENGINE}")
    fi
    docker_packages+=("${compose_package}")
    [[ -n "${buildx_package}" ]] && docker_packages+=("${buildx_package}")
    apt_install "${docker_packages[@]}" || die "Failed to install ${docker_packages[*]} (exit $?)."
    # What: falls back to docker-cli for the distro engine
    # Why: Trixie ships the client in docker-cli
    # From: Issue #1683 | PR #1858
    if [[ "${docker_packages[0]}" = "${APT_DOCKER_ENGINE}" ]]; then
        ensure_apt_docker_client
    fi
}

# What: keeps only the named packages that rpm lists
# Why: rpm -q exits non-zero for each missing package
# From: Issue #1683 | PR #1858
rpm_installed_package_list() {
    local installed package

    installed=$(rpm -qa --qf '%{NAME}\n') \
        || die "Failed to read the rpm package database (exit $?)."
    for package in "$@"; do
        if list_has "${package}" "${installed}"; then
            printf '%s\n' "${package}"
        fi
    done
}

# What: lists legacy Docker packages that conflict
# Why: the operator sees removals, not an rpm error
# From: Issue #1683 | PR #1858
rpm_legacy_docker_package_list() {
    rpm_installed_package_list \
        docker \
        docker-client \
        docker-client-latest \
        docker-common \
        docker-latest \
        docker-latest-logrotate \
        docker-logrotate \
        docker-selinux \
        docker-engine-selinux \
        docker-engine
}

# What: lists installed packages that block Docker CE
# Why: the Docker guide drops podman and runc only on RHEL
# From: Issue #1683 | PR #1858
rpm_conflicting_docker_packages() {
    local os_id
    os_id=$(os_release_field ID) || exit $?
    if [[ "${os_id}" = fedora ]]; then
        # What: Fedora: only Docker-family packages must go
        # Why: stock podman and runc stay allowed
        # From: Issue #1683 | PR #1858
        rpm_installed_package_list podman-docker "${FEDORA_DOCKER_ENGINE}"
        rpm_legacy_docker_package_list
    else
        # What: RHEL-family also rejects podman and runc
        # Why: repo config must not change before the check
        # From: Issue #1683 | PR #1858
        rpm_legacy_docker_package_list
        rpm_installed_package_list \
            podman \
            runc
    fi
}

# What: fails closed with a dnf remove command
# Why: rpm conflicts mid-install would half-configure
# From: Issue #1683 | PR #1858
guard_rpm_docker_conflicts() {
    local package list
    local -a conflicts=()

    list=$(rpm_conflicting_docker_packages) \
        || die "Cannot list the installed rpm packages that conflict with Docker (exit $?)."
    while IFS= read -r package; do
        [[ -n "${package}" ]] && conflicts+=("${package}")
    done <<< "${list}"

    (( ${#conflicts[@]} == 0 )) && return 0

    die "Docker's RPM packages conflict with these installed packages: ${conflicts[*]}. Remove them first (for example: dnf remove ${conflicts[*]}), then rerun setup.sh."
}

# What: Docker's rpm repo URL for one os-release ID
# Why: Fedora, RHEL own repos; other RHEL use CentOS
# From: PR #259
docker_rpm_repo_url() {
    local dir
    case "$1" in
        fedora|rhel) dir="$1" ;;
        *) dir=centos ;;
    esac
    printf '%s/%s/docker-ce.repo\n' "${DOCKER_REPO_URL}" "${dir}"
}

# What: installs Docker via Docker's own rpm repo
# Why: Fedora and RHEL have no docker-ce in their own repos
# From: Issue #1683 | PR #1858
install_docker_rpm() {
    local manager="$1"
    shift
    local repo_url os_id needs_engine=0 package
    local packages=("$@")

    if (( ${#packages[@]} == 0 )); then
        # What: default set adds buildx and compose plugins
        # Why: full install satisfies the buildx check
        # From: Issue #1683 | PR #1858
        packages=("${DOCKER_RPM_PACKAGES[@]}")
    fi

    # What: only an engine package needs the conflict check
    # Why: a plugin alone joins a Docker that already runs
    # From: Issue #1683
    for package in "${packages[@]}"; do
        if list_has "${package}" "${DOCKER_CE_PACKAGES[@]}"; then
            needs_engine=1
        fi
    done
    if (( needs_engine )); then
        guard_rpm_docker_conflicts
    fi

    os_id=$(os_release_field ID) || exit $?
    repo_url=$(docker_rpm_repo_url "${os_id}") || exit $?
    # What: each package step dies with its own cause
    # Why: the cause is lost if only the caller dies
    # From: Issue #1683 | PR #1858
    if [[ "${manager}" = dnf ]]; then
        rpm_install dnf dnf-plugins-core
        # What: dnf5 replaces an existing Docker repo file
        # Why: a rerun would else fail on the file it wrote
        # From: Issue #1683
        dnf config-manager --add-repo "${repo_url}" \
            || dnf config-manager addrepo --overwrite --from-repofile="${repo_url}" \
            || die "Failed to add Docker's dnf repository ${repo_url} (exit $?)."
    else
        rpm_install yum yum-utils
        yum-config-manager --add-repo "${repo_url}" || die "Failed to add Docker's yum repository ${repo_url} (exit $?)."
    fi
    rpm_install "${manager}" "${packages[@]}"
}

# What: true when Docker here is the one of Fedora
# Why: its missing parts must come from Fedora as well
# From: Issue #1683
docker_is_from_fedora() {
    local installed
    installed=$(rpm_installed_package_list "${FEDORA_DOCKER_ENGINE}") || exit $?
    [[ -n "${installed}" ]]
}

# What: $1 = the Buildx packages of package manager $2
# Why: the install and its hint name the same packages
# From: Issue #1683
docker_buildx_packages_into() {
    local -n _bp_ref="$1"
    case "$2" in
        apt-get) _bp_ref=("${APT_BUILDX_PACKAGES[@]}") ;;
        dnf|yum)
            _bp_ref=("${DOCKER_BUILDX_PLUGIN}")
            ! docker_is_from_fedora || _bp_ref=("${FEDORA_BUILDX}")
            ;;
        pacman) _bp_ref=("${PACMAN_BUILDX}") ;;
        apk) _bp_ref=("${APK_BUILDX}") ;;
        *) _bp_ref=() ;;
    esac
}

# What: installs Docker ($1 all), compose or buildx only
# Why: each package manager names these packages differently
# From: Issue #1683 | PR #1858
install_docker_parts() {
    local part="$1" manager reason="Docker is missing" what="Docker" manual="Docker and the Docker Compose plugin"
    local -a buildx=() rpm_packages=() pacman_packages=("${PACMAN_DOCKER_PACKAGES[@]}") apk_packages=("${APK_DOCKER_PACKAGES[@]}")
    local apt_list="${APT_DOCKER_ENGINE}, one of ${APT_COMPOSE_PACKAGES[*]}, Buildx when the index has one"
    local rpm_list="${DOCKER_RPM_PACKAGES[*]}"
    manager=$(host_package_manager) || exit $?
    if [[ "${part}" = compose ]]; then
        reason="Docker Compose plugin missing" what="Docker Compose" manual="the Docker Compose plugin"
        rpm_packages=("${DOCKER_COMPOSE_PLUGIN}") pacman_packages=("${PACMAN_COMPOSE}") apk_packages=("${APK_COMPOSE}")
        apt_list="one of ${APT_COMPOSE_PACKAGES[*]}" rpm_list="${DOCKER_COMPOSE_PLUGIN}"
    elif [[ "${part}" = buildx ]]; then
        reason="Docker Buildx missing" what="Docker Buildx" manual="Docker Buildx"
        docker_buildx_packages_into buildx "${manager}"
        rpm_packages=("${buildx[@]}") pacman_packages=("${buildx[@]}") apk_packages=("${buildx[@]}")
        apt_list="one of ${buildx[*]}" rpm_list="${buildx[*]}"
    fi
    case "${manager}" in
        apt-get)
            announce_install "${reason}" "${apt_list}"
            install_docker_apt "${part}" || die "Failed to install ${what}."
            ;;
        dnf|yum)
            if [[ "${part}" = compose || "${part}" = buildx ]] && docker_is_from_fedora; then
                [[ "${part}" = buildx ]] || rpm_packages=("${FEDORA_COMPOSE}")
                install_packages "${reason}." "${rpm_packages[@]}" || die "Failed to install ${what}."
            else
                announce_install "${reason}, from Docker's RPM repository" "${rpm_list}"
                install_docker_rpm "${manager}" "${rpm_packages[@]}" || die "Failed to install ${what}."
            fi
            ;;
        pacman)
            install_packages "${reason}." "${pacman_packages[@]}" || die "Failed to install ${what}."
            ;;
        apk)
            install_packages "${reason}." "${apk_packages[@]}" || die "Failed to install ${what}."
            ;;
        *)
            die "No supported package manager found. Please install ${manual} manually, then rerun setup.sh."
            ;;
    esac
    verify_docker_installation
    [[ "${part}" != buildx ]] || require_docker_buildx "pull the LanCache-NG images"
}

# What: runs $3.. every $2 s; 0 ok, 1 after $1 s, 2 = stop
# Why: a count of tries would stretch with slow checks
# From: Issue #1683 | PR #2017
poll_until() {
    # What: own names only; the check sees the caller's vars
    # Why: bash scope is dynamic; a shared rc gets clobbered
    # From: Issue #1683 | PR #2017
    local _poll_limit="$1" _poll_every="$2" _poll_start=${SECONDS} _poll_rc
    shift 2
    while true; do
        if "$@"; then
            return 0
        else
            _poll_rc=$?
        fi
        [[ "${_poll_rc}" -ne 2 ]] || return 2
        (( SECONDS - _poll_start < _poll_limit )) || return 1
        sleep "${_poll_every}"
    done
}

# What: one docker info try; the text goes to the caller
# Why: poll_until takes its check as a command
# From: Issue #1683 | PR #2017
_docker_info_round() {
    info=$(docker info 2>&1)
}

# What: waits until docker info answers, up to the SOT time
# Why: rc-service returns before dockerd listens
# From: Issue #1683 | PR #2017
wait_for_docker_daemon() {
    local why="$1" wait poll info=""
    wait=$(prod_env_default SETUP_DOCKER_WAIT_SECONDS) || exit $?
    poll=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    poll_until "${wait}" "${poll}" _docker_info_round \
        || die "${why} (no answer within ${wait} s): ${info##*$'\n'}"
}

# What: Docker's userland-proxy set as the SOT says
# Why: docker-proxy copies hairpin traffic
# From: Issue #1683 | PR #1985
ensure_docker_userland_proxy() {
    local file want current new service_manager
    file=$(lancache_sot_value docker_daemon_json runtime) || exit $?
    want=$(lancache_sot_value docker_userland_proxy runtime) || exit $?
    current="unset"
    if [[ -f "${file}" ]]; then
        current=$(jq -r 'if has("userland-proxy") then ."userland-proxy" | tostring else "unset" end' "${file}") \
            || die "Cannot read ${file} as JSON (exit $?); Docker was not changed."
    fi
    [[ "${current}" == "${want}" ]] && return 0
    print_step "Docker userland-proxy: ${current} -> ${want}"
    # What: no init to restart Docker leaves it unchanged
    # Why: a file without a restart reads as done next run
    # From: Issue #1683
    service_manager=$(host_service_manager) || exit $?
    if [[ -z "${service_manager}" ]]; then
        print_warn "Neither systemd nor OpenRC runs here, so setup.sh cannot restart Docker; Docker unchanged. Set \"userland-proxy\": ${want} in ${file} and restart Docker yourself."
        return 0
    fi
    printf "  Docker restarts once; every container on this host restarts with it.\n"
    # What: no terminal leaves Docker as it is
    # Why: install, secondary, update run unattended too
    # From: Issue #1683 | PR #2017
    if ! terminal_available; then
        print_warn "No terminal: Docker unchanged. Run this setup.sh command again in a terminal to apply it."
        return 0
    fi
    confirm "Change it and restart Docker now?" "Y" || {
        print_warn "Skipped; Docker unchanged."
        return 0
    }
    local had_file=0
    mkdir -p -- "${file%/*}" || die "Cannot create ${file%/*} (exit $?)."
    if [[ -f "${file}" ]]; then
        had_file=1
        copy_with_attributes --content "${file}" "${file}.bak" || die "Cannot back up ${file} (exit $?)."
        new=$(jq --argjson v "${want}" '."userland-proxy" = $v' "${file}") \
            || die "Cannot update ${file} (exit $?); Docker was not changed."
    else
        new=$(jq -n --argjson v "${want}" '{"userland-proxy": $v}') \
            || die "Cannot write ${file} (exit $?)."
    fi
    write_file_atomically "${file}" 0644 <<< "${new}" || die "Cannot replace ${file} (exit $?)."
    # What: a failed restart puts the old file back
    # Why: the setting and the running Docker must agree
    # From: Issue #1683
    local stack_ran=0
    if host_unit_exists "${STACK_UNIT}" && host_unit_active "${STACK_UNIT}"; then stack_ran=1; fi
    if ! ( host_unit_action "${DOCKER_UNIT}" restart ); then
        if [[ "${had_file}" = 1 ]]; then
            copy_with_attributes --content "${file}.bak" "${file}" || die "Docker did not restart, and putting ${file}.bak back failed (exit $?)."
        else
            rm -f -- "${file}" || die "Docker did not restart, and removing the new ${file} failed (exit $?)."
        fi
        die "Docker did not restart; ${file} is as before. Check Docker, then rerun setup.sh."
    fi
    local old_file="there was no ${file} before"
    [[ "${had_file}" = 0 ]] || old_file="the old file is ${file}.bak"
    wait_for_docker_daemon "Docker does not answer after the restart; ${old_file}"
    # What: the stack unit that ran is up again, too
    # Why: systemd only queues its start; it is needed next
    # From: Issue #1683 | PR #2017
    [[ "${stack_ran}" = 0 ]] || ( host_unit_action "${STACK_UNIT}" start ) \
        || print_warn "The stack did not start again after the Docker restart; the next steps go on."
    print_ok "Docker userland-proxy is ${want}"
}

# What: installs and starts what the stack needs here
# Why: secondary needs the same set as primary
# From: Issue #1683 | PR #1858
ensure_stack_requirements_installed() {
    local info out
    # What: refuses an unsupported arch before any install
    # Why: no host change on a host the stack cannot run on
    # From: Issue #1683 | PR #1858
    assert_prebuilt_image_platform_supported

    # What: curl and the GNU tools; realpath means coreutils
    # Why: BusyBox lacks realpath -m, grep -P and ss
    # From: Issue #1683 | PR #1858
    install_missing_tools curl realpath grep tar ss

    # What: the health gate's tools, as update installs them
    # Why: install runs the same gate after its first start
    # From: Issue #1683 | PR #1980
    install_health_gate_tools
    # What: ip, flock and the SOT secret generator tools
    # Why: minimal hosts lack them; flock guards the .env
    # From: Issue #1683 | PR #2017
    install_missing_tools ip flock
    install_secret_generator_tools

    if ! command_available docker; then
        install_docker_parts all
        print_ok "Docker installed"
    fi

    if ! _docker_info_round; then
        print_warn "Docker daemon not reachable (${info##*$'\n'}) — starting now..."
        host_unit_action "${DOCKER_UNIT}" enable
        host_unit_action "${DOCKER_UNIT}" start
        wait_for_docker_daemon "Docker daemon is still not reachable after starting it"
    fi

    if ! out=$(compose_v2_version); then
        print_warn "Docker Compose plugin not usable (${out##*$'\n'}) — installing..."
        install_docker_parts compose
    fi
    # What: Buildx is checked also when Docker was there
    # Why: every image lookup needs it; fail here, not later
    # From: Issue #1683
    if ! out=$(docker_buildx_version); then
        print_warn "Docker Buildx not usable (${out##*$'\n'}) — installing..."
        install_docker_parts buildx
    fi
    ensure_docker_userland_proxy
}

# What: curl, dig and jq for the health gate's probes
# Why: one list for install, update, update-ip and DNS
# From: Issue #1683 | PR #1858
install_health_gate_tools() {
    install_missing_tools curl dig jq
}

# What: the tools the SOT secret generators run
# Why: install, update and restore may make a secret
# From: Issue #1683 | PR #2017
install_secret_generator_tools() {
    local generators tools_text
    local -a generator_tools=()
    generators=$(lancache_sot_list secret_generators runtime) || exit $?
    tools_text=$(awk 'NF { print $2 }' <<< "${generators}" | sort -u) \
        || die "Failed to read the secret generator tools (exit $?)."
    mapfile -t generator_tools <<< "${tools_text}" || exit $?
    install_missing_tools "${generator_tools[@]}"
}

# What: runs the requirements step; prints the next step
# Why: the host can be prepared before the role is chosen
# From: Issue #1683
cmd_install_requirements() {
    local requirements
    ensure_stack_requirements_installed
    requirements=$(lines_joined ' ' "${REQUIREMENTS_TEXT}") || exit $?
    print_ok "Requirements installed (${requirements}). Next: ./setup.sh install (primary) or ./setup.sh secondary."
}

# What: true for a name stack_compose sets or removes
# Why: a shell value of such a name never reaches compose
# From: Issue #1683
stack_compose_owns_name() {
    local name="$1" keys
    case "${name}" in
        COMPOSE_PROFILES | ROLE_* | SOT_*) return 0 ;;
        *) ;;
    esac
    ! list_has "${name}" "${STACK_COMPOSE_UNSET_NAMES[@]}" || return 0
    keys=$(prod_state_keys) || exit $?
    list_has "${name}" "${keys}"
}

# What: is $1 a name the shell and compose both take?
# Why: .env keys and process variables share one rule
# From: Issue #1683
is_env_name() {
    [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]
}

# What: sets _ENV_P_PROC to the process value of $1, or 1
# Why: compose lets the process env win over env files
# From: Issue #1683
_env_process_value() {
    local name="$1" attrs
    [[ -z "${_ENV_P_FILE_ONLY:-}" ]] || return 1
    is_env_name "${name}" && [[ -v "${name}" ]] || return 1
    attrs="${!name@a}"
    [[ "${attrs}" == *x* ]] || return 1
    ! stack_compose_owns_name "${name}" || return 1
    _ENV_P_PROC="${!name}"
}

# What: compose's value of $1=$2 after $3 lines of the file
# Why: ${X:-y} and escapes have one owner, compose itself
# From: Issue #1683
_env_compose_value() {
    local key="$1" raw="$2" before="$3" dir cfg
    local -a run=(env "${STACK_COMPOSE_UNSET_NAMES[@]/#/-u}")
    [[ -z "${_ENV_P_FILE_ONLY:-}" ]] || run=(env -i PATH="${PATH}" HOME="${HOME:-/root}")
    work_path dir -d
    cat -- "${prior:-/dev/null}" > "${dir}/a" || return 1
    printf '%s\n' "${lines[@]:0:before}" "${key}=${raw}" > "${dir}/b" || return 1
    cfg=$(printf 'services: {x: {image: x, env_file: ["%s/a", "%s/b"]}}\n' "${dir}" "${dir}" \
        | "${run[@]}" docker compose --env-file /dev/null -p x -f - config --format json 2> "${dir}/err") || return 1
    _ENV_P_VALUE_OUT=$(json_value ".services.x.environment[\$k]" "${cfg}" --arg k "${key}") || return 1
    _ENV_P_VALUE_OUT="${_ENV_P_VALUE_OUT//\$\$/\$}"
}

# What: adds key, raw, value, first, last line and set flag
# Why: a list short of one entry would shift all others
# From: Issue #1683
_env_note_statement() {
    _ENV_P_KEY+=("$1") _ENV_P_RAW+=("$2") _ENV_P_VALUE+=("$3")
    _ENV_P_FIRST+=("$4") _ENV_P_LAST+=("$5") _ENV_P_SET+=("$6")
}

# What: fills _ENV_P_* from $1; it may use values of $2
# Why: any other grammar reads values compose does not see
# From: Issue #1683
env_file_parse() {
    local LC_ALL=C
    local file="$1" prior="${2:-}" src n=0 total key c i quote raw chars value first esc bad
    local -a lines=()
    _ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_VALUE=() _ENV_P_FIRST=() _ENV_P_LAST=() _ENV_P_SET=() _ENV_P_ERROR=""
    mapfile -t lines < "${file}" || { _ENV_P_ERROR="cannot read the file"; return 1; }
    total=${#lines[@]}
    (( total == 0 )) || lines[0]="${lines[0]#$'\xef\xbb\xbf'}"
    src=""
    while :; do
        # What: skips blanks and # comment lines
        # Why: compose's getStatementStart
        # From: Issue #1683
        src="${src#"${src%%[![:space:]]*}"}"
        if [[ -z "${src}" || "${src}" == '#'* ]]; then
            (( n < total )) || return 0
            src="${lines[n]}"
            n=$((n + 1))
            continue
        fi
        first="${n}"
        if [[ "${src}" =~ ^export[[:space:]]+ ]]; then
            src="${src:${#BASH_REMATCH[0]}}"
        fi
        # What: the key ends at =, : or the line end
        # Why: compose accepts KEY: value and a bare KEY
        # From: Issue #1683
        key="${src%%[=:]*}"
        bad="${key//[A-Za-z0-9_.\[\]$' \t\v\f\r-']/}"
        bad="${bad%%[$'\x80'-$'\xff']*}"
        if [[ -n "${bad}" ]]; then
            _ENV_P_ERROR="line ${n}: unexpected character \"${bad:0:1}\" in a variable name"
            return 1
        fi
        c="${src:${#key}:1}"
        src="${src:${#key}+1}"
        trim_blanks key
        [[ -n "${key}" ]] || { _ENV_P_ERROR="line ${n}: key cannot be empty"; return 1; }
        [[ "${key}" != *[[:space:]]* ]] || { _ENV_P_ERROR="line ${n}: key cannot contain a space"; return 1; }
        if [[ -z "${c}" ]]; then
            # What: a bare KEY takes the process value
            # Why: compose inherits it; no value, no key
            # From: Issue #1683
            value=""
            ! _env_process_value "${key}" || value="${_ENV_P_PROC}"
            _env_note_statement "${key}" "" "${value}" "${first}" "${n}" 0
            src=""
            continue
        fi
        src="${src#"${src%%[!$' \t\v\f\r']*}"}"
        quote="${src:0:1}"
        if [[ "${quote}" != [\"\'] ]]; then
            raw="${src%% \#*}"
            trim_blanks raw
            src="" value="${raw}"
        else
            # What: quoted value ends at its unescaped quote
            # Why: compose lets a quoted value span lines
            # From: Issue #1683
            chars="" esc=0 i=1
            while :; do
                if (( i >= ${#src} )); then
                    if (( n >= total )); then
                        _ENV_P_ERROR="line ${first}: unterminated quoted value of ${key}"
                        return 1
                    fi
                    src+=$'\n'"${lines[n]}"
                    n=$((n + 1))
                fi
                c="${src:i:1}"
                if [[ "${c}" != "${quote}" ]]; then
                    if [[ "${esc}" = 0 && "${c}" = "\\" ]]; then
                        esc=1
                    else
                        [[ "${esc}" = 0 ]] || chars+="\\"
                        esc=0
                        chars+="${c}"
                    fi
                elif [[ "${esc}" = 1 ]]; then
                    esc=0
                    chars+="${c}"
                else
                    break
                fi
                i=$((i + 1))
            done
            raw="${src:0:i+1}"
            src="${src:i+1}"
            value="${chars}"
        fi
        if [[ "${quote}" != "'" && ( "${value}" == *'$'* || ( "${quote}" = '"' && "${value}" == *"\\"* ) ) ]]; then
            _env_compose_value "${key}" "${raw}" "$((first - 1))" \
                || { _ENV_P_ERROR="line ${first}: docker compose cannot read the value of ${key}"; return 1; }
            value="${_ENV_P_VALUE_OUT}"
        fi
        _env_note_statement "${key}" "${raw}" "${value}" "${first}" "${n}" 1
    done
}

# What: fills _ENV_S_* with key $1 of $2, then <file>.local
# Why: <file>.local wins, so its lines must come last
# From: Issue #1683 | PR #2017
env_key_statements() {
    local key="$1" env_file="$2" scope="${3:-}" f prior="" i _ENV_P_FILE_ONLY=""
    _ENV_S_RAW=() _ENV_S_VALUE=()
    [[ "${scope}" != only ]] || _ENV_P_FILE_ONLY=1
    for f in "${env_file}" "${env_file}.local"; do
        [[ "${f}" != "${env_file}.local" || "${scope}" != only ]] || continue
        [[ -e "${f}" ]] || continue
        env_file_parse "${f}" "${prior}" || die "Cannot read ${key} from ${f}: ${_ENV_P_ERROR}."
        prior="${f}"
        for i in "${!_ENV_P_KEY[@]}"; do
            [[ "${_ENV_P_KEY[i]}" = "${key}" ]] || continue
            # What: a bare KEY counts if the process has it
            # Why: compose drops it otherwise
            # From: Issue #1683
            [[ "${_ENV_P_SET[i]}" = 1 ]] || _env_process_value "${key}" || continue
            _ENV_S_RAW+=("${_ENV_P_RAW[i]}")
            _ENV_S_VALUE+=("${_ENV_P_VALUE[i]}")
        done
    done
}

# What: index of the statement mode $1 picks, or -1
# Why: an empty later line can hide a set value
# From: Issue #1683 | PR #1858
_env_statement_pick() {
    local i=$(( ${#_ENV_S_VALUE[@]} - 1 ))
    if [[ "$1" = nonempty ]]; then
        while (( i >= 0 )) && [[ -z "${_ENV_S_VALUE[i]}" ]]; do
            i=$((i - 1))
        done
    fi
    _ENV_S_PICK="${i}"
}

# What: raw text of key $1: last, nonempty or exists (rc)
# Why: copies keep quotes and ${VAR}
# From: Issue #1683 | PR #1858
env_raw_assignments() {
    local key="$1" env_file="$2" mode="$3" scope="${4:-}"
    env_key_statements "${key}" "${env_file}" "${scope}"
    if [[ "${mode}" = exists ]]; then
        (( ${#_ENV_S_RAW[@]} > 0 ))
        return
    fi
    _env_statement_pick "${mode}"
    (( _ENV_S_PICK < 0 )) || printf '%s\n' "${_ENV_S_RAW[_ENV_S_PICK]}"
}

# What: the keys one env file assigns, each once, in order
# Why: one reader of statements for every walk over keys
# From: Issue #1683 | PR #2017
env_file_keys() {
    local i _ENV_P_FILE_ONLY=1
    local -A listed=()
    env_file_parse "$1" || die "Failed to list the keys of $1: ${_ENV_P_ERROR}."
    for i in "${!_ENV_P_KEY[@]}"; do
        [[ "${_ENV_P_SET[i]}" = 1 && -z "${listed["${_ENV_P_KEY[i]}"]:-}" ]] || continue
        listed["${_ENV_P_KEY[i]}"]=1
        printf '%s\n' "${_ENV_P_KEY[i]}"
    done
}

# What: the value compose uses for a key, or ""
# Why: the containers get exactly this value from compose
# From: Issue #1683 | PR #1858
get_env_var() {
    local key="$1" env_file="$2" mode="${3:-last}" scope="${4:-}"
    if [[ "${scope}" != only ]] && _env_process_value "${key}" \
        && [[ "${mode}" != nonempty || -n "${_ENV_P_PROC}" ]]; then
        printf '%s' "${_ENV_P_PROC}"
        return 0
    fi
    env_key_statements "${key}" "${env_file}" "${scope}"
    _env_statement_pick "${mode}"
    (( _ENV_S_PICK < 0 )) || printf '%s' "${_ENV_S_VALUE[_ENV_S_PICK]}"
}

# What: true for empty, CHANGE_ME_*, <...> and alike
# Why: a template value must never serve as a secret
# From: Issue #1683 | PR #1858
secret_value_is_placeholder() {
    local value="$1" normalized
    # What: blanks around the value do not count
    # Why: Rust is_placeholder trims them too
    # From: Issue #1683 | PR #2020
    trim_blanks value
    normalized="${value,,}"
    normalized="${normalized//-/_}"
    case "${normalized}" in
        ""|*change_me*|changeme*|your_*|*_here)
            return 0
            ;;
        lancache_*)
            case "${normalized}" in
                *_secret) return 0 ;;
                *) ;;
            esac
            ;;
        *) ;;
    esac
    case "${value}" in
        "<"*">") return 0 ;;
        *) ;;
    esac
    return 1
}

# What: true if the key has a non-placeholder value
# Why: setup overwrites placeholders, never real secrets
# From: Issue #1683 | PR #1858
env_key_has_usable_secret() {
    local key="$1" env_file="$2" value
    value=$(get_env_var "${key}" "${env_file}") || exit $?
    ! secret_value_is_placeholder "${value}"
}

# What: output of one SOT generator command, one line
# Why: ci.sh must make secrets with the same command
# From: Issue #1683 | PR #1858
secret_generator_output() {
    local name="$1" kind="$2" rows row value
    local -a cmd
    rows=$(lancache_sot_list secret_generators runtime) || exit $?
    row=$(row_value "${kind}" ' ' "${rows}") || die "Unknown secret generator for ${name}: ${kind}"
    read -ra cmd <<< "${row}" || exit $?
    value=$("${cmd[@]}") || die "Failed to generate ${name} with ${cmd[0]} (exit $?)."
    lines_joined '' "${value}"
}

# What: generate_secret_value fails on any generator error
# Why: an empty secret must never be written
# From: Issue #1683 | PR #1858
generate_secret_value() {
    local name="$1" kind="$2" value chunk managed
    # What: only a key on managed_secret_env_keys is made
    # Why: an unlisted key would ship unredacted in bundles
    # From: Issue #1683 | PR #1858
    managed=$(managed_secret_env_keys)
    list_has "${name}" "${managed}" \
        || die "Secret ${name} is not in managed_secret_env_keys; add it there so log bundles redact it."

    case "${kind}" in
        alnum20)
            # What: alnum20: letters, digits of base64_32
            # Why: a UI password a person can type
            # From: Issue #1683 | PR #1858
            value=""
            while (( ${#value} < 20 )); do
                chunk=$(secret_generator_output "${name}" base64_32) || exit $?
                chunk="${chunk//[^A-Za-z0-9]/}"
                value+="${chunk}"
            done
            value="${value:0:20}"
            ;;
        *)
            value=$(secret_generator_output "${name}" "${kind}") || exit $?
            ;;
    esac

    [[ -n "${value}" ]] || die "Generated empty secret for ${name}."
    printf '%s\n' "${value}"
}

# What: keeps a usable secret, else makes one (SOT owner $3)
# Why: a new secret locks out services that hold the old one
# From: Issue #1683 | PR #1858
get_or_generate_secret() {
    local key="$1" env_file="$2" owner="$3"

    if [[ -n "${env_file}" ]] && env_key_has_usable_secret "${key}" "${env_file}"; then
        get_env_var "${key}" "${env_file}"
    else
        generate_managed_secret "${key}" "${owner}"
    fi
}

# What: dies on values with shell or .env metachars
# Why: Compose .env parsing would change the value
# From: Issue #1683 | PR #1858
validate_env_value() {
    local key="$1" value="$2"

    # What: empty values are accepted
    # Why: optional settings are written as empty strings
    # From: Issue #1683 | PR #1858
    [[ -z "${value}" ]] && return 0

    env_value_is_safe "${value}" && return 0
    # What: a secret key is named without its value
    # Why: the value would show on the terminal
    # From: Issue #1683 | PR #2017
    local shown=" Value: ${value}"
    ! env_key_is_secret "${key}" || shown=""
    die "${key} contains unsafe characters for .env. Cannot proceed.${shown}"
}

# What: true when $1 holds a line feed or carriage return
# Why: either one breaks a KEY=VALUE line of the .env
# From: Issue #1683 | PR #2017
has_line_break() {
    [[ "$1" == *$'\n'* || "$1" == *$'\r'* ]]
}

# What: false on a line break, shell or .env metachars
# Why: Compose .env parsing would change the value
# From: Issue #1683 | PR #1858
env_value_is_safe() {
    ! has_line_break "$1" && [[ "$1" != *["${ENV_UNSAFE_CHARS}"]* ]]
}

# What: runs a command under flock of <env file>.lock
# Why: the ui writes the same .env; one writer at a time
# From: Issue #1683 | PR #2017
with_env_lock() {
    local env_file="$1" fd rc=0
    shift
    # What: a nested call runs under the lock it holds
    # Why: a second flock of the same file would deadlock
    # From: Issue #1683 | PR #2017
    if [[ "${_ENV_LOCK_HELD:-}" = "${env_file}" ]]; then
        "$@"
        return
    fi
    # What: both helpers read no stdin
    # Why: the caller's stdin holds the file to write
    # From: Issue #1683 | PR #2017
    install_missing_tools flock </dev/null
    [[ -n "${_ENV_LOCK_WAIT:-}" ]] || _ENV_LOCK_WAIT=$(prod_env_default ENV_LOCK_WAIT_SECONDS </dev/null) || exit $?
    exec {fd}>>"${env_file}.lock" || die "Cannot open ${env_file}.lock (exit $?)."
    if ! flock -w "${_ENV_LOCK_WAIT}" "${fd}"; then
        exec {fd}>&-
        die "${env_file} stayed locked by another writer (the Admin UI) for ${_ENV_LOCK_WAIT}s; rerun setup.sh."
    fi
    _ENV_LOCK_HELD="${env_file}"
    "$@" || rc=$?
    _ENV_LOCK_HELD=""
    exec {fd}>&-
    return "${rc}"
}

# What: notes a key's old state before its first change
# Why: a failed migration puts back these keys, no others
# From: Issue #1683
note_env_key_change() {
    local env_file="$1" key="$2"
    local -a row=()
    [[ "${_ENV_CHANGES_NOTED:-0}" = 1 && -z "${_ENV_CHANGES[${env_file}|${key}]+x}" ]] || return 0
    env_keys_snapshot_into row "${env_file}" "${key}"
    _ENV_CHANGES["${env_file}|${key}"]="${row[0]}"
}

# What: the append itself; with_env_lock holds the lock
# Why: reading the last byte and appending must not split
# From: Issue #1683 | PR #2017
append_env_line_locked() {
    local env_file="$1" key="$2" value="$3" last="" lead=""
    # What: a missing final newline is added first
    # Why: a hand-edited end would else glue to the new line
    # From: Issue #1683
    if [[ -s "${env_file}" ]]; then
        last=$(tail -c 1 -- "${env_file}") || die "Failed to read the end of ${env_file} (exit $?)."
        [[ -z "${last}" ]] || lead=$'\n'
    fi
    printf '%s%s=%s\n' "${lead}" "${key}" "${value}" >> "${env_file}" \
        || die "Failed to append ${key} to ${env_file}."
}

# What: the rewrite itself; with_env_lock holds the lock
# Why: read and replace must see no other writer between
# From: Issue #1683 | PR #2017
rewrite_env_key_locked() {
    local env_file="$1" key="$2" value="$3" mode="$4" out i j _ENV_P_FILE_ONLY=1
    local -A drop=()
    env_file_parse "${env_file}" || die "Cannot rewrite ${key} in ${env_file}: ${_ENV_P_ERROR}; it was not changed."
    # What: every line of every statement of the key
    # Why: export KEY=, KEY = and quoted lines go as well
    # From: Issue #1683
    for i in "${!_ENV_P_KEY[@]}"; do
        [[ "${_ENV_P_KEY[i]}" = "${key}" ]] || continue
        for (( j = _ENV_P_FIRST[i]; j <= _ENV_P_LAST[i]; j++ )); do
            drop[${j}]=1
        done
    done
    # What: a line shared with another key stops the rewrite
    # Why: dropping that line would lose the other key
    # From: Issue #1683
    for i in "${!_ENV_P_KEY[@]}"; do
        [[ "${_ENV_P_KEY[i]}" != "${key}" ]] || continue
        for (( j = _ENV_P_FIRST[i]; j <= _ENV_P_LAST[i]; j++ )); do
            [[ -z "${drop[${j}]:-}" ]] \
                || die "Line ${j} of ${env_file} also holds ${_ENV_P_KEY[i]}; split that line, then rerun setup.sh. ${key} was not changed."
        done
    done
    out=$(ENV_KEY="${key}" ENV_VALUE="${value}" ENV_MODE="${mode}" ENV_LINES="${!drop[*]}" awk '
        BEGIN { n = split(ENVIRON["ENV_LINES"], lines, " "); for (l = 1; l <= n; l++) drop[lines[l]] = 1 }
        FNR in drop {
            if (ENVIRON["ENV_MODE"] == "set" && !seen) print ENVIRON["ENV_KEY"] "=" ENVIRON["ENV_VALUE"]
            seen = 1
            next
        }
        { print }' "${env_file}" && printf x) \
        || die "Failed to rewrite ${key} in ${env_file} (exit $?); it was not changed."
    # What: a failed write ends the run in any context
    # Why: a caller that ignores the rc must not go on
    # From: Issue #1683 | PR #1858
    printf '%s' "${out%x}" | write_file_atomically "${env_file}" \
        || die "Failed to write ${key} into ${env_file} (exit $?)."
}

# What: dies when <file>.local sets key $1, unless to $3
# Why: its value wins; a write would change nothing
# From: Issue #1683 | PR #2020
die_if_env_local_sets() {
    local key="$1" env_file="$2" value
    env_raw_assignments "${key}" "${env_file}.local" exists only || return 0
    if (( $# > 2 )); then
        value=$(get_env_var "${key}" "${env_file}") || exit $?
        [[ "${value}" != "$3" ]] || return 0
    fi
    die "${env_file}.local sets ${key}, which wins over ${env_file}. Remove that line, then run setup.sh${setup_command:+ ${setup_command}} again; nothing was changed."
}

# What: sets KEY=VALUE after validating its characters
# Why: a metacharacter would change the value compose reads
# From: Issue #1683 | PR #1858
set_env_key() {
    local key="$1" value="$2" env_file="$3"
    validate_env_value "${key}" "${value}"
    set_env_assignment "${key}" "${value}" "${env_file}"
}

# What: the line KEY=value, or nothing for the default $3
# Why: .env never repeats a default; a missing key means it
# From: Issue #1683
env_deviation_line() {
    [[ "$2" != "$3" ]] || return 0
    validate_env_value "$1" "$2"
    printf '%s=%s\n' "$1" "$2"
}

# What: stores $1=$2 in file $4, or drops it at default $3
# Why: one rule for the first .env and for every update
# From: Issue #1683
set_env_key_unless_default() {
    local line
    line=$(env_deviation_line "$1" "$2" "$3") || exit $?
    if [[ -n "${line}" ]]; then
        set_env_key "$1" "$2" "$4" || exit $?
    else
        remove_env_key "$1" "$4" || exit $?
    fi
}

# What: dies on a bad .env key or a line break in a value
# Why: one owner of the raw-assignment check
# From: Issue #1683 | PR #1858
validate_env_assignment() {
    local key="$1" assignment_value="$2" _ENV_P_FILE_ONLY=1
    is_env_name "${key}" || die "Invalid .env key: ${key}"
    # What: only a quoted raw value may span lines
    # Why: compose reads a quoted value up to its quote
    # From: Issue #1683
    [[ "${assignment_value}" == [\"\']* ]] || ! has_line_break "${assignment_value}" \
        || die "${key} contains a line break and cannot be copied into .env."
    # What: the line must read back as this one key
    # Why: a stray quote would swallow the lines below it
    # From: Issue #1683
    if ! env_file_parse /dev/stdin <<< "${key}=${assignment_value}" \
        || [[ ${#_ENV_P_KEY[@]} -ne 1 || "${_ENV_P_KEY[0]}" != "${key}" || "${_ENV_P_SET[0]}" != 1 ]]; then
        die "${key} does not read back as one .env value and cannot be copied into .env."
    fi
}

# What: writes KEY=raw value: one line stays for the key
# Why: raw values may contain ${VAR} interpolation
# From: Issue #1683 | PR #1858
set_env_assignment() {
    local key="$1" assignment_value="$2" env_file="$3"
    validate_env_assignment "${key}" "${assignment_value}"
    with_env_lock "${env_file}" set_env_assignment_locked "${key}" "${assignment_value}" "${env_file}"
}

# What: the check and the write in one locked step
# Why: no other writer may come between read and write
# From: Issue #1683
set_env_assignment_locked() {
    local key="$1" assignment_value="$2" env_file="$3" count
    env_key_statements "${key}" "${env_file}" only
    count=${#_ENV_S_RAW[@]}
    [[ "${count}" -ne 1 || "${_ENV_S_RAW[0]}" != "${assignment_value}" ]] || return 0
    note_env_key_change "${env_file}" "${key}"
    # What: an automatic write goes on when .env.local wins
    # Why: .env must be right once the operator deletes it
    # From: Issue #1683
    ! env_raw_assignments "${key}" "${env_file}.local" exists only \
        || print_warn "${env_file}.local sets ${key}, which wins over the value setup.sh writes to ${env_file}." >&2
    if (( count > 0 )); then
        rewrite_env_key_locked "${env_file}" "${key}" "${assignment_value}" set
    else
        append_env_line_locked "${env_file}" "${key}" "${assignment_value}"
    fi
}

# What: fills an absent or empty key from $4 or key $5
# Why: one rule for defaults and renamed keys on update
# From: Issue #1683 | PR #1858
env_key_fill() {
    local key="$1" env_file="$2" when="$3" value="$4" source="${5:-}" existing
    validate_env_value "${key}" "${value}"
    # What: a key the .local file sets is no gap to fill
    # Why: it wins over .env; a fill there would do nothing
    # From: Issue #1683
    if [[ -e "${env_file}.local" ]]; then
        if [[ "${when}" = absent ]] && env_raw_assignments "${key}" "${env_file}.local" exists only; then
            return 0
        fi
        existing=$(env_raw_assignments "${key}" "${env_file}.local" nonempty only) || exit $?
        [[ -z "${existing}" ]] || return 0
    fi
    # What: "absent" keeps any line, even an empty one
    # Why: an empty value keeps Compose's fallback alive
    # From: Issue #1683 | PR #1858
    if [[ "${when}" = absent ]] && env_raw_assignments "${key}" "${env_file}" exists only; then
        return 0
    fi
    # What: "empty" keeps a non-empty value as the one line
    # Why: Compose interpolation and duplicates converge
    # From: Issue #1683 | PR #1858
    if [[ "${when}" = empty ]]; then
        existing=$(env_raw_assignments "${key}" "${env_file}" nonempty only) || exit $?
        if [[ -n "${existing}" ]]; then
            set_env_assignment "${key}" "${existing}" "${env_file}" || return $?
            return 0
        fi
    fi
    if [[ -n "${source}" ]]; then
        # What: a renamed key takes the old key's raw text
        # Why: quoting and ${VAR} survive; no empty key
        # From: Issue #1683 | PR #1858
        existing=$(env_raw_assignments "${source}" "${env_file}" nonempty only) || exit $?
        if [[ -n "${existing}" ]]; then
            set_env_assignment "${key}" "${existing}" "${env_file}" || return $?
        elif [[ -n "${value}" ]] || env_raw_assignments "${key}" "${env_file}" exists only; then
            set_env_key "${key}" "${value}" "${env_file}" || return $?
        fi
        return 0
    fi
    set_env_assignment "${key}" "${value}" "${env_file}"
}

# What: renamed .env keys: add, move, read, or warn
# Why: add keeps a rollback's old compose working
# From: Issue #1683 | PR #1912
env_key_or_old_name() {
    local env_file="$1" mode="$2" pair value
    for pair in IP_HTTP:IP_STANDARD IP_HTTPS:IP_SSL HTTPS_ENABLED:SSL_ENABLED \
        PDNS_DIR:PDNS_STANDARD_DIR; do
        # What: "read KEY": KEY, else its old name; no write
        # Why: an old install's .env must stay as it is
        # From: Issue #1683 | PR #1912
        if [[ "${mode}" = read ]]; then
            [[ "${pair%%:*}" = "$3" ]] || continue
            value=$(get_env_var "$3" "${env_file}") || exit $?
            [[ -n "${value}" ]] || value=$(get_env_var "${pair#*:}" "${env_file}") || exit $?
            printf '%s\n' "${value}"
            return 0
        fi
        # What: an old name in <env>.local is only reported
        # Why: that file belongs to the operator
        # From: Issue #1683 | PR #2017
        if [[ "${mode}" = warn ]]; then
            ! env_raw_assignments "${pair#*:}" "${env_file}.local" exists only \
                || print_warn "${env_file}.local sets the old name ${pair#*:}, which no container reads. Rename it to ${pair%%:*} there; setup.sh never writes that file."
            continue
        fi
        env_key_fill "${pair%%:*}" "${env_file}" absent "" "${pair#*:}" || return $?
        [[ "${mode}" = add ]] || remove_env_key "${pair#*:}" "${env_file}" || return $?
    done
}

# What: names the client networks of strict without a list
# Why: strict is the operator's choice; empty = SOT networks
# From: Issue #563 | PR #2020
note_strict_proxy_networks() {
    local env_file="$1" proxy_security_mode proxy_allowed_client_cidrs default_nets

    proxy_security_mode=$(get_env_var PROXY_SECURITY_MODE "${env_file}") || exit $?
    proxy_allowed_client_cidrs=$(get_env_var PROXY_ALLOWED_CLIENT_CIDRS "${env_file}") || exit $?
    [[ "${proxy_security_mode}" = "strict" && -z "${proxy_allowed_client_cidrs}" ]] || return 0
    default_nets=$(prod_env_default PROXY_ALLOWED_CLIENT_CIDRS) || exit $?
    print_warn "PROXY_SECURITY_MODE=strict is kept. PROXY_ALLOWED_CLIENT_CIDRS is empty, so the proxy serves the default networks: ${default_nets}"
}

# What: the legacy path of state child $1, or the root
# Why: one place joins root and child; pdns differs
# From: Issue #1683 | PR #2017
legacy_state_path() {
    local child="${1:-}"

    # What: the legacy dir of pdns is pdns-standard
    # Why: the move would miss the zones of a 1.x install
    # From: Issue #1683 | PR #1912
    [[ "${child}" != pdns ]] || child=${LEGACY_PDNS_SUBDIR}
    if [[ -n "${child}" ]]; then
        printf '%s/%s\n' "${LEGACY_STATE_ROOT}" "${child}"
    else
        printf '%s\n' "${LEGACY_STATE_ROOT}"
    fi
}

# What: true if directory $1 exists and has an entry
# Why: an empty old directory must not hide the new place
# From: Issue #1683 | PR #2017
legacy_dir_holds_data() {
    local entry
    [[ -d "$1" ]] || return 1
    # What: leftovers of a stopped migration do not count
    # Why: the retry would take their parent for old data
    # From: Issue #1683
    entry=$(dir_first_entry "$1" ! -name '*.quickstart-copy' ! -name '*.rolledback-*') \
        || die "Cannot read $1 (exit $?)."
    [[ -n "${entry}" ]]
}

# What: true if a known pre-v0.1 state dir holds data
# Why: an unrelated /srv/lancache dir is not legacy state
# From: Issue #1683 | PR #1858
legacy_state_root_has_known_children() {
    local child path

    for child in "${LEGACY_STATE_CHILDREN[@]}"; do
        path=$(legacy_state_path "${child}") || exit $?
        ! legacy_dir_holds_data "${path}" || return 0
    done
    return 1
}

# What: legacy path if it holds legacy state, else default
# Why: an existing install must keep the data it has
# From: Issue #1683 | PR #1858
legacy_dir_or_default() {
    local legacy_dir="$1" default_dir="$2" held=0 legacy_root

    legacy_root=$(legacy_state_path) || exit $?
    if [[ "${legacy_dir}" = "${legacy_root}" ]]; then
        ! legacy_state_root_has_known_children || held=1
    elif legacy_dir_holds_data "${legacy_dir}"; then
        held=1
    fi
    if [[ "${held}" = 1 ]]; then
        printf '%s\n' "${legacy_dir}"
    else
        printf '%s\n' "${default_dir}"
    fi
}

# What: reconciles a per-service directory override
# Why: a copied default would block a later root change
# From: Issue #1683 | PR #1858
set_optional_env_path_override_if_needed() {
    local key="$1" desired_path="$2" derived_path="$3" env_file="$4"
    local existing_assignment

    existing_assignment=$(env_raw_assignments "${key}" "${env_file}" nonempty only) || exit $?
    if [[ -n "${existing_assignment}" ]]; then
        if [[ "${existing_assignment}" = "${derived_path}" ]]; then
            remove_env_key "${key}" "${env_file}" || return $?
            return 0
        elif [[ "${existing_assignment}" == *'$'* ]] || is_absolute_path "${existing_assignment}"; then
            set_env_assignment "${key}" "${existing_assignment}" "${env_file}" || return $?
            return 0
        fi
        # What: a broken value (e.g. 50) is dropped as unset
        # Why: compose reads a bare word as a volume
        # From: Issue #1683 | PR #1858
        remove_env_key "${key}" "${env_file}" || return $?
    fi

    # What: leaves optional keys absent at the derived root
    # Why: a later LANCACHE_STATE_DIR change still applies
    # From: Issue #1683 | PR #1858
    set_env_key_unless_default "${key}" "${desired_path}" "${derived_path}" "${env_file}"
}

# What: deletes every assignment of the key
# Why: retired keys must not linger in .env
# From: Issue #1683 | PR #1858
remove_env_key() {
    with_env_lock "$2" remove_env_key_locked "$@"
}

# What: the check and the removal in one locked step
# Why: no other writer may come between read and write
# From: Issue #1683
remove_env_key_locked() {
    local key="$1" env_file="$2"
    env_raw_assignments "${key}" "${env_file}" exists only || return 0
    note_env_key_change "${env_file}" "${key}"
    rewrite_env_key_locked "${env_file}" "${key}" "" remove
}

# What: drops a set key that is no positive number
# Why: the build-manifest.yml default then applies
# From: Issue #1683 | PR #2020
drop_non_positive_env_key() {
    local key="$1" env_file="$2" value
    value=$(get_env_var "${key}" "${env_file}" last only) || exit $?
    [[ -n "${value}" ]] && ! is_positive_integer "${value}" || return 0
    remove_env_key "${key}" "${env_file}" || exit $?
    print_warn "${key} '${value}' is no positive number; removed, the build-manifest.yml default applies"
}

# What: true when path $1 ends in the prod stack dir
# Why: role, name and state root follow from this one rule
# From: Issue #1683
is_prod_stack_path() {
    [[ "/${1%/}" = */"${PROD_STACK_REL}" ]]
}

# What: an install's state root: env, own dir, legacy, SOT
# Why: one answer for install, update, backup, logs, DHCP
# From: Issue #1683 | PR #1858
install_state_root() {
    local install_dir="$1" env_file="$2" state legacy_root
    state=$(get_env_var LANCACHE_STATE_DIR "${env_file}") \
        || die "Cannot read LANCACHE_STATE_DIR from ${env_file} (exit $?)."
    [[ -z "${state}" ]] || { printf '%s\n' "${state}"; return 0; }
    # What: deploy/prod keeps state outside the checkout
    # Why: state must not live in the Git checkout, any role
    # From: Issue #1683 | PR #2020
    if is_prod_stack_path "${install_dir}"; then
        state=$(prod_env_default LANCACHE_STATE_DIR) || exit $?
        [[ "${state}" =~ ^/[^[:space:]]*$ ]] \
            || die "The SOT runtime default LANCACHE_STATE_DIR is no absolute path: ${state}"
    else
        state="${install_dir}"
    fi
    # What: quickstart and secondary keep their own dir
    # Why: their state is never in the legacy root
    # From: Issue #1683 | PR #1858
    if install_dir_is quickstart "${install_dir}" || install_dir_is secondary "${install_dir}"; then
        printf '%s\n' "${state}"
        return 0
    fi
    legacy_root=$(legacy_state_path) || exit $?
    legacy_dir_or_default "${legacy_root}" "${state}"
}

# What: the one env file and the state root of a stack
# Why: backup and the log bundle resolve the same two
# From: Issue #1683 | PR #2017
stack_env_context() {
    local install_dir="$1"
    local -n _env_ref="$2" _state_ref="$3"
    _env_ref=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    _state_ref=$(install_state_root "${install_dir}" "${_env_ref}") \
        || die "Cannot resolve the state root of ${install_dir} (exit $?)."
}

# What: the resolved stack dir; dies without a compose file
# Why: backup and the log bundle share the stack lookup
# From: Issue #1683 | PR #1858
resolve_stack_dir_checked() {
    local dir
    dir=$(resolve_stack_dir "$1") || exit $?
    [[ -f "${dir}/docker-compose.yml" ]] || die_no_stack_found "${dir}"
    printf '%s\n' "${dir}"
}

# What: the settings dir of a secondary with stack dir $1
# Why: a channel switch then swaps code, never settings
# From: Issue #1683 | PR #2017
secondary_settings_dir() {
    local dir="${1%/}" root
    root="${dir%/*/"${PROD_STACK_REL}"}"
    # What: the state root, also inside an unpacked backup
    # Why: restore reads the archived stack the same way
    # From: Issue #1683 | PR #2017
    if [[ "${root}" != "${dir}" && ! -e "${root}/${SECONDARY_SETTINGS_NAME}/docker-compose.yml" ]] \
        && [[ "${root}" -ef "${DEFAULT_INSTALL_DIR}" || "${root}" = */"${DEFAULT_INSTALL_DIR#/}" ]]; then
        dir="${root}/${SECONDARY_SETTINGS_NAME}"
    fi
    printf '%s\n' "${dir}"
}

# What: the dir with the settings files of stack dir $1
# Why: every reader asks here; a secondary has them outside
# From: Issue #1683 | PR #2017
stack_settings_dir() {
    local dir
    dir=$(secondary_settings_dir "$1") || exit $?
    # What: only .env counts, a lone .env.local does not
    # Why: a move that stopped half-way must not win
    # From: Issue #1683 | PR #2017
    [[ -f "${dir}/.env" ]] || dir="${1%/}"
    printf '%s\n' "${dir}"
}

# What: true if dir $1 holds a settings file
# Why: a lone .env.local is an install, too
# From: Issue #1683
has_settings_file() {
    [[ -f "$1/.env" || -f "$1/.env.local" ]]
}

# What: the stack dir whose settings dir is $1
# Why: state paths and compose belong to the stack dir
# From: Issue #1683 | PR #2017
stack_dir_of_settings() {
    local dir="${1%/}" stack settings
    stack="${dir%/*}/${CHANNEL_LINK_NAME}/${PROD_STACK_REL}"
    if [[ "${dir##*/}" = "${SECONDARY_SETTINGS_NAME}" ]]; then
        settings=$(stack_settings_dir "${stack}") || exit $?
        if [[ "${settings}" = "${dir}" ]]; then
            dir="${stack}"
        fi
    fi
    printf '%s\n' "${dir}"
}

# What: dir $2 has role $1: prod, secondary or quickstart
# Why: one owner of the roles and of how they exclude
# From: Issue #1683 | PR #1858
install_dir_is() {
    local role="$1" dir="${2%/}" found=none stored secondary settings
    settings=$(stack_settings_dir "${dir}") || exit $?
    # What: the role setup.sh stored in this .env, if any
    # Why: .env.local must not change the role
    # From: Issue #1683 | PR #2020
    stored=$(get_env_var DNS_REPLICATION_ROLE "${settings}/.env" last only) || exit $?
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    # What: deploy/prod is the primary unless stored else
    # Why: a hand-set LISTEN_IP must not change its role
    # From: Issue #1683 | PR #2017
    if is_prod_stack_path "${dir}"; then
        found=prod
        [[ "${stored}" != "${secondary}" ]] || found=secondary
    elif [[ "${stored}" = "${secondary}" ]] || env_raw_assignments LISTEN_IP "${settings}/.env" exists only; then
        found=secondary
    elif [[ -f "${dir}/docker-compose.yml" && -f "${PROD_COMPOSE}" ]]; then
        found=quickstart
    fi
    [[ "${found}" = "${role}" ]]
}

# What: true when git tracks the .env of stack dir $1
# Why: a v0.3 .env is a git template; a write blocks git
# From: Issue #1683
git_tracks_env() {
    local tracked
    [[ -e "${1%/"${PROD_STACK_REL}"}/.git" ]] || return 1
    tracked=$(git -C "$1" ls-files -- .env) \
        || die "Failed to read the git index of $1 (exit $?)."
    [[ -n "${tracked}" ]]
}

# What: the archived settings $1/.env fit a tracked $2/.env
# Why: restore must not overwrite the template git tracks
# From: Issue #1683
keep_tracked_env() {
    local template
    [[ -f "$1/.env" ]] && git_tracks_env "$2" || return 0
    if [[ ! -e "$1/.env.local" ]]; then
        mv -- "$1/.env" "$1/.env.local" || die "Failed to rename the unpacked .env (exit $?); nothing was restored."
        print_warn "Git tracks $2/.env; the settings of the backup go to $2/.env.local."
        return
    fi
    work_path template
    git -C "$2" show HEAD:./.env > "${template}" || die "Failed to read $2/.env from git (exit $?); nothing was restored."
    if yes_no_or_die "the unpacked .env" cmp -s -- "${template}" "$1/.env"; then
        rm -f -- "$1/.env" || die "Failed to remove the unpacked .env (exit $?); nothing was restored."
    else
        die "Git tracks $2/.env, and the backup has its own .env and .env.local. Run setup.sh update $2 first, then restore. Nothing was restored."
    fi
}

# What: true if only $1.local holds the settings of $1
# Why: a v0.4.0 install can have no .env
# From: Issue #1683 | PR #2044
is_lone_env_local() {
    [[ -f "$1.local" && ! -e "$1" ]]
}

# What: the stack's settings file, <install dir>/.env
# Why: setup.sh and the ui write it; .env.local overrides
# From: Issue #1683 | PR #2017
runtime_env_file_for_install_dir() {
    local env_file
    env_file=$(stack_settings_dir "$1") || exit $?
    env_file="${env_file}/.env"
    # What: a lone .env.local holds the settings
    # Why: renaming it here would write during a read
    # From: Issue #1683 | PR #2017
    if is_lone_env_local "${env_file}"; then
        printf '%s\n' "${env_file}.local"
        return 0
    fi
    # What: next to a .env git tracks, .env.local counts
    # Why: a v0.3 .env is a git template; a write blocks git
    # From: Issue #1683 | PR #2020
    if [[ -f "${env_file}.local" ]] && git_tracks_env "$1"; then
        env_file="${env_file}.local"
    fi
    printf '%s\n' "${env_file}"
}

# What: the settings file of $1 for a command that writes
# Why: a lone .env.local is renamed; it only overrides
# From: Issue #1683 | PR #2017
writable_env_file() {
    local env_file
    env_file=$(stack_settings_dir "$1") || exit $?
    env_file="${env_file}/.env"
    if is_lone_env_local "${env_file}"; then
        with_env_lock "${env_file}" _rename_lone_env_local_locked "${env_file}" || exit $?
    fi
    runtime_env_file_for_install_dir "$1"
}

# What: renames $1.local to $1 while $1 does not exist
# Why: under the lock the Admin UI cannot write it first
# From: Issue #1683
_rename_lone_env_local_locked() {
    local env_file="$1"
    [[ ! -e "${env_file}" ]] || return 0
    mv -- "${env_file}.local" "${env_file}" \
        || die "Failed to rename ${env_file}.local to ${env_file} (exit $?)."
    print_warn "Renamed ${env_file}.local to ${env_file}: .env holds the settings, a new .env.local only overrides single keys." >&2
}

# What: names the keys <file>.local overrides
# Why: a forgotten test override must stay visible
# From: Issue #1683 | PR #2017
note_env_overrides() {
    local env_file="$1" keys
    [[ -f "${env_file}.local" ]] || return 0
    keys=$(env_file_keys "${env_file}.local") || exit $?
    keys=$(lines_joined ' ' "${keys}") || exit $?
    print_warn "${env_file}.local overrides ${keys:-no key} of ${env_file}; delete it to run with ${env_file} alone."
    env_key_or_old_name "${env_file}" warn
}

# What: reports DHCP options that no service reads
# Why: the operator has to enter them in the Admin UI
# From: Issue #1683
note_unread_dhcp_options() {
    local options
    options=$(get_env_var DHCP_PROXY_CUSTOM_OPTIONS "$1") || exit $?
    [[ -z "${options}" ]] \
        || print_warn "DHCP_PROXY_CUSTOM_OPTIONS=${options} has no effect: no service reads this key. Enter the options on the Admin UI DHCP page, then delete the key."
}

# What: volume $1 exists (0) or not (1); else dies with $2
# Why: a lookup error must never read as "no data"
# From: Issue #1683 | PR #1858
docker_volume_exists() {
    local names
    names=$(docker volume ls -q) || die "Cannot look up the Docker volume $1 (exit $?); $2"
    list_has "$1" "${names}"
}

# What: true if setup.sh $1 defines function $2
# Why: other code may be older; its own way is then taken
# From: Issue #1683 | PR #2020
setup_sh_defines() {
    yes_no_or_die "the functions of $1" grep -q "^$2()" "$1"
}

# What: docker compose with one install's env and files
# Why: every call must see the stack with all its overrides
# From: Issue #1683 | PR #1858
stack_compose() {
    local install_dir="$1" env_file="$2" real rows state override existing profiles name settings
    local -a files=() sot_env=() env_args=() role_env=()
    shift 2
    # What: compose gets the real path, not the link
    # Why: labels and bind sources name one dir per stack
    # From: Issue #1683 | PR #2017
    real=$(physical_dir "${install_dir}") || exit $?
    [[ ! "${env_file%/*}" -ef "${real}" ]] || env_file="${real}/${env_file##*/}"
    install_dir="${real}"
    files=(-f "${install_dir}/docker-compose.yml")
    # What: the setup.sh of other code runs its compose
    # Why: rolled-back compose files need their own SOT
    # From: Issue #1683 | PR #2020
    if [[ -n "${STACK_SETUP_SH:-}" ]] && setup_sh_defines "${STACK_SETUP_SH}" cmd_compose; then
        env -u STACK_SETUP_SH bash "${STACK_SETUP_SH}" compose "${install_dir}" "$@"
        return
    fi
    # What: the base file plus the first operator override
    # Why: any -f disables compose's own file discovery
    # From: Issue #1683 | PR #1858
    settings=$(stack_settings_dir "${install_dir}") || exit $?
    for override in "${COMPOSE_OVERRIDE_FILES[@]/#/"${settings}/"}"; do
        [[ -f "${override}" ]] || continue
        files+=(-f "${override}")
        break
    done
    state=$(install_state_root "${install_dir}" "${env_file}") \
        || die "Cannot resolve the state root of ${install_dir} (exit $?)."
    rows=$(sot_compose_env "${env_file}" "${state}") || exit $?
    mapfile -t sot_env <<< "${rows}" || return $?
    # What: <file>.local as the second env file
    # Why: compose takes a key from the later file
    # From: Issue #1683 | PR #2017
    env_args=(--env-file "${env_file}")
    [[ ! -f "${env_file}.local" ]] || env_args+=(--env-file "${env_file}.local")
    # What: the role profile goes with every compose run
    # Why: an .env from before the profiles names no role
    # From: Issue #1683 | PR #2020
    existing=$(get_env_var COMPOSE_PROFILES "${env_file}" nonempty) || exit $?
    profiles=$(compose_profiles_for "${install_dir}" "${existing}") || exit $?
    # What: ROLE_* values of a secondary for the prod file
    # Why: a primary keeps them empty, its own values hold
    # From: Issue #1683 | PR #2020
    if install_dir_is secondary "${install_dir}"; then
        role_env_into role_env "${env_file}"
    fi
    # What: compose takes the image values from .env only
    # Why: a shell value would start old code on new images
    # From: Issue #1683 | PR #2020
    local -a unset_args=()
    for name in "${STACK_COMPOSE_UNSET_NAMES[@]}"; do
        unset_args+=(-u "${name}")
    done
    env "${unset_args[@]}" \
        "${sot_env[@]}" "${role_env[@]}" COMPOSE_PROFILES="${profiles}" docker compose "${env_args[@]}" "${files[@]}" "$@"
}

# What: fills array $1 with the ROLE_* rows of a secondary
# Why: one prod compose file serves both roles
# From: Issue #1683 | PR #2020
role_env_into() {
    local -n _role_out="$1"
    local env_file="$2" primary listen listen_https https_port name
    primary=$(get_env_var IP_HTTP "${env_file}") || exit $?
    name=$(get_env_var DNS_SECONDARY_NAME "${env_file}") || exit $?
    listen=$(get_env_var LISTEN_IP "${env_file}") || exit $?
    listen_https=$(get_env_var LISTEN_IP_HTTPS "${env_file}") || exit $?
    https_port=$(get_env_var DNS_HTTPS_HOST_PORT "${env_file}") || exit $?
    _role_out=("ROLE_LOG_HOST=${primary}" "ROLE_DNS_IP=${listen}" "ROLE_DNS_HTTPS_IP=${listen_https}"
        "ROLE_DNS_HTTPS_HOST_PORT=${https_port}" "ROLE_CONFIG_MODE=rw"
        "ROLE_LOG_SUFFIX=${name:+-${name}}")
}

# What: fills an array with the services of a stack
# Why: one reader of the compose service list; rc on failure
# From: Issue #1683 | PR #2017
stack_services_into() {
    local -n _stack_services_ref="$1"
    local list
    list=$(stack_compose "$2" "$3" config --services) || return $?
    mapfile -t _stack_services_ref <<< "${list}"
}

# What: sorted entries of a volume/dir: mode, owner, hash
# Why: a copy counts only when both lists are equal
# From: Issue #1683 | PR #1858
path_manifest() (
    local dir="$1" nl entries p t m sum
    is_absolute_path "${dir}" || dir=$(volume_dir "${dir}") || exit $?
    cd -- "${dir}" || die "Cannot enter ${dir} (exit $?)."
    nl=$(find . -name $'*\n*') || die "Cannot list ${dir} (exit $?)."
    [[ -z "${nl}" ]] || die "${dir}: a file name contains a newline and cannot be verified"
    entries=$(find . | sort) || die "Cannot list ${dir} (exit $?)."
    while IFS= read -r p; do
        if [[ -L "${p}" ]]; then
            t=$(readlink "${p}") || die "Cannot read the link ${dir}/${p} (exit $?)."
            printf 'L %s -> %s\n' "${p}" "${t}"
        elif [[ -d "${p}" ]]; then
            m=$(stat -c '%a %u %g' "${p}") || die "Cannot read ${dir}/${p} (exit $?)."
            printf 'D %s %s\n' "${p}" "${m}"
        elif [[ -f "${p}" ]]; then
            m=$(stat -c '%a %u %g %s' "${p}") || die "Cannot read ${dir}/${p} (exit $?)."
            sum=$(sha256sum "${p}") || die "Cannot hash ${dir}/${p} (exit $?)."
            printf 'F %s %s %s\n' "${p}" "${m}" "${sum%% *}"
        else
            m=$(stat -c '%F %a %u %g' "${p}") || die "Cannot read ${dir}/${p} (exit $?)."
            printf 'O %s %s\n' "${p}" "${m}"
        fi
    done <<< "${entries}"
)

# What: dies naming the first entry where two lists differ
# Why: a mismatch must show the exact entry as evidence
# From: Issue #1683 | PR #1858
manifest_mismatch_die() {
    local what="$1" want="$2" have="$3" i
    local -a w h
    mapfile -t w <<< "${want}" || exit $?
    mapfile -t h <<< "${have}" || exit $?
    for (( i = 0; i < ${#w[@]} || i < ${#h[@]}; i++ )); do
        if [[ "${w[i]-}" != "${h[i]-}" ]]; then
            die "${what}: entry $(( i + 1 )) differs: source '${w[i]-<none>}', copy '${h[i]-<none>}'."
        fi
    done
    die "${what}: the entry lists differ."
}

# What: prints none, copied or completed for a record
# Why: a rerun must finish or undo what the last run began
# From: Issue #1683
quickstart_migration_state() {
    local record="$1" old_env="$2" sum
    [[ -e "${record}" ]] || { printf 'none\n'; return 0; }
    sum=$(sha256sum < "${old_env}") || die "Failed to read ${old_env} (exit $?)."
    # What: completed counts for this very .env only
    # Why: an old record must not end a new install
    # From: Issue #1683
    awk -F'|' -v sum="${sum%% *}" 'BEGIN { s = "none" }
        $1 == "rolledback" { s = "none" }
        $1 == "copied" { s = "copied" }
        $1 == "completed" { s = ($3 == sum) ? "completed" : "none" }
        END { print s }' "${record}" || die "Failed to read ${record} (exit $?)."
}

# What: prints one entry of dir $1, nothing when empty
# Why: one owner of the "is this dir empty" question
# From: Issue #1683 | PR #2017
dir_first_entry() {
    find -H "$1" -mindepth 1 -maxdepth 1 "${@:2}" -print -quit
}

# What: copies a volume into a dir, proven equal, recorded
# Why: a partial or unproven copy must never count as done
# From: Issue #1683 | PR #1858
copy_volume_to_dir() {
    local volume="$1" dir="$2" record="$3" want have stage parent entries digest src
    local -a lines
    if ! docker_volume_exists "${volume}" "nothing was copied."; then
        print_skip "Copying Docker volume ${volume}: the volume does not exist"
        return 0
    fi
    want=$(path_manifest "${volume}") \
        || die "Cannot list the Docker volume ${volume} (exit $?); nothing was copied."
    entries=""
    if [[ -e "${dir}" ]]; then
        entries=$(dir_first_entry "${dir}") || die "Cannot read ${dir} (exit $?); nothing was copied."
    fi
    if [[ -n "${entries}" ]]; then
        have=$(path_manifest "${dir}") || die "Cannot list ${dir} (exit $?); nothing was copied."
        [[ "${have}" == "${want}" ]] \
            || manifest_mismatch_die "${dir} already holds other data than ${volume} and was not changed" "${want}" "${have}"
    else
        parent=$(dirname -- "${dir}") || exit $?
        stage="${parent}/.${dir##*/}.quickstart-copy"
        mkdir -p -- "${parent}" || die "Failed to create ${parent} (exit $?)."
        rm -rf -- "${stage}" || die "Failed to remove the unfinished copy ${stage} (exit $?)."
        src=$(volume_dir "${volume}") || exit $?
        cp -a -- "${src}" "${stage}" \
            || die "Failed to copy the Docker volume ${volume} to ${stage} (exit $?); ${dir} was not changed."
        have=$(path_manifest "${stage}") || die "Cannot list ${stage} (exit $?); ${dir} was not changed."
        [[ "${have}" == "${want}" ]] \
            || manifest_mismatch_die "The copy of ${volume} in ${stage} is incomplete; ${dir} was not changed" "${want}" "${have}"
        if [[ -e "${dir}" ]]; then
            rmdir -- "${dir}" || die "Failed to replace the empty ${dir} (exit $?)."
        fi
        mv -- "${stage}" "${dir}" || die "Failed to move ${stage} to ${dir} (exit $?)."
    fi
    digest=$(sha256sum <<< "${want}") || die "Failed to hash the entry list of ${volume} (exit $?)."
    mapfile -t lines <<< "${want}" || exit $?
    printf 'copied|%s|%s|%s|%s\n' "${volume}" "${dir}" "${digest%% *}" "${#lines[@]}" >> "${record}" \
        || die "Failed to record the copy of ${volume} in ${record} (exit $?)."
    print_ok "Copied ${volume} into ${dir} (${#lines[@]} entries, verified)"
}

# What: default state subdir of a prod key, from the SOT
# Why: the dir names exist only in the SOT
# From: Issue #1683 | PR #1912
prod_state_subdir() {
    local key="$1" rows name sub
    rows=$(lancache_sot_list state_dir_keys runtime) || exit $?
    name=$(row_value "${key}" ' ' "${rows}") \
        || die "The SOT runtime.state_dir_keys names no directory for ${key}."
    sub=$(prod_env_default "${name}") || exit $?
    [[ "${sub}" =~ ^[a-z0-9-]+$ ]] \
        || die "The SOT default of ${name} is no directory name: ${sub}"
    printf '%s\n' "${sub}"
}

# What: first column of the rows of SOT list $1
# Why: key lists of the SOT name the key first
# From: Issue #1683
sot_list_keys() {
    local rows
    rows=$(lancache_sot_list "$1" runtime) || exit $?
    awk '{ print $1 }' <<< "${rows}"
}

# What: the .env keys of the state dirs, from the SOT
# Why: a new state dir needs no second list here
# From: Issue #1683
prod_state_keys() {
    sot_list_keys state_dir_keys
}

# What: "volume dir" per row of quickstart_volume_keys
# Why: copy and postcondition read the same mapping
# From: Issue #1683 | PR #1858
quickstart_volume_dirs() {
    local env_file="$1" rows volume key dir
    rows=$(lancache_sot_list quickstart_volume_keys runtime) || exit $?
    while read -r volume key; do
        dir=$(prod_state_dir_for_key "${key}" "${env_file}") || die "Cannot resolve the directory of ${key} (exit $?)."
        printf '%s %s\n' "${volume}" "${dir}"
    done <<< "${rows}"
}

# What: a state key's dir: its value, else root/subdir
# Why: install, backup and compose must find the same dir
# From: Issue #1683 | PR #1858
prod_state_dir_for_key() {
    local key="$1" env_file="$2" state="${3:-}" dir="" sub role_sub stack_dir
    [[ -z "${env_file}" ]] || dir=$(get_env_var "${key}" "${env_file}") \
        || die "Cannot read ${key} from ${env_file} (exit $?)."
    if [[ -z "${dir}" ]]; then
        if [[ -n "${env_file}" && -z "${state}" ]]; then
            stack_dir=$(stack_dir_of_settings "${env_file%/*}") || exit $?
            state=$(install_state_root "${stack_dir}" "${env_file}") \
                || die "Cannot resolve the state root of ${env_file} (exit $?)."
        fi
        [[ -n "${state}" ]] || die "No LANCACHE_STATE_DIR for ${key} (env file: ${env_file:-none})."
        sub=$(prod_state_subdir "${key}") || die "Cannot read the default directory of ${key} (exit $?)."
        dir="${state}/${sub}"
        role_sub=$(prod_state_role_sub "${key}" "${env_file}") || exit $?
        # What: old data in the flat dir stays put.
        # Why: a new default must not hide old zones.
        # From: Issue #1683 | PR #2020
        if [[ -z "${role_sub}" || -d "${dir}${role_sub}" ]] || ! legacy_dir_holds_data "${dir}"; then
            dir="${dir}${role_sub}"
        fi
    fi
    printf '%s\n' "${dir}"
}

# What: role part of a state dir: /primary, /secondary/name
# Why: dns runs in both roles; their data never shares a dir
# From: Issue #1683 | PR #2020
prod_state_role_sub() {
    local key="$1" env_file="$2" keys name role secondary stack_dir
    local -a role_keys=()
    keys=$(prod_env_default STATE_ROLE_KEYS) || exit $?
    list_items_into role_keys "${keys}"
    list_has "${key}" "${role_keys[@]}" || return 0
    role=$(stack_role_name "${env_file%/*}") || exit $?
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    if [[ "${role}" != "${secondary}" ]]; then
        printf '/%s\n' "${role}"
        return 0
    fi
    stack_dir=$(stack_dir_of_settings "${env_file%/*}") || exit $?
    name=$(secondary_name_of "${stack_dir}") || exit $?
    printf '/%s/%s\n' "${role}" "${name}"
}

# What: a secondary's name: stored, else its dir name
# Why: old secondaries store none; --rotate names the dir
# From: Issue #1683 | PR #2020
secondary_name_of() {
    local dir="${1%/}" name settings rule
    settings=$(stack_settings_dir "${dir}") || exit $?
    name=$(get_env_var DNS_SECONDARY_NAME "${settings}/.env") || exit $?
    if [[ -z "${name}" ]] && ! is_prod_stack_path "${dir}"; then
        name="${dir##*/}"
    fi
    if ! is_secondary_name "${name}"; then
        rule=$(secondary_name_rule) || exit $?
        die "No valid secondary name for ${dir}: set DNS_SECONDARY_NAME (${rule}) or run setup.sh secondary --rotate."
    fi
    printf '%s\n' "${name}"
}

# What: copies a legacy ca.* set into the CA state dir
# Why: a new CA would break every client's TLS trust
# From: Issue #1683 | PR #1912
migrate_legacy_ca() {
    local src env_file="$2" remove="${3:-0}" dest f to ca_file step
    src=$(realpath -m "$1") || exit $?
    [[ -f "${src}/ca.crt" ]] || return 0
    dest=$(prod_state_dir_for_key CA_DIR "${env_file}") || exit $?
    ca_file=$(prod_env_default CA_CERT_FILE) || exit $?
    mkdir -p "${dest}" || die "Failed to create the CA state dir ${dest} (exit $?)."
    # What: compares every file first, then copies
    # Why: a new cert beside another key breaks HTTPS
    # From: Issue #1683 | PR #2044
    for step in compare copy; do
        for f in "${src}/ca."*; do
            # What: a legacy CA file name in the SOT layout
            # Why: old names are fixed; the SOT owns the new
            # From: Issue #1683 | PR #1858
            case "${f##*/}" in
                ca.crt) to=${ca_file} ;;
                ca.key) to=$(prod_env_default CA_KEY_FILE) || exit $? ;;
                ca.srl) to=$(prod_env_default CA_SERIAL_FILE) || exit $? ;;
                *) to=${f##*/} ;;
            esac
            if [[ ! -e "${dest}/${to}" ]]; then
                [[ "${step}" = copy ]] || continue
                copy_with_attributes --content "${f}" "${dest}/${to}" \
                    || die "Failed to copy ${f} to ${dest}/${to} (exit $?)."
            fi
            # What: the serial counter is not compared
            # Why: the CA moves it on with each new cert
            # From: Issue #1683 | PR #1858
            [[ "${f##*/}" != ca.srl ]] || continue
            cmp -- "${f}" "${dest}/${to}" \
                || die "${dest}/${to} is not the CA file ${f}; the CA in ${dest} was not changed. Keep one of the two, then run setup.sh again."
        done
    done
    # What: the source goes only after a good update
    # Why: a rollback to the old checkout still mounts it
    # From: Issue #1683 | PR #1858
    [[ "${remove}" = 1 ]] || return 0
    rm -f -- "${src}/ca."* || die "Failed to remove the legacy CA in ${src} (exit $?)."
    remove_empty_dirs_up "${src%/*}" "${src##*/}"
    print_ok "CA moved from ${src} to ${dest}"
}

# What: install-dir argument as the real deploy/prod dir
# Why: current is a link; compose labels need one path
# From: Issue #1683 | PR #2017
resolve_stack_dir() {
    local dir out
    dir=$(realpath -m -- "$1") || die "Cannot resolve the path $1 (exit $?)."
    # What: <root>/current wins over an old root checkout
    # Why: after a move, the old code must not run again
    # From: Issue #1683 | PR #1858
    if [[ ! -f "${dir}/docker-compose.yml" && -f "${dir}/${CHANNEL_LINK_NAME}/${PROD_COMPOSE_REL}" ]]; then
        out="${dir}/${CHANNEL_LINK_NAME}/${PROD_STACK_REL}"
    elif [[ ! -f "${dir}/docker-compose.yml" && -f "${dir}/${PROD_COMPOSE_REL}" ]]; then
        out="${dir}/${PROD_STACK_REL}"
    elif [[ ! -f "${dir}/docker-compose.yml" ]]; then
        out=$(stack_dir_of_settings "${dir}") || exit $?
    else
        out="${dir}"
    fi
    realpath -m -- "${out}" || die "Cannot resolve the path ${out} (exit $?)."
}

# What: puts back lost files and dirs the old stack mounts
# Why: a git pull drops them; the old stack must restart
# From: Issue #1683 | PR #1858
restore_quickstart_mounts() {
    local old_dir="$1" old_env="$2" record="$3" sources src rel commit entry empty_dir inside
    local missing="" tree meta path item perms
    local -a plan=()
    # What: only a git checkout can lose mount sources
    # Why: git history holds the files that were dropped
    # From: Issue #1683 | PR #1858
    [[ -e "${old_dir}/.git" ]] || return 0
    install_missing_tools jq
    sources=$(compose_config_value "${old_dir}" "${old_env}" \
        '.services[].volumes[]? | select(.type == "bind") | .source') \
        || die "Cannot list the bind mounts of ${old_dir} (exit $?); nothing was changed."
    while IFS= read -r src; do
        # What: only mount sources inside the old checkout
        # Why: git does not touch paths outside of it
        # From: Issue #1683 | PR #1858
        [[ "${src}" = "${old_dir}"/* ]] || continue
        # What: an empty dir is missing if git had a file
        # Why: docker makes a missing mount source a dir
        # From: Issue #1683 | PR #1858
        empty_dir=0
        if [[ -d "${src}" && ! -L "${src}" ]]; then
            inside=$(dir_first_entry "${src}") || die "Failed to list ${src} (exit $?)."
            [[ -z "${inside}" ]] || continue
            empty_dir=1
        elif [[ -e "${src}" ]]; then
            continue
        fi
        rel="${src#"${old_dir}"/}"
        # What: first-parent commit on HEAD that dropped it
        # Why: its parent holds the copy the old stack uses
        # From: Issue #1683 | PR #1858
        commit=$(git -C "${old_dir}" log -1 --format=%H -m --first-parent --diff-filter=D -- "${rel}") \
            || die "Failed to search the git history of ${old_dir} for ${rel} (exit $?)."
        entry=""
        if [[ -n "${commit}" ]]; then
            entry=$(git -C "${old_dir}" ls-tree "${commit}^" -- "${rel}") \
                || die "Failed to read ${rel} in ${commit}^ (exit $?)."
        fi
        # What: plans a file or a whole dir found in git
        # Why: no write before every source is known
        # From: Issue #1683
        case "${entry}" in
            100*" blob "*)
                plan+=("${commit}|${entry%% *}|${rel}|${empty_dir}")
                ;;
            040000" tree "*)
                tree=$(git -C "${old_dir}" ls-tree -r "${commit}^" -- "${rel}") \
                    || die "Failed to read the tree ${rel} in ${commit}^ (exit $?)."
                while IFS=$'\t' read -r meta path; do
                    case "${meta}" in
                        100644" blob "*|100755" blob "*) plan+=("${commit}|${meta%% *}|${path}|0") ;;
                        *) missing+=" ${old_dir}/${path} (git mode ${meta%% *})" ;;
                    esac
                done <<< "${tree}"
                ;;
            *)
                [[ "${empty_dir}" = 1 ]] || missing+=" ${src}"
                ;;
        esac
    done <<< "${sources}"
    [[ -z "${missing}" ]] \
        || die "These mount sources are missing and git has no older copy:${missing}. Restore them, then rerun setup.sh update. Nothing was changed."
    for item in "${plan[@]}"; do
        IFS='|' read -r commit perms rel empty_dir <<< "${item}" || exit $?
        src="${old_dir}/${rel}"
        # What: the restored file gets the mode git recorded
        # Why: git keeps only the executable bit of a file
        # From: Issue #1683 | PR #1858
        if [[ "${perms}" = 100755 ]]; then perms=0755; else perms=0644; fi
        if [[ "${empty_dir}" = 1 ]]; then
            rmdir -- "${src}" || die "Failed to remove the empty dir ${src} (exit $?)."
        fi
        mkdir -p "${src%/*}" || die "Failed to create ${src%/*} (exit $?)."
        write_file_atomically "${src}" "${perms}" -- git -C "${old_dir}" show "${commit}^:${rel}" \
            || die "Failed to restore ${src} from git (exit $?)."
        printf 'restored|%s\n' "${rel}" >> "${record}" || die "Failed to record ${rel} in ${record} (exit $?)."
        print_ok "Restored ${rel} for the old stack from git ${commit}^"
    done
}

# What: own cache domains of a v0.3 ui go to .env $3
# Why: they are in ui-data, which no prod service reads
# From: Issue #1683
adopt_quickstart_domains() {
    local volume name raw line value
    local -a domains=() added=()
    volume=$(compose_config_value "$1" "$2" --volume ui-data) || exit $?
    docker_volume_exists "${volume}" "the quickstart stack was not touched." || return 0
    name=$(prod_env_default CDN_DOMAINS_FILE) || exit $?
    raw=$(volume_file "${volume}" "${name##*/}") \
        || die "Failed to read the own domains from Docker volume ${volume} (exit $?); the quickstart stack was not touched."
    value=$(get_env_var CDN_CUSTOM_DOMAINS "$3" last only) || exit $?
    list_items_into domains "${value}"
    while IFS= read -r line; do
        [[ -n "${line}" && "${line}" != \#* ]] || continue
        ! list_has "${line}" "${domains[@]}" || continue
        # What: same form the ui accepts: name or .name
        # Why: the dns refuses a whole list with a bad entry
        # From: Issue #1683
        if [[ "${line#.}" != *.* ]] || ! is_valid_dns_name "${line#.}"; then
            print_warn "Own domain '${line}' of the old Admin UI is no valid name; it was not taken over."
            continue
        fi
        domains+=("${line}")
        added+=("${line}")
    done <<< "${raw}"
    (( ${#added[@]} > 0 )) || return 0
    set_env_key CDN_CUSTOM_DOMAINS "${domains[*]}" "$3" || exit $?
    print_ok "Took over ${#added[@]} own cache domain(s) from the old Admin UI: ${added[*]}"
}

# What: converts a quickstart install into deploy/prod
# Why: deploy/prod is the only supported profile
# From: Issue #1683 | PR #1858
migrate_quickstart_install() (
    local old_dir="$1" stack_dir="${PROD_STACK_DIR}" new_env old_env record key value volume f
    local old_volumes prod_volumes rows missing copies keys old_raw new_raw old_value line path_keys
    local https_ip https_on fresh kept kept_list stamp done_stamp dest row_names prod_repo channel env_sum
    local -a copy_lines path_key_list=()
    path_keys=$(lancache_sot_list quickstart_path_keys runtime) || exit $?
    list_items_into path_key_list "${path_keys}"
    # What: an .env.local of the old dir stops the move
    # Why: only .env moves; its values would get lost
    # From: Issue #1683
    [[ ! -e "${old_dir}/.env.local" ]] \
        || die "${old_dir}/.env.local overrides settings, and the move to ${stack_dir} takes only .env. Put its values into ${old_dir}/.env, delete it, then rerun setup.sh update. Nothing was changed."
    new_env=$(writable_env_file "${stack_dir}") || exit $?
    old_env="${old_dir}/.env"
    record="${old_dir}/.quickstart-migration"
    [[ -f "${old_env}" ]] || die "Cannot migrate ${old_dir}: ${old_env} is missing."
    local state
    state=$(quickstart_migration_state "${record}" "${old_env}") || exit $?
    if [[ "${state}" = completed && -f "${new_env}" ]]; then
        print_step "Finishing the migration of ${old_dir}"
        begin_stack_change update
        finish_quickstart_migration "${old_dir}" "${record}" "${stack_dir}"
        return 0
    fi
    # What: HTTPS mode without its second IP stops first
    # Why: HTTPS is optional; HTTP mode needs one IP only
    # From: Issue #1683 | PR #1858
    https_ip=$(env_key_or_old_name "${old_env}" read IP_HTTPS) \
        || die "Cannot read IP_HTTPS from ${old_env} (exit $?)."
    https_on=$(env_key_or_old_name "${old_env}" read HTTPS_ENABLED) \
        || die "Cannot read HTTPS_ENABLED from ${old_env} (exit $?)."
    https_on=$(bool_word HTTPS_ENABLED "${https_on}") || exit $?
    [[ "${https_on}" != 1 || -n "${https_ip}" ]] \
        || die "HTTPS mode is on in ${old_env}, but it names no second LAN IP (IP_HTTPS or IP_SSL). Add a free LAN IP to this host and set IP_HTTPS=<that IP>, or turn HTTPS mode off, then rerun setup.sh update. Nothing was changed."
    print_step "Migrating the quickstart install at ${old_dir} to ${stack_dir}"
    restore_quickstart_mounts "${old_dir}" "${old_env}" "${record}"
    # What: convergence paused for the whole migration
    # Why: the timer must not run compose mid-migration
    # From: Issue #1683 | PR #1858
    begin_stack_change update
    local -a rollback=(rollback_quickstart_migration "${old_dir}" "${record}" "${stack_dir}" "${new_env}")
    # What: a run that was cut off is rolled back first
    # Why: its copies and its .env may be out of date
    # From: Issue #1683
    if [[ "${state}" = copied ]]; then
        print_warn "An earlier migration run was cut off; its way back is finished first."
        if ! run_rollback "${rollback[@]}"; then
            state=$(quickstart_migration_state "${record}" "${old_env}") || exit $?
            [[ "${state}" = none ]] || die "The earlier migration run could not be rolled back; nothing else was changed."
            rollback_is_over
        fi
    fi
    capture_stack_health_baseline "${old_dir}" "${old_env}"
    # What: a retry writes the .env of a failed run anew
    # Why: the .env of a completed migration is in use
    # From: Issue #1683 | PR #1858
    fresh=1
    if [[ -f "${new_env}" ]]; then
        fresh=0
        if [[ -f "${record}" ]]; then
            fresh=$(awk -F'|' '$1 == "envlocal" { m = 1 } $1 == "completed" { m = 0 }
                END { print m + 0 }' "${record}") \
                || die "Failed to read ${record} (exit $?)."
        fi
    fi
    if [[ "${fresh}" = 1 ]]; then
        write_file_atomically "${new_env}" 0600 < "${old_env}" || die "Failed to create ${new_env} from ${old_env}."
        stamp=$(utc_stamp iso) || exit $?
        printf 'envlocal|%s\n' "${stamp}" >> "${record}" \
            || die "Failed to record the new ${new_env} in ${record} (exit $?)."
    fi
    # What: without a state root the old dir becomes it
    # Why: the old stack has its data inside its checkout
    # From: Issue #1683 | PR #2017
    if ! env_raw_assignments LANCACHE_STATE_DIR "${new_env}" exists; then
        set_env_key LANCACHE_STATE_DIR "${old_dir}" "${new_env}" || exit $?
    fi
    # What: relative paths become absolute to old dir
    # Why: prod resolves them against deploy/prod instead
    # From: Issue #1683 | PR #1858
    for key in "${path_key_list[@]}"; do
        value=$(get_env_var "${key}" "${new_env}" last only) || die "Cannot read ${key} from ${new_env} (exit $?)."
        dest=$(path_from_dir "${old_dir}" "${value}") || exit $?
        [[ "${dest}" != "${value}" ]] || continue
        set_env_key "${key}" "${dest}" "${new_env}" || exit $?
    done
    # What: every quickstart setting reaches .env
    # Why: changed secrets or IPs break running clients
    # From: Issue #1683 | PR #1858
    keys=$(env_file_keys "${old_env}") || exit $?
    while IFS= read -r key; do
        [[ -n "${key}" ]] || continue
        if list_has "${key}" "${path_key_list[@]}"; then
            old_value=$(get_env_var "${key}" "${old_env}" last only) || die "Cannot read ${key} from ${old_env} (exit $?)."
            new_raw=$(get_env_var "${key}" "${new_env}" last only) || die "Cannot read ${key} from ${new_env} (exit $?)."
            old_value=$(path_from_dir "${old_dir}" "${old_value}") || exit $?
            [[ "${new_raw}" == "${old_value}" ]] && continue
        else
            old_raw=$(env_raw_assignments "${key}" "${old_env}" last only) || die "Cannot read ${key} from ${old_env} (exit $?)."
            new_raw=$(env_raw_assignments "${key}" "${new_env}" last only) || die "Cannot read ${key} from ${new_env} (exit $?)."
            [[ "${new_raw}" == "${old_raw}" ]] && continue
        fi
        die "Postcondition failed: ${key} in ${new_env} differs from ${old_env}; nothing counts as migrated."
    done <<< "${keys}"
    adopt_quickstart_domains "${old_dir}" "${old_env}" "${new_env}"
    # What: .env gets its image pins and keys now
    # Why: the prod compose has no default; render pre-stop
    # From: Issue #1683 | PR #1912
    migrate_env_for_update "${stack_dir}" \
        || die "Cannot prepare ${new_env} for the prod stack (exit $?); the quickstart stack in ${old_dir} was not stopped."
    # What: the hint gives the tag to one run, not to .env
    # Why: the old timer would start new images from there
    # From: Issue #1683
    channel=$(resolve_lancache_image_channel "${old_env}") || exit $?
    # What: the new images are here before the old stop
    # Why: its DNS serves the LAN and maybe this pull
    # From: Issue #1683
    pull_stack_images "${stack_dir}" "${new_env}" \
        "the quickstart stack in ${old_dir} was not stopped. If ${old_env} pins LANCACHE_IMAGE_TAG to a v0.3 release, leave that file as it is and run: sudo LANCACHE_IMAGE_TAG=${channel} ${SCRIPT_DIR}/setup.sh update ${old_dir}"
    # What: v0.3.2 plaintext UI password becomes a hash
    # Why: the ui needs user and hash; no plaintext stays
    # From: Issue #1683 | PR #1858
    ensure_ui_password_hash "${new_env}"
    # What: every quickstart volume has a home in prod
    # Why: data without a target would be left behind
    # From: Issue #1683 | PR #1858
    old_volumes=$(stack_compose "${old_dir}" "${old_env}" config --volumes) \
        || die "Cannot list the volumes of ${old_dir} (exit $?); the quickstart stack was not touched."
    prod_volumes=$(stack_compose "${stack_dir}" "${new_env}" config --volumes) \
        || die "Cannot list the volumes of ${PROD_COMPOSE} (exit $?); the quickstart stack was not touched."
    rows=$(lancache_sot_list quickstart_volume_keys runtime) || exit $?
    kept_list=$(lancache_sot_list quickstart_volumes_kept runtime) || exit $?
    missing="" kept=""
    while IFS= read -r volume; do
        [[ -n "${volume}" ]] || continue
        list_has "${volume}" "${prod_volumes}" && continue
        row_names=$(cut -d' ' -f1 <<< "${rows}") || exit $?
        list_has "${volume}" "${row_names}" && continue
        # What: SOT-listed v0.3 volumes stay, untouched
        # Why: nothing is deleted; the operator decides
        # From: Issue #1683 | PR #1858
        if list_has "${volume}" "${kept_list}"; then
            kept+=" $(compose_config_value "${old_dir}" "${old_env}" --volume "${volume}")" || exit $?
            continue
        fi
        missing+=" ${volume}"
    done <<< "${old_volumes}"
    [[ -z "${missing}" ]] || die "Quickstart volume(s)${missing} have no home in ${PROD_COMPOSE}; the quickstart stack was not touched."
    # What: the PSL lands before the old stack stops
    # Why: the ui renders nginx only with it; dns/proxy wait
    # From: Issue #1683 | PR #1858
    prod_repo=$(deploy_prod_repo_root "${stack_dir}") || exit $?
    ensure_public_suffix_list "${prod_repo}"
    # What: names and target dirs resolve before the backup
    # Why: the backup stops and restarts the old stack too
    # From: Issue #1683 | PR #1858
    copies=$(quickstart_volume_dirs "${new_env}") \
        || die "Cannot resolve the state directories of ${new_env} (exit $?); the quickstart stack was not touched."
    mapfile -t copy_lines <<< "${copies}" || exit $?
    local -a copy_names=()
    for line in "${copy_lines[@]}"; do
        volume=$(compose_config_value "${old_dir}" "${old_env}" --volume "${line%% *}") || exit $?
        copy_names+=("${volume}")
    done
    # What: backup only after every pre-stop check passed
    # Why: a bad setting must stop before the stack stops
    # From: Issue #1683
    ( cmd_backup --config "${old_dir}" ) \
        || die "Pre-migration backup of ${old_dir} failed; the quickstart stack was not touched."
    # What: from the stop on a failure starts the old stack
    # Why: its DNS serves the LAN; nothing else restarts it
    # From: Issue #1683
    roll_back_if_stopped "${old_dir}" "${rollback[@]}"
    stop_stack "${old_dir}" "${old_env}" "; no file of the quickstart stack was touched"
    local i
    for i in "${!copy_lines[@]}"; do
        copy_volume_to_dir "${copy_names[${i}]}" "${copy_lines[${i}]#* }" "${record}"
    done
    # What: prod uses the CA the quickstart clients trust
    # Why: another CA would break every client's TLS trust
    # From: Issue #1683 | PR #1858
    migrate_legacy_ca "${old_dir}/certs" "${new_env}"
    set_health_context "${stack_dir}" "${new_env}"
    validate_compose_config "${stack_dir}"
    local apply_rc=0
    # What: the migrated stack starts as any update does
    # Why: its ui fills the empty config volume first
    # From: Issue #1683 | PR #1858
    apply_stack_update_ordered "${stack_dir}" "${rollback[@]}" || apply_rc=$?
    on_exit resume_convergence_at_exit
    finish_gated_change "${apply_rc}" \
        "The migrated stack failed its health gate; the quickstart stack in ${old_dir} runs again and nothing counts as migrated. Fix the cause, then rerun setup.sh update." \
        "The migrated stack failed its health gate, and restarting the quickstart stack in ${old_dir} failed too." "${old_dir}"
    done_stamp=$(utc_stamp iso) || exit $?
    env_sum=$(sha256sum < "${old_env}") || die "Failed to read ${old_env} (exit $?)."
    printf 'completed|%s|%s\n' "${done_stamp}" "${env_sum%% *}" >> "${record}" \
        || die "Failed to record the completed migration in ${record} (exit $?)."
    finish_quickstart_migration "${old_dir}" "${record}" "${stack_dir}"
    [[ -z "${kept}" ]] \
        || print_warn "Old logs and snapshots without a place in the new stack stay in:${kept}. Remove them with docker volume rm when no longer needed."
)

# What: host services, then old files go, then the record
# Why: a run cut off in here repeats only this part
# From: Issue #1683
finish_quickstart_migration() {
    local old_dir="$1" record="$2" stack_dir="$3" bundle copy restored dir aside_list
    local -a aside=()
    bundle=$(lancache_sot_list quickstart_bundle_copies runtime) || exit $?
    write_lancache_host_services "${stack_dir}"
    # What: bundle removed last; its absence marks done
    # Why: an interrupted run resumes on the next update
    # From: Issue #1683 | PR #1858
    while IFS= read -r copy; do
        rm -f "${old_dir}/${copy}" || die "Failed to remove the quickstart copy ${old_dir}/${copy}."
    done <<< "${bundle}"
    # What: files put back for the old stack go too
    # Why: only the old stack needed them
    # From: Issue #1683 | PR #1858
    restored=$(awk -F'|' '$1 == "restored" { print $2 }' "${record}") || die "Failed to read ${record} (exit $?)."
    while IFS= read -r copy; do
        [[ -n "${copy}" ]] || continue
        rm -f "${old_dir}/${copy}" || die "Failed to remove the restored file ${old_dir}/${copy}."
    done <<< "${restored}"
    # What: dirs these removals emptied go too
    # Why: an empty scripts/ dir is a leftover
    # From: Issue #1683 | PR #1858
    while IFS= read -r copy; do
        [[ "${copy}" = */* ]] || continue
        remove_empty_dirs_up "${old_dir}" "${copy%/*}"
    done <<< "${bundle}"$'\n'"${restored}"
    rm -f "${old_dir}/docker-compose.yml" "${old_dir}/.env" || die "Failed to remove the quickstart files in ${old_dir}."
    resume_convergence
    print_ok "Quickstart install migrated to ${stack_dir}; its old Docker volumes were kept"
    # What: names copies of earlier failed migration runs
    # Why: nothing is deleted; the operator decides
    # From: Issue #1683 | PR #1858
    aside_list=$(awk -F'|' '$1 == "copied" { c[$3] = 1 }
        $1 == "rolledback" { for (d in c) print d ".rolledback-" $2; delete c }' "${record}") \
        || die "Failed to read ${record} (exit $?)."
    while IFS= read -r dir; do
        [[ -z "${dir}" || ! -e "${dir}" ]] || aside+=("${dir}")
    done <<< "${aside_list}"
    (( ${#aside[@]} == 0 )) \
        || print_warn "Copies of earlier failed migration runs stay in: ${aside[*]}. Remove them when no longer needed."
    # What: the record of a done migration changes its name
    # Why: a later quickstart install starts without it
    # From: Issue #1683
    mv -- "${record}" "${record}.done" || die "Failed to rename ${record} (exit $?)."
}

# What: removes dir $2 and its parents below $1 while empty
# Why: a dir that still holds files stays with its content
# From: Issue #1683 | PR #2017
remove_empty_dirs_up() {
    local root="$1" dir="$2"
    while [[ -n "${dir}" ]]; do
        if [[ -d "${root}/${dir}" ]]; then
            rmdir --ignore-fail-on-non-empty -- "${root}/${dir}" || die "Failed to remove ${root}/${dir} (exit $?)."
        fi
        if [[ "${dir}" = */* ]]; then
            dir="${dir%/*}"
        else
            dir=""
        fi
    done
}

# What: stops prod, moves copies aside, restarts quickstart
# Why: a failed migration must leave the old install running
# From: Issue #1683 | PR #1858
rollback_quickstart_migration() {
    local old_dir="$1" record="$2" stack_dir="$3" env_file="$4" stamp copies dir
    print_warn "Rolling back the migration; restarting the quickstart stack in ${old_dir}"
    ( stop_stack "${stack_dir}" "${env_file}" ) || return 1
    stamp=$(utc_stamp) || { print_error "Failed to read the time (exit $?)."; return 1; }
    copies=$(awk -F'|' '$1 == "rolledback" { delete c } $1 == "copied" { c[$3] = 1 } END { for (d in c) print d }' "${record}") \
        || { print_error "Failed to read ${record} (exit $?)."; return 1; }
    while IFS= read -r dir; do
        [[ -n "${dir}" && -e "${dir}" ]] || continue
        mv -- "${dir}" "${dir}.rolledback-${stamp}" \
            || { print_error "Failed to move ${dir} aside (exit $?)."; return 1; }
        print_warn "Moved the migrated copy ${dir} aside to ${dir}.rolledback-${stamp}"
    done <<< "${copies}"
    printf 'rolledback|%s\n' "${stamp}" >> "${record}" \
        || { print_error "Failed to record the rollback in ${record} (exit $?)."; return 1; }
    restart_stack_healthy "${old_dir}" "${old_dir}/.env" "quickstart stack in ${old_dir}" || return 1
    print_ok "The quickstart stack in ${old_dir} runs again"
}

# What: writes systemd or OpenRC units, or says why not
# Why: install must not enable units that were not written
# From: Issue #1683 | PR #1858
write_lancache_host_services() {
    local stack_dir="$1" manager setup_sh
    manager=$(host_service_manager) || exit $?
    setup_sh=$(unit_setup_sh "${stack_dir}") || exit $?
    HOST_SERVICES_AVAILABLE=1
    case "${manager}" in
        systemd) write_lancache_systemd_units "${stack_dir}" ;;
        openrc) write_lancache_openrc_services "${stack_dir}" ;;
        *)
            HOST_SERVICES_AVAILABLE=0
            print_warn "Neither systemd nor OpenRC found — host services were not written."
            print_warn "Start the stack after a reboot with: ${setup_sh} compose ${stack_dir} up -d"
            print_warn "Run the same command after a change of the LAN IP or the UI port in the Admin UI, and setup.sh update by hand: nothing here applies them on a schedule."
            ;;
    esac
}

# What: writes the units of this stack in the current form
# Why: an update can change the text of the units
# From: Issue #1683 | PR #2017
refresh_host_services() {
    local install_dir="$1" owner enabled=0
    host_unit_exists "${STACK_UNIT}" || return 0
    owner=$(stack_unit_install_dir) || exit $?
    [[ -n "${owner}" && "${owner}" -ef "${install_dir}" ]] || return 0
    ! host_unit_enabled "${STACK_UNIT}" || enabled=1
    write_lancache_host_services "${owner}"
    [[ "${enabled}" = 0 ]] || host_unit_action "${STACK_UNIT}" enable
}

# What: the stack and converge units run and start at boot
# Why: a stopped stack would stay down after a reboot
# From: Issue #1683 | PR #2020
enable_stack_units() {
    local unit unit_name
    for unit in "${STACK_UNITS[@]}"; do
        host_unit_action "${unit}" enable
        unit_name=$(host_unit_name "${unit}") || exit $?
        print_ok "${unit_name} enabled for boot"
    done
}

# What: units on for boot; names the commands to start now
# Why: a stack set up but not started must run after a boot
# From: Issue #1683
start_stack_later() {
    local install_dir="$1" auto_update="$2" unit command
    local -a units=("${STACK_UNITS[@]}")
    if [[ "${HOST_SERVICES_AVAILABLE}" != 1 ]]; then
        printf "\n  Not started. Start later with: %s compose %s up -d\n\n" "${SCRIPT_DIR}/setup.sh" "${install_dir}"
        return 0
    fi
    enable_stack_units
    if [[ "${auto_update}" = 1 ]]; then
        host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" enable
        units+=("${AUTO_UPDATE_TIMER_UNIT}")
    fi
    printf "\n  Not started. Start later with:\n"
    for unit in "${units[@]}"; do
        command=$(host_unit_command "${unit}" start) || exit $?
        printf '    %s\n' "${command}"
    done
    printf "\n"
}

# What: enables and starts the stack unit and the timer
# Why: the timer applies later Admin UI changes to the stack
# From: Issue #1683 | PR #2020
start_stack_units() {
    local unit
    enable_stack_units
    for unit in "${STACK_UNITS[@]}"; do
        host_unit_action "${unit}" start
    done
    # What: the timer now runs for good; nothing to resume
    # Why: a pause before this install may have found it off
    # From: Issue #1683 | PR #2017
    CONVERGENCE_PAUSED_BY=""
}

# What: the install dir the host's stack service runs
# Why: the unit may belong to another install on this host
# From: Issue #1683 | PR #2017
stack_unit_install_dir() {
    local init_file out rc=0
    host_unit_exists "${STACK_UNIT}" || return 0
    case "$(host_service_manager)" in
        systemd)
            out=$(systemctl show -p WorkingDirectory --value "${STACK_UNIT}" 2>&1) || rc=$?
            [[ "${rc}" -eq 0 ]] || die "Failed to read the directory of ${STACK_UNIT} (exit ${rc}): ${out}"
            [[ -z "${out}" ]] || printf '%s\n' "${out}"
            ;;
        openrc)
            init_file=$(openrc_init_file "${STACK_UNIT}") || exit $?
            sed -n 's/^[[:space:]].* compose \(.*\) up -d$/\1/;t found;d;:found;s/\\\(.\)/\1/g;p' "${init_file}" \
                || die "Failed to read ${init_file} (exit $?)."
            ;;
        *) ;;
    esac
}

# What: the setup.sh of the code that stack dir $1 is in
# Why: current may leave the channel dir this run comes from
# From: Issue #1683 | PR #2017
unit_setup_sh() {
    local root="${1%/"${PROD_STACK_REL}"}"
    [[ "${root}" != "$1" ]] || root="${SCRIPT_DIR}"
    printf '%s/setup.sh\n' "${root}"
}

# What: $1 as one systemd word; $2 = 1 for the program
# Why: a space would split it; a plain path stays unchanged
# From: Issue #1683 | PR #2017
systemd_word() {
    local word="${1//%/%%}"
    # What: $$ is a dollar sign in arguments only
    # Why: systemd expands no variable in the program path
    # From: Issue #1683 | PR #2017
    [[ "${2:-}" = 1 ]] || word="${word//\$/\$\$}"
    if [[ ! "$1" =~ ^[A-Za-z0-9/._:@%+,=-]+$ ]]; then
        word="${word//\\/\\\\}"
        word="\"${word//\"/\\\"}\""
    fi
    printf '%s\n' "${word}"
}

# What: writes the three OpenRC services of the stack
# Why: OpenRC has no timers, so loops stand in for them
# From: Issue #1683 | PR #1858
write_lancache_openrc_services() {
    local stack_dir="$1" setup_sh defaults log_dir stop_seconds
    local name job init_file
    setup_sh=$(unit_setup_sh "${stack_dir}") || exit $?
    defaults=$(runtime_defaults_list) || exit $?
    log_dir=$(runtime_default_in "${defaults}" OPENRC_LOG_DIR) || exit $?
    stop_seconds=$(runtime_default_in "${defaults}" OPENRC_STOP_TIMEOUT_SECONDS) || exit $?
    # What: shell-quoted words; a plain path stays as it is
    # Why: the init scripts are shell code
    # From: Issue #1683 | PR #2017
    printf -v setup_sh '%q' "${setup_sh}"
    printf -v stack_dir '%q' "${stack_dir}"
    local compose="${setup_sh} compose ${stack_dir}"
    init_file=$(openrc_init_file "${STACK_UNIT}") || exit $?
    write_file_atomically "${init_file}" 0755 <<EOF || die "Failed to write ${init_file}."
#!/sbin/openrc-run
description="LanCache-NG"

depend() {
	need ${OPENRC_DOCKER_SERVICE}
}

start() {
	ebegin "Starting LanCache-NG"
	${compose} up -d
	eend \$?
}

start_post() {
	rm -f ${STACK_STOPPED_BY_DOCKER}
}

stop() {
	ebegin "Stopping LanCache-NG"
	if service_stopping ${OPENRC_DOCKER_SERVICE}; then
		mkdir -p ${STACK_STOPPED_BY_DOCKER%/*} && : > ${STACK_STOPPED_BY_DOCKER}
	fi
	${compose} down
	eend \$?
}
EOF
    # What: one init script per job, named by its unit
    # Why: supervise-daemon runs one process per service
    # From: Issue #1683 | PR #1858
    for job in "converge ${CONVERGE_TIMER_UNIT}" "auto-update ${AUTO_UPDATE_TIMER_UNIT}"; do
        init_file=$(openrc_init_file "${job#* }") || exit $?
        name="${init_file##*/}" job="${job%% *}"
        write_file_atomically "${init_file}" 0755 <<EOF || die "Failed to write ${init_file}."
#!/sbin/openrc-run
description="LanCache-NG ${job} loop"
supervisor=supervise-daemon
command="${setup_sh}"
command_args="openrc-loop ${job} ${stack_dir}"
output_log="${log_dir}/${name}.log"
error_log="${log_dir}/${name}.log"
retry="TERM/${stop_seconds}/KILL/5"

depend() {
	after ${OPENRC_DOCKER_SERVICE}
}
EOF
    done
}

# What: writes the lancache systemd units
# Why: compose needs Docker, so the units start after it
# From: Issue #1683 | PR #1858
write_lancache_systemd_units() {
    local stack_dir="$1" setup_sh unit_dir
    local docker_unit="${DOCKER_UNIT}" timer_target="timers.target" defaults
    local converge_minutes boot_minutes restart_seconds update_calendar update_spread
    setup_sh=$(unit_setup_sh "${stack_dir}") || exit $?
    defaults=$(runtime_defaults_list) || exit $?
    unit_dir=$(runtime_default_in "${defaults}" SYSTEMD_UNIT_DIR) || exit $?
    converge_minutes=$(runtime_default_in "${defaults}" CONVERGE_TIMER_INTERVAL_MINUTES) || exit $?
    boot_minutes=$(runtime_default_in "${defaults}" CONVERGE_TIMER_BOOT_DELAY_MINUTES) || exit $?
    restart_seconds=$(runtime_default_in "${defaults}" STACK_UNIT_RESTART_SECONDS) || exit $?
    update_calendar=$(runtime_default_in "${defaults}" AUTO_UPDATE_TIMER_CALENDAR) || exit $?
    update_spread=$(runtime_default_in "${defaults}" AUTO_UPDATE_TIMER_SPREAD) || exit $?
    # What: quoted words; WorkingDirectory= only escapes %
    # Why: systemd takes the rest of that line as it is
    # From: Issue #1683 | PR #2017
    local work_dir="${stack_dir//%/%%}"
    setup_sh=$(systemd_word "${setup_sh}" 1) || exit $?
    stack_dir=$(systemd_word "${stack_dir}") || exit $?
    local compose="${setup_sh} compose ${stack_dir}"
    write_file_atomically "${unit_dir}/${STACK_UNIT}" 0644 <<EOF || die "Failed to write ${STACK_UNIT}."
[Unit]
Description=LanCache-NG
After=${docker_unit}
Requires=${docker_unit}

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=${work_dir}
ExecStart=${compose} up -d
ExecStop=${compose} down
Restart=on-failure
RestartSec=${restart_seconds}

[Install]
WantedBy=multi-user.target ${docker_unit}
EOF
    # What: one convergence run per start
    # Why: systemd never starts a oneshot that still runs
    # From: Issue #819
    write_file_atomically "${unit_dir}/${CONVERGE_SERVICE_UNIT}" 0644 <<EOF || die "Failed to write ${CONVERGE_SERVICE_UNIT}."
[Unit]
Description=LanCache-NG Convergence Check
After=${docker_unit}

[Service]
Type=oneshot
WorkingDirectory=${work_dir}
ExecStart=${setup_sh} converge-tick ${stack_dir}
EOF
    write_file_atomically "${unit_dir}/${CONVERGE_TIMER_UNIT}" 0644 <<EOF || die "Failed to write ${CONVERGE_TIMER_UNIT}."
[Unit]
Description=LanCache-NG Convergence Timer

[Timer]
OnBootSec=${boot_minutes}min
OnUnitActiveSec=${converge_minutes}min
Unit=${CONVERGE_SERVICE_UNIT}

[Install]
WantedBy=${timer_target}
EOF
    # What: daily host-side update runs the on-disk setup.sh
    # Why: no container gets Docker socket write access
    # From: Issue #819
    write_file_atomically "${unit_dir}/${AUTO_UPDATE_SERVICE_UNIT}" 0644 <<EOF || die "Failed to write ${AUTO_UPDATE_SERVICE_UNIT}."
[Unit]
Description=LanCache-NG Scheduled Automatic Update
After=${docker_unit}
Requires=${docker_unit}

[Service]
Type=oneshot
WorkingDirectory=${work_dir}
ExecStart=${setup_sh} auto-update ${stack_dir}
EOF
    # What: calendar with a spread; missed runs caught up
    # Why: installs must not all hit GHCR at the same minute
    # From: Issue #819
    write_file_atomically "${unit_dir}/${AUTO_UPDATE_TIMER_UNIT}" 0644 <<EOF || die "Failed to write ${AUTO_UPDATE_TIMER_UNIT}."
[Unit]
Description=LanCache-NG Scheduled Automatic Update Timer

[Timer]
OnCalendar=${update_calendar}
RandomizedDelaySec=${update_spread}
Persistent=true
Unit=${AUTO_UPDATE_SERVICE_UNIT}

[Install]
WantedBy=${timer_target}
EOF
    systemctl daemon-reload || die "systemctl daemon-reload failed (exit $?)."
}

# What: the tracked files of a checkout that differ
# Why: untracked ca/ must not count; a read error stops
# From: Issue #1683 | PR #1858
git_tracked_changes() {
    git -C "$1" status --porcelain --untracked-files=no -- . "${@:2}" \
        || die "Failed to read the git status of $1 (exit $?)."
}

# What: dies when git refuses to work in checkout $1
# Why: git refuses a checkout that another user owns
# From: Issue #1683 | PR #2017
require_usable_checkout() {
    local out
    [[ -e "$1/.git" ]] || return 0
    [[ "${COMMAND_CHANGES_HOST}" != 1 ]] || install_missing_tools git
    out=$(git -C "$1" rev-parse --git-dir 2>&1) \
        || die "git refuses the checkout $1: ${out}"$'\n'"Run setup.sh as the owner of that directory (with sudo), or give the directory to root. Nothing was changed."
}

# What: dies when a checkout has local changes
# Why: a move of the checkout would lose them
# From: Issue #1683 | PR #2017
require_clean_repo() {
    local repo_dir="$1" changes
    changes=$(git_tracked_changes "${repo_dir}") || exit $?
    [[ -z "${changes}" ]] \
        || die "Existing repository at ${repo_dir} has local changes. Clean it first or remove ${repo_dir}, then rerun setup.sh."
}

# What: UNPUSHED_COMMIT = first commit no remote holds
# Why: only this .git holds it; a removal would lose it
# From: Issue #1683 | PR #2017
unpushed_commit() {
    local repo="$1"
    shift
    UNPUSHED_COMMIT=$(git -C "${repo}" rev-list --max-count=1 "$@" --not --remotes) \
        || die "Failed to list the local commits of ${repo} (exit $?)."
}

# What: dies when channel $4 has images commit $2 lacks
# Why: code and images must fit before anything is changed
# From: Issue #1683 | PR #2017
require_images_fit() {
    local repo="$1" commit="$2" name="$3" channel="$4" branch
    branch=$(lancache_channel_code_ref "${channel}" "") || exit $?
    pin_channel_stack "${repo}" "${branch}"
    [[ -z "${LANCACHE_CHANNEL_PINS:-}" ]] \
        || channel_images_commit "${repo}" "${commit}" "${name}" > /dev/null
}

# What: runs a test $2..: 0 yes, 1 no, anything else dies
# Why: a tool error must not read as a plain "no"
# From: Issue #1683
yes_no_or_die() {
    local _yn_what="$1" _yn_rc=0
    shift
    "$@" || _yn_rc=$?
    [[ "${_yn_rc}" -le 1 ]] || die "Cannot check ${_yn_what} (exit ${_yn_rc})."
    return "${_yn_rc}"
}

# What: true if the repo $1 has the ref $2; stops on error
# Why: git ends with 1 only for a missing ref
# From: Issue #1683
git_ref_exists() {
    yes_no_or_die "$2 in $1" git -C "$1" rev-parse --verify --quiet "$2" > /dev/null
}

# What: a clean checkout on a branch, a tag or a commit
# Why: a stale local branch would run older code
# From: Issue #1683 | PR #1858
sync_repo_to_code_ref() {
    local repo_dir="$1" ref="$2" channel="${3:-}" commit="${4:-}"

    require_clean_repo "${repo_dir}"
    pin_channel_stack "${repo_dir}" "${ref}"
    [[ -n "${commit}" ]] || commit=$(channel_ref_commit "${repo_dir}" "${ref}") || exit $?
    [[ -z "${channel}" ]] || require_images_fit "${repo_dir}" "${commit}" "${ref}" "${channel}"
    if git_ref_exists "${repo_dir}" "${ORIGIN_BRANCHES}/${ref}"; then
        # What: a reset drops no commit only .git holds
        # Why: after checkout -B only the reflog has them
        # From: Issue #1683
        if git_ref_exists "${repo_dir}" "refs/heads/${ref}"; then
            unpushed_commit "${repo_dir}" "refs/heads/${ref}" "^${commit}"
            [[ -z "${UNPUSHED_COMMIT}" ]] \
                || die "Existing repository at ${repo_dir} has local commits on ${ref} that the target does not contain (first: ${UNPUSHED_COMMIT}). Push or move them first, then rerun setup.sh."
        fi
        git -C "${repo_dir}" checkout -B "${ref}" "${commit}" \
            || die "Failed to set ${ref} of ${repo_dir} to ${commit}."
    else
        git -C "${repo_dir}" checkout --detach "${commit}" \
            || die "Failed to detach ${repo_dir} at ${ref} (${commit})."
    fi
}

# What: fetches origin; prints the commit of a code ref
# Why: a move and its "already there" check read one commit
# From: Issue #1683
channel_ref_commit() {
    local repo_dir="$1" ref="$2" name
    git -C "${repo_dir}" fetch --prune --tags origin \
        || die "Failed to refresh repository metadata for ${repo_dir}."
    # What: a channel branch: the commit of its images
    # Why: its tip may hold code no promoted image has
    # From: Issue #1683 | PR #2020
    if channel_follows_images "${ref}"; then
        channel_stack_commit "${repo_dir}" "${ref}"
        return
    fi
    # What: origin's branch first, then a tag or a commit id
    # Why: a local branch of that name may be older
    # From: Issue #1683
    for name in "${ORIGIN_BRANCHES}/${ref}" "${ref}"; do
        git_ref_exists "${repo_dir}" "${name}^{commit}" || continue
        commit_of_ref "${repo_dir}" "${name}"
        return 0
    done
    # What: a commit no branch or tag holds is fetched by id
    # Why: LANCACHE_SETUP_GIT_REF may name such a commit
    # From: Issue #1683
    git -C "${repo_dir}" fetch --quiet origin "${ref}" \
        && git -C "${repo_dir}" rev-parse --verify --quiet "FETCH_HEAD^{commit}" && return 0
    die "Branch, tag or commit '${ref}' is not on origin of ${repo_dir}; check LANCACHE_IMAGE_TAG or LANCACHE_SETUP_GIT_REF."
}

# What: the real path of dir $1, links resolved
# Why: BusyBox lacks realpath -m before the requirements
# From: Issue #1683 | PR #2017
physical_dir() {
    { cd -- "$1" && pwd -P; } || die "Cannot resolve the directory $1 (exit $?)."
}

# What: repo root two levels above a deploy/prod dir
# Why: compose mounts repo files through ../../
# From: Issue #1683 | PR #1858
deploy_prod_repo_root() {
    local install_dir="$1"
    realpath -m "${install_dir}/../.."
}

# What: the checkout whose old files an update takes over
# Why: after a switch they lie in the dir it came from
# From: Issue #1683 | PR #2020
legacy_repo_root() {
    local root switched_root
    root=$(deploy_prod_repo_root "$1") || exit $?
    if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]]; then
        switched_root=$(realpath -m "${LANCACHE_UPDATE_REPO:-}") || exit $?
        if [[ "${root}" = "${switched_root}" ]]; then
            root="${LANCACHE_UPDATE_SWITCHED_FROM}"
        fi
    fi
    printf '%s\n' "${root}"
}

# What: existing repo paths compose reaches via ../../
# Why: rollback restores them; a hand list misses mounts
# From: Issue #1683 | PR #1858
deploy_prod_repo_input_paths() {
    local install_dir="$1" repo_root rels rel value
    local -a composes
    install_dir_is prod "${install_dir}" || return 0
    repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
    composes=("${install_dir}"/docker-compose*.y*ml)
    [[ -e "${composes[0]}" ]] || return 0
    rels=$(awk '!/^[[:space:]]*#/ {
            while (match($0, /\.\.\/\.\.\/[^:" ]+/)) { print substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH) }
        }' "${composes[@]}") || die "Failed to read the compose files of ${install_dir} (exit $?)."
    rels=$(sort -u <<< "${rels}") || exit $?
    while IFS= read -r rel; do
        # What: ${SOT_<KEY>} in a path becomes its value
        # Why: a literal name would drop the path silently
        # From: Issue #1683 | PR #2043
        while [[ "${rel}" =~ \$\{SOT_([A-Z0-9_]+)\} ]]; do
            value=$(prod_env_default "${BASH_REMATCH[1]}") || exit $?
            rel="${rel/"${BASH_REMATCH[0]}"/"${value}"}"
        done
        [[ -n "${rel}" && -e "${repo_root}/${rel#../../}" ]] && printf '%s\n' "${repo_root}/${rel#../../}"
    done <<< "${rels}"
    # What: success even when the last test is false
    # Why: a false && test would become its return value
    # From: Issue #1683 | PR #1858
    true
}

# What: true if a file holds every SOT PSL marker.
# Why: an error page or a cut download must never land.
# From: Issue #1683 | PR #1984
psl_file_is_valid() {
    local file="$1" markers marker
    local -a list=()
    [[ -s "${file}" ]] || return 1
    markers=$(prod_env_default NGINX_PSL_MARKERS) || exit $?
    IFS=, read -ra list <<< "${markers}" || return $?
    for marker in "${list[@]}"; do
        grep -qF -- "${marker}" "${file}" || return 1
    done
}

# What: the dir that holds the PSL backups
# Why: a restore must find what the backup wrote
# From: Issue #1683 | PR #1984
psl_backup_dir() {
    local sub
    sub=$(prod_env_default NGINX_PSL_BACKUP_SUBDIR) || exit $?
    printf '%s/%s\n' "${BACKUP_ROOT}" "${sub}"
}

# What: the PSL backups of dir $1, newest first
# Why: restore must try the newest list first
# From: Issue #1683 | PR #1984
psl_backup_list() {
    local dir="$1" f
    for f in "${dir}"/*.gz; do
        if [[ -f "${f}" ]]; then
            ls -1t -- "${dir}"/*.gz || exit $?
        fi
        break
    done
}

# What: gzip copy of a PSL, named by its sha256; keep N.
# Why: a bad new list can go back to a kept old one.
# From: Issue #1683 | PR #1984
psl_backup() {
    local file="$1" name dir keep sum gz n=0 f list
    name=$(prod_env_default NGINX_PSL_FILE) || exit $?
    keep=$(prod_env_default NGINX_PSL_BACKUP_KEEP) || exit $?
    dir=$(psl_backup_dir) || exit $?
    mkdir -p "${dir}" || die "Failed to create the PSL backup dir ${dir} (exit $?)."
    sum=$(sha256sum "${file}") || die "Failed to hash ${file} (exit $?)."
    gz="${dir}/${name%.*}-${sum%% *}.${name##*.}.gz"
    if [[ ! -s "${gz}" ]]; then
        write_file_atomically "${gz}" 0644 -- gzip -c "${file}" \
            || die "Failed to back up ${file} to ${gz} (exit $?)."
    fi
    touch "${gz}" || die "Failed to mark ${gz} as newest backup (exit $?)."
    list=$(psl_backup_list "${dir}") || die "Failed to list the PSL backups in ${dir} (exit $?)."
    while IFS= read -r f; do
        [[ -n "${f}" ]] || continue
        n=$((n + 1))
        [[ "${n}" -le "${keep}" ]] || rm -f -- "${f}" || die "Failed to remove the old PSL backup ${f} (exit $?)."
    done <<< "${list}"
    print_ok "Old Public Suffix List backed up to ${gz}"
}

# What: put the newest valid PSL backup in place.
# Why: no list at all would stop the stack from starting.
# From: Issue #1683 | PR #1984
psl_restore_backup() {
    local dest="$1" tmp="$2" dir f list
    dir=$(psl_backup_dir) || exit $?
    list=$(psl_backup_list "${dir}") || die "Failed to list the PSL backups in ${dir} (exit $?)."
    while IFS= read -r f; do
        [[ -n "${f}" ]] || continue
        gzip -dc "${f}" > "${tmp}" || continue
        psl_file_is_valid "${tmp}" || continue
        write_file_atomically "${dest}" 0644 < "${tmp}" || die "Failed to restore ${f} to ${dest} (exit $?)."
        print_warn "Public Suffix List restored from backup ${f}"
        return 0
    done <<< "${list}"
    return 1
}

# What: path of the PSL below the root of a checkout
# Why: load and removal of old code mean the same file
# From: Issue #1683
psl_repo_path() {
    local name rel
    name=$(prod_env_default NGINX_PSL_FILE) || exit $?
    rel=$(prod_env_default NGINX_PSL_REPO_DIR) || exit $?
    printf '%s/%s\n' "${rel}" "${name}"
}

# What: load the PSL into the checkout; old list stays.
# Why: the ui renders the nginx config only with this list
# From: Issue #1683 | PR #1984
ensure_public_suffix_list() {
    local repo_root="$1" url dest tmp
    url=$(prod_env_default NGINX_PSL_URL) || exit $?
    dest=$(psl_repo_path) || exit $?
    dest="${repo_root}/${dest}"
    print_step "Loading the Public Suffix List"
    install_missing_tools curl
    work_path tmp
    if curl "${CURL_LIMITS[@]}" -fsSL --retry 3 -o "${tmp}" "${url}" && psl_file_is_valid "${tmp}"; then
        if [[ -f "${dest}" ]] && cmp -s "${tmp}" "${dest}"; then
            print_ok "Public Suffix List is current"
            return 0
        fi
        if psl_file_is_valid "${dest}"; then
            psl_backup "${dest}"
        fi
        write_file_atomically "${dest}" 0644 < "${tmp}" \
            || die "Failed to put the Public Suffix List in ${dest} (exit $?)."
        print_ok "Public Suffix List updated from ${url}"
        return 0
    fi
    if psl_file_is_valid "${dest}"; then
        print_warn "No valid Public Suffix List from ${url}; the current list stays."
        return 0
    fi
    ! psl_restore_backup "${dest}" "${tmp}" || return 0
    die "No valid Public Suffix List: the download from ${url} failed and no backup exists. Check network access and run setup.sh again."
}

# What: a PHC hash in its .env form, base64url
# Why: the .env bars "$", which every PHC has
# From: Issue #1683 | PR #2020
phc_env_form() {
    printf '%s' "$1" | base64 -w 0 | tr '+/' '-_' | tr -d '='
}

# What: stores the Argon2id hash of an Admin UI password
# Why: only the hash is kept; a hash cannot be read back
# From: Issue #1683 | PR #1912
set_ui_password_hash() {
    local env_file="$1" password="$2" salt args phc hash
    local -a argon_args=()
    # What: the argon2 tool takes at most 127 bytes
    # Why: a clear text before any step, not its error
    # From: Issue #1683 | PR #2020
    [[ "${#password}" -le 127 ]] \
        || die "The Admin UI password is longer than 127 characters; choose a shorter one."
    # What: no new hash behind one that .env.local sets
    # Why: the shown password would not be the valid one
    # From: Issue #1683
    die_if_env_local_sets UI_AUTH_PASSWORD_HASH "${env_file}"
    install_missing_tools argon2
    args=$(prod_env_default SETUP_ARGON2_ARGS) || exit $?
    read -ra argon_args <<< "${args}" || return $?
    salt=$(secret_generator_output UI_AUTH_PASSWORD_HASH hex32) || exit $?
    phc=$(printf '%s' "${password}" | argon2 "${salt:0:32}" -id -e "${argon_args[@]}") \
        || die "Failed to hash the Admin UI password (exit $?); ${env_file} holds no password hash."
    hash=$(phc_env_form "${phc}") || die "Failed to encode the Admin UI password hash (exit $?)."
    set_env_key UI_AUTH_PASSWORD_HASH "${hash}" "${env_file}"
}

# What: hash a plaintext UI password, or make one per user
# Why: no plaintext password is ever written (AG-SEC-003)
# From: Issue #1683 | PR #1912
ensure_ui_password_hash() {
    local env_file="$1" password user missing=0
    if env_key_has_usable_secret UI_AUTH_PASSWORD "${env_file}"; then
        password=$(get_env_var UI_AUTH_PASSWORD "${env_file}") || exit $?
        set_ui_password_hash "${env_file}" "${password}" || exit $?
        remove_env_key UI_AUTH_PASSWORD "${env_file}" || exit $?
        print_ok "Admin UI password stored as an Argon2id hash; the plaintext value was removed"
        return 0
    fi
    # What: drops an empty or placeholder plaintext key
    # Why: only the hash is kept; the key must not linger
    # From: Issue #1683 | PR #1912
    remove_env_key UI_AUTH_PASSWORD "${env_file}" || exit $?
    ui_password_missing "${env_file}" || missing=$?
    [[ "${missing}" != 2 ]] \
        || print_ok "Admin UI sign-in stays off (ALLOW_INSECURE_UI in ${env_file})"
    [[ "${missing}" = 0 ]] || return 0
    user=$(get_env_var UI_AUTH_USER "${env_file}") || exit $?
    password=$(generate_managed_secret UI_AUTH_PASSWORD ui) || exit $?
    set_ui_password_hash "${env_file}" "${password}" || exit $?
    print_ok "Generated missing Admin UI password because UI_AUTH_USER is set"
    print_new_ui_password "${user}" "${password}" "${env_file}"
}

# What: 0 = UI user of .env $1 has no hash, 2 = open UI
# Why: the UI does not start without a password hash
# From: Issue #1683 | PR #1912
ui_password_missing() {
    local user hash open
    user=$(get_env_var UI_AUTH_USER "$1") || exit $?
    hash=$(get_env_var UI_AUTH_PASSWORD_HASH "$1") || exit $?
    [[ -n "${user}" ]] || return 1
    secret_value_is_placeholder "${hash}" || return 1
    # What: an Admin UI set to open access stays open
    # Why: the .env holds that choice; a missing key is none
    # From: Issue #1683 | PR #2020
    [[ -z "${hash}" ]] || return 0
    open=$(get_env_var ALLOW_INSECURE_UI "$1") || exit $?
    open=$(bool_word ALLOW_INSECURE_UI "${open}") || exit $?
    [[ "${open}" != 1 ]] || return 2
}

# What: shows the new password $2 of Admin UI user $1 once
# Why: .env $3 holds only the hash; it cannot be read back
# From: Issue #1683
print_new_ui_password() {
    printf "\n"
    print_ok "Credentials:"
    printf '    User:     %s%s%s\n' "${BOLD}" "$1" "${RESET}"
    printf '    Password: %s%s%s\n' "${BOLD}" "$2" "${RESET}"
    print_warn "Note the password now; only its hash is stored in $3"
    printf "\n"
}

# What: default of a key, read from the SOT runtime.defaults
# Why: a copied default would go stale when the SOT changes
# From: Issue #1683 | PR #1912
prod_env_default() {
    local list
    list=$(runtime_defaults_list) || exit $?
    runtime_default_in "${list}" "$1"
}

# What: a key's .env value, else its SOT default
# Why: .env leaves out every value equal to the default
# From: Issue #1683 | PR #1912
env_or_sot_default() {
    local value
    value=$(get_env_var "$1" "$2") || exit $?
    [[ -n "${value}" ]] || value=$(prod_env_default "$1") || exit $?
    printf '%s\n' "${value}"
}

# What: a key's value from the shell env, else an env file
# Why: an exported value wins over the stored one
# From: Issue #1683 | PR #2017
shell_or_env_value() {
    local key="$1" env_file="${2:-}" value="${!1:-}"
    if [[ -z "${value}" && -n "${env_file}" && -f "${env_file}" ]]; then
        value=$(get_env_var "${key}" "${env_file}") || exit $?
    fi
    printf '%s\n' "${value}"
}

# What: sets DEFAULT_INSTALL_DIR from the SOT, once
# Why: LANCACHE_STATE_DIR owns the checkout dir.
# From: Issue #1683 | PR #1912
ensure_default_install_dir() {
    [[ -n "${DEFAULT_INSTALL_DIR:-}" ]] && return 0
    DEFAULT_INSTALL_DIR=$(prod_env_default LANCACHE_STATE_DIR) || exit $?
}

# What: the SOT runtime.defaults rows, @KEY@ resolved.
# Why: a value naming another entry has one owner.
# From: Issue #1683 | PR #1912
runtime_defaults_list() {
    local rows
    # What: rows parsed once per loaded SOT text
    # Why: a parse costs ~20 ms; a run asks dozens of times
    # From: Issue #1683 | PR #2017
    if [[ -n "${RUNTIME_DEFAULTS_ROWS:-}" ]]; then
        printf '%s\n' "${RUNTIME_DEFAULTS_ROWS}"
        return 0
    fi
    rows=$(lancache_sot_list defaults runtime) || exit $?
    runtime_defaults_expand <<< "${rows}"
}

# What: KEY=value rows on stdin, @KEY@ resolved.
# Why: a value can name another key, which owns that part
# From: Issue #1683 | PR #1912
runtime_defaults_expand() {
    awk '
        function ex(k, d,   v, n, s, l) {
            if (k in done) return val[k]
            if (d > 16) { print "runtime.defaults: @" k "@ refers to itself" > "/dev/stderr"; bad = 1; return "" }
            v = raw[k]
            while (match(v, /@[A-Za-z0-9_]+@/)) {
                s = RSTART; l = RLENGTH; n = substr(v, s + 1, l - 2)
                if (!(n in raw)) { print "runtime.defaults: " k " names @" n "@, which is no entry" > "/dev/stderr"; bad = 1; return v }
                v = substr(v, 1, s - 1) ex(n, d + 1) substr(v, s + l)
            }
            done[k] = 1; val[k] = v
            return v
        }
        NF { i = index($0, "="); k = substr($0, 1, i - 1); raw[k] = substr($0, i + 1); ord[++c] = k }
        END {
            for (j = 1; j <= c; j++) print ord[j] "=" ex(ord[j], 0)
            exit bad
        }' || die "The SOT runtime.defaults holds an unresolved @KEY@ reference."
}

# What: one key's value in a runtime.defaults row list
# Why: a fresh SOT parse per key would cost ~20 ms each
# From: Issue #1683 | PR #1912
runtime_default_in() {
    row_value "$2" = "$1" \
        || die "The SOT runtime.defaults holds no default for $2."
}

# What: compose env rows: SOT_<KEY> and each state dir
# Why: compose cannot read build-manifest.yml itself
# From: Issue #1683 | PR #1912
sot_compose_env() {
    local env_file="${1:-}" state="${2:-}" keys key value list dir
    local -a words=()
    keys=$(lancache_sot_value compose_keys runtime) || exit $?
    list=$(runtime_defaults_list) || exit $?
    # What: key lists split by read -a, no glob
    # Why: an unquoted loop word would expand * or ?
    # From: Issue #1683 | PR #1858
    list_items_into words "${keys}"
    for key in "${words[@]}"; do
        value=$(runtime_default_in "${list}" "${key}") || exit $?
        printf 'SOT_%s=%s\n' "${key}" "${value}"
    done
    # What: the first host machine-id file that exists.
    # Why: a missing bind source would become a directory.
    # From: Issue #871
    value=$(runtime_default_in "${list}" HOST_MACHINE_ID_SOURCES) || exit $?
    list_items_into words "${value}"
    for dir in "${words[@]}" ""; do
        [[ -z "${dir}" || -f "${dir}" || -c "${dir}" ]] && break
    done
    [[ -n "${dir}" ]] || die "No file of the SOT HOST_MACHINE_ID_SOURCES exists: ${value}."
    printf 'SOT_HOST_MACHINE_ID_SOURCE=%s\n' "${dir}"
    keys=$(prod_state_keys) || exit $?
    list_items_into words "${keys}"
    for key in "${words[@]}"; do
        dir=$(prod_state_dir_for_key "${key}" "${env_file}" "${state}") || exit $?
        printf '%s=%s\n' "${key}" "${dir}"
    done
}

# What: "svc KEY [TARGET]": legacy config/prod keys
# Why: .env is the one owner of these values
# From: Issue #1683 | PR #1858
config_prod_moved_keys() {
    printf '%s\n' 'dns-standard PROXY_IP IP_HTTP' 'dns-ssl PROXY_IP IP_HTTPS' 'watchdog SSL_ENABLED' \
        'proxy CACHE_MAX_SIZE' 'proxy CACHE_MEM_MB' 'proxy CACHE_SLICE_SIZE' 'proxy CACHE_VALID_HIT' \
        'proxy CACHE_VALID_ANY' 'proxy CACHE_INACTIVE' 'proxy NGINX_UPSTREAM_RESOLVER' \
        'proxy PROXY_SECURITY_MODE' 'proxy PROXY_ALLOWED_CLIENT_CIDRS' 'dhcp DHCP_SUBNET' \
        'dhcp DHCP_RANGE_START' 'dhcp DHCP_RANGE_END' 'dhcp DHCP_GATEWAY' 'dhcp-proxy DHCP_SUBNET_START' \
        'dhcp-proxy DHCP_DNS_PRIMARY' 'dhcp-proxy DHCP_DNS_SECONDARY' 'dhcp-proxy UPSTREAM_DHCP_IP' \
        'dhcp-proxy DHCP_RELAY_LOCAL_ADDR' 'dhcp-proxy DHCP_PROXY_INTERFACE' 'dhcp-proxy DHCP_PROXY_ROUTER' \
        'dhcp-proxy DHCP_NTP_SERVERS' 'dhcp-proxy DHCP_PROXY_DOMAIN' 'dhcp-proxy DHCP_PROXY_BOOT_FILENAME' \
        'dhcp-proxy DHCP_PROXY_BOOT_SERVER' \
        'dhcp-proxy DHCP_PROXY_PXE_BOOT_SERVER' 'dhcp-proxy DHCP_PROXY_PXE_BOOT_FILENAME_BIOS' \
        'dhcp-proxy DHCP_PROXY_PXE_BOOT_FILENAME_UEFI' \
        'watchdog CACHE_VALID_DAYS' 'ntp NTP_UPSTREAM_SERVERS' 'ntp NTP_ALLOWED_CLIENT_CIDRS' \
        'cachehamster CACHEHAMSTER_URLS' 'proxy CACHE_MIN_FREE' 'dns-standard LOG_QUERIES' \
        'dns-standard ROOT_ZONE_MIRROR' 'dhcp DHCP_DOMAIN' 'dhcp DHCP_NTP_SERVERS' 'dhcp DHCP_DDNS_ENABLED'
}

# What: moves those keys from <svc>.local.env to the .env
# Why: compose environment would shadow them silently
# From: Issue #1683 | PR #1858
adopt_moved_config_prod_keys() {
    local install_dir="$1" env_file="$2" step="$3" repo_root rows svc key target local_env value current
    install_dir_is prod "${install_dir}" || return 0
    repo_root=$(legacy_repo_root "${install_dir}") \
        || die "Cannot resolve the repository root of ${install_dir} (exit $?)."
    rows=$(config_prod_moved_keys) || exit $?
    # What: copy: in the update; drop: after a healthy start
    # Why: a failed update must never lose an operator value
    # From: Issue #1683 | PR #1858
    while read -r svc key target; do
        local_env="${repo_root}/config/prod/${svc}.local.env"
        env_raw_assignments "${key}" "${local_env}" exists only || continue
        if [[ "${step}" = drop ]]; then
            remove_env_key "${key}" "${local_env}" || exit $?
            print_ok "Moved ${key} from ${local_env##*/} into ${env_file##*/}${target:+ as ${target}}"
            continue
        fi
        value=$(get_env_var "${key}" "${local_env}" last only) \
            || die "Cannot read ${key} from ${local_env} (exit $?)."
        if [[ -z "${target}" ]]; then
            adopt_old_env_value "${key}" "${value}" "${env_file}" "${local_env}" "Change or remove that line" || exit $?
            continue
        fi
        current=$(get_env_var "${target}" "${env_file}") \
            || die "Cannot read ${target} from ${env_file} (exit $?)."
        [[ "${value}" == "${current}" ]] \
            || die "${key}=${value} in ${local_env} differs from ${target}=${current} in ${env_file}; both must be the same address. Set ${target}, remove ${key} from ${local_env}, then rerun setup.sh update."
    done <<< "${rows}"
    [[ "${step}" = drop ]] || return 0
    # What: an emptied legacy <svc>.local.env is deleted
    # Why: AG-SETUP-001: config/prod files must be deleted
    # From: Issue #1683 | PR #1858
    local dir="${repo_root}/config/prod" file left joined
    [[ -d "${dir}" ]] || return 0
    for file in "${dir}"/*.local.env; do
        [[ -f "${file}" ]] || continue
        left=$(env_file_keys "${file}") || exit $?
        if [[ -n "${left}" ]]; then
            joined=$(lines_joined ', ' "${left}") || exit $?
            print_warn "Kept ${file##*/}: it still sets ${joined}, which no container reads. Move them into ${env_file##*/} or delete the file."
            continue
        fi
        # What: the file goes with its lock file
        # Why: only setup.sh writes config/prod; dir can go
        # From: Issue #1683 | PR #2020
        rm -f -- "${file}" "${file}.lock" || die "Failed to delete ${file} (exit $?)."
        print_ok "Deleted the emptied legacy file ${file##*/}"
    done
    remove_empty_dirs_up "${dir%/*}" "${dir##*/}"
}

# What: ends the use of old settings that .env now holds
# Why: a rollback restores .env alone and needs them again
# From: Issue #1683
retire_old_settings() {
    merge_retired_ui_settings "$1" "$2" retire || exit $?
    adopt_moved_config_prod_keys "$1" "$2" drop
}

# What: the config/prod templates with local edits
# Why: the move of edits and the update check read one list
# From: Issue #1683
config_prod_edited_files() {
    local repo_root="$1"
    [[ -e "${repo_root}/.git" ]] || return 0
    git -C "${repo_root}" diff --name-only HEAD -- 'config/prod/*.env' \
        || die "Failed to list edited config/prod files in ${repo_root} (exit $?)."
}

# What: template edits move into <x>.local.env, newest wins
# Why: edits survive (AG-OP-009); checkout stays syncable
# From: Issue #1683 | PR #1858
adopt_config_prod_edits() {
    local repo_root="$1" rel template local_env key raw head_raw head list in_head keys
    local -a changed
    list=$(config_prod_edited_files "${repo_root}") || exit $?
    mapfile -t changed <<< "${list}" || exit $?
    for rel in "${changed[@]}"; do
        [[ -n "${rel}" && "${rel}" != *.local.env ]] || continue
        template="${repo_root}/${rel}"
        local_env="${template%.env}.local.env"
        in_head=$(git -C "${repo_root}" ls-tree --name-only HEAD -- "${rel}") \
            || die "Failed to look up ${rel} in HEAD of ${repo_root} (exit $?)."
        if [[ -z "${in_head}" ]]; then
            print_warn "Leaving ${rel} unchanged: it is not part of the checkout"
            continue
        fi
        head=$(git -C "${repo_root}" show "HEAD:${rel}") \
            || die "Failed to read HEAD:${rel} in ${repo_root} (exit $?)."
        if [[ ! -e "${template}" ]]; then
            print_warn "Restoring ${rel}, which was deleted locally"
        else
            keys=$(env_file_keys "${template}") || exit $?
            while IFS= read -r key; do
                [[ -n "${key}" ]] || continue
                raw=$(env_raw_assignments "${key}" "${template}" last) \
                    || die "Cannot read ${key} from ${template} (exit $?)."
                head_raw=$(env_raw_assignments "${key}" /dev/stdin last <<< "${head}") \
                    || die "Cannot read ${key} from HEAD:${rel} (exit $?)."
                if [[ "${raw}" != "${head_raw}" ]] || ! env_raw_assignments "${key}" /dev/stdin exists only <<< "${head}"; then
                    set_env_assignment "${key}" "${raw}" "${local_env}" || exit $?
                fi
            done <<< "${keys}"
        fi
        git -C "${repo_root}" checkout HEAD -- "${rel}" \
            || die "Failed to restore ${rel} after moving its edits to ${local_env##*/}."
        print_ok "Moved local edits of ${rel} into ${local_env##*/}"
    done
}

# What: writes stdin via a same-dir temp file and a rename
# Why: a torn write or a stray temp file must never remain
# From: Issue #1683 | PR #1858
write_file_atomically() (
    target="$1"
    shift
    mode=""
    if [[ $# -gt 0 && "$1" != "--" ]]; then
        mode="$1"
        shift
    fi
    [[ "${1:-}" != "--" ]] || shift
    dir=$(dirname "${target}") || exit $?
    work_path tmp "${dir}/.${target##*/}.tmp.XXXXXX"
    # What: mode $2, if given, is set on the file
    # Why: files that others read name their own mode
    # From: Issue #1683 | PR #2017
    if [[ -n "${mode}" ]]; then
        chmod "${mode}" "${tmp}" || die "Failed to set mode ${mode} on ${tmp} (exit $?)."
    # What: an existing file keeps its owner and mode
    # Why: env files hold tokens and may be locked to 0600
    # From: Issue #1683 | PR #1858
    elif [[ -f "${target}" ]]; then
        chown --reference="${target}" "${tmp}" || die "Failed to preserve the owner of ${target} (exit $?)."
        chmod --reference="${target}" "${tmp}" || die "Failed to preserve the mode of ${target} (exit $?)."
    else
        chmod 0600 "${tmp}" || die "Failed to restrict ${tmp} (exit $?)."
    fi
    # What: a command after "--" writes the content
    # Why: if it fails the target stays as it was
    # From: Issue #1683 | PR #2017
    if [[ $# -gt 0 ]]; then
        "$@" > "${tmp}" || die "Failed to produce the content of ${target} (exit $?); it was not changed."
    else
        cat > "${tmp}" || die "Failed to write the temporary file for ${target} (exit $?)."
    fi
    mv -- "${tmp}" "${target}" || die "Failed to replace ${target} (exit $?)."
)

# What: replaces every literal copy of a string in a file
# Why: sed reads a path as regex; #, & or \ break it
# From: Issue #1683 | PR #1858
replace_literal_in_file() {
    local file="$1" text
    [[ -n "$2" ]] || die "Refusing to replace an empty string in ${file}."
    # What: the new text is complete before it is written
    # Why: a failed awk must leave the file as it was
    # From: Issue #1683 | PR #2017
    text=$(OLD_TEXT="$2" NEW_TEXT="$3" awk '{
        old = ENVIRON["OLD_TEXT"]; new = ENVIRON["NEW_TEXT"]; out = ""
        while ((i = index($0, old)) > 0) { out = out substr($0, 1, i - 1) new; $0 = substr($0, i + length(old)) }
        print out $0
    }' "${file}" && printf x) || die "Failed to rewrite ${file} (exit $?); it was not changed."
    printf '%s' "${text%x}" | write_file_atomically "${file}" \
        || die "Failed to write ${file} (exit $?)."
}

# What: dies unless env file $2 has a value for key $1
# Why: $3 says what the empty key means for the caller
# From: Issue #1683
require_env_value() {
    local value
    value=$(get_env_var "$1" "$2") || exit $?
    [[ -n "${value}" ]] || die "$1 is missing or empty in $2. $3"
}

# What: dies unless $1 is an IPv4; $2 names the value
# Why: A records, dnsmasq and NTP options take IPv4 only
# From: Issue #1683 | PR #2020
require_lan_ip() {
    is_valid_ipv4 "$1" || die "${2:-IP_HTTP} is not a valid IPv4 address: $1"
}

# What: two valid, distinct IPv4s; $3 $4 name them
# Why: http and https DNS bind apart (AG-SETUP-001)
# From: Issue #1683 | PR #2017
require_separate_lan_ips() {
    local first="${3:-IP_HTTP}" second="${4:-IP_HTTPS}"
    require_lan_ip "$1" "${first}"
    require_lan_ip "$2" "${second}"
    [[ "$1" != "$2" ]] || die "${first} and ${second} must be different."
}

# What: checks and picks the https bind of a secondary
# Why: http and https DNS cannot share one address
# From: Issue #1683 | PR #2017
secondary_https_bind() {
    local -n _hb_ref="$1"
    local http_bind="$2" own="$4" stack="${PROD_STACK_DIR}" role
    require_separate_lan_ips "${http_bind}" "${_hb_ref}" "the http bind IP" "the https bind IP"
    role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    stack_binds_into "$3" "${stack}" "" "DNS_REPLICATION_ROLE=${role}" "DNS_SECONDARY_NAME=$5" \
        "IP_HTTP=${http_bind}" "LISTEN_IP=${http_bind}" "LISTEN_IP_HTTPS=${_hb_ref}" || exit $?
    choose_bind_ip "$1" "$3" "${own}" "re-run with --listen-ip-https <ip> or free the ports." 1
    require_separate_lan_ips "${http_bind}" "${_hb_ref}" "the http bind IP" "the https bind IP"
    print_ok "Secondary https DNS bind IP: ${_hb_ref}"
}

# What: sets a secret only if no usable value exists
# Why: an operator's real secret is never overwritten
# From: Issue #1683 | PR #1858
ensure_secret_env_key() {
    local key="$1" env_file="$2" owner="$3" value current
    current=$(get_env_var "${key}" "${env_file}") || exit $?
    value=$(get_or_generate_secret "${key}" "${env_file}" "${owner}") || exit $?
    [[ "${value}" != "${current}" ]] || return 0
    # What: no new secret behind one that .env.local sets
    # Why: the placeholder there would stay in force
    # From: Issue #1683
    die_if_env_local_sets "${key}" "${env_file}"
    set_env_key "${key}" "${value}" "${env_file}" || exit $?
    print_ok "Generated missing or placeholder secret: ${key}"
}

# What: a size as whole GiB: 50, 50g, 2048m; else rc 1
# Why: callers pick the fallback from the SOT defaults
# From: Issue #1683 | PR #1858
cache_size_gb_from_env() {
    local size="${1,,}" per_gb=1 number
    case "${size}" in
        *m) per_gb=1024 ;;
        *k) per_gb=1048576 ;;
        *) ;;
    esac
    number="${size%[gmk]}"
    is_positive_integer "${number}" || return 1
    (( 10#${number} % per_gb == 0 )) || return 1
    printf '%s\n' "$(( 10#${number} / per_gb ))"
}

# What: dies unless the SOT builds images for this host
# Why: before any change; the tag's own list is read later
# From: Issue #1683 | PR #1858
assert_prebuilt_image_platform_supported() {
    local arch platform built
    local -a platforms=()
    host_arch_and_platform arch platform
    built=$(lancache_sot_value platforms build_matrix) || exit $?
    built="${built#[}"
    built="${built%]}"
    list_items_into platforms "${built}"
    list_has "${platform}" "${platforms[@]}" \
        || die "LanCache-NG builds no images for this host's architecture ${arch} (${platform}); images exist for ${built}. Nothing was changed."
    print_ok "Host architecture ${arch} maps to image platform ${platform}"
}

# What: prints the Buildx version, or why there is none
# Why: its error text tells the operator what is wrong
# From: Issue #1683
docker_buildx_version() {
    docker buildx version 2>&1
}

# What: dies unless docker and its buildx plugin answer
# Why: only buildx can read a manifest in the registry
# From: Issue #1683 | PR #2017
require_docker_buildx() {
    local purpose="$1" out manager rc=0
    local -a packages=()
    command_available docker || die "docker is required to ${purpose}."
    out=$(docker_buildx_version) || rc=$?
    (( rc != 0 )) || return 0
    manager=$(host_package_manager) || exit $?
    docker_buildx_packages_into packages "${manager}"
    die "docker buildx is required to ${purpose} (exit ${rc}: ${out}). Install Docker Buildx${packages[*]:+ (one of these packages: ${packages[*]})}, then rerun setup.sh."
}

# What: this host's arch and OCI platform; else dies
# Why: no image can run on an unknown machine type
# From: Issue #1683 | PR #2017
host_arch_and_platform() {
    local -n _arch_ref="$1" _platform_ref="$2"
    _arch_ref=$(uname -m) || die "uname -m failed (exit $?)."
    _platform_ref=$(host_image_platform "${_arch_ref}") \
        || die "This host's architecture '${_arch_ref}' has no container image platform; LanCache-NG cannot run here."
}

# What: `uname -m` to its OCI platform name (Docker naming)
# Why: the manifest check compares by OCI platform name
# From: Issue #1683 | PR #1858
host_image_platform() {
    case "$1" in
        x86_64|amd64) printf 'linux/amd64\n' ;;
        aarch64|arm64) printf 'linux/arm64\n' ;;
        armv7l|armv7) printf 'linux/arm/v7\n' ;;
        armv6l|armv6) printf 'linux/arm/v6\n' ;;
        i386|i686) printf 'linux/386\n' ;;
        ppc64le|s390x|riscv64) printf 'linux/%s\n' "$1" ;;
        *) return 1 ;;
    esac
}

# What: checks the resolved tag publishes this platform
# Why: a failure would surface only after .env was written
# From: Issue #1683 | PR #1858
assert_resolved_image_tag_platform_supported() {
    local registry="$1" prefix="$2" tag="$3"
    local arch platform image single_platform inspect_text discovered_platforms plat_line plat_found=0 published_platforms

    host_arch_and_platform arch platform

    require_docker_buildx "verify that image tag '${tag}' publishes a ${platform} image before continuing"

    image=$(lancache_image_name "${registry}" "${prefix}" dns "${tag}") || exit $?

    single_platform=$(docker buildx imagetools inspect "${image}" --format '{{if .Image}}{{.Image.OS}}/{{.Image.Architecture}}{{end}}' 2>&1) \
        || die "Failed to inspect ${image} to verify it publishes a ${platform} image (${single_platform}). Check network access and registry reachability, then rerun setup.sh."

    # What: only os/arch counts as the answer
    # Why: older Buildx ignores the format and prints a text
    # From: Issue #1683
    if [[ "${single_platform}" =~ ^[a-z0-9]+/[a-z0-9]+$ && "${single_platform}" != "unknown/unknown" ]]; then
        discovered_platforms="${single_platform}"
    else
        inspect_text=$(docker buildx imagetools inspect "${image}" 2>&1) \
            || die "Failed to inspect ${image} manifest to verify it publishes a ${platform} image (${inspect_text}). Check network access and registry reachability, then rerun setup.sh."
        discovered_platforms=$(printf '%s\n' "${inspect_text}" | awk '$1 == "Platform:" && $2 != "unknown/unknown" { print $2 }' | sort -u) || exit $?
    fi

    [[ -n "${discovered_platforms}" ]] \
        || die "${image} did not expose any usable platform metadata; cannot verify ${platform} support for tag '${tag}'."

    # What: a line equal to the platform or below it counts
    # Why: an early-exit pipe would fail under pipefail
    # From: Issue #1377
    while IFS= read -r plat_line; do
        if [[ "${plat_line}" == "${platform}" || "${plat_line}" == "${platform}"/* ]]; then plat_found=1; fi
    done <<<"${discovered_platforms}"
    [[ "${plat_found}" -eq 1 ]] \
        || {
            published_platforms=$(lines_joined ',' "${discovered_platforms}") || exit $?
            die "Image tag '${tag}' does not publish a ${platform} image for this ${arch} host (published: ${published_platforms}). Choose a tag or channel that publishes ${platform}, then rerun setup.sh."
        }
}

# What: the running init: systemd, openrc or empty
# Why: a systemctl binary alone fails without an init
# From: Issue #1683 | PR #1858
host_service_manager() {
    if command_available systemctl && [[ -d /run/systemd/system ]]; then
        printf 'systemd\n'
    elif command_available rc-service && command_available rc-update && [[ -d /run/openrc ]]; then
        printf 'openrc\n'
    fi
}

# What: the OpenRC service of a unit; empty if none
# Why: one OpenRC loop service does timer plus job
# From: Issue #1683 | PR #1858
openrc_service_for_unit() {
    case "$1" in
        "${STACK_UNIT}") printf '%s\n' "${OPENRC_STACK_SERVICE}" ;;
        "${CONVERGE_TIMER_UNIT}") printf '%s\n' "${OPENRC_CONVERGE_SERVICE}" ;;
        "${AUTO_UPDATE_TIMER_UNIT}") printf '%s\n' "${OPENRC_AUTO_UPDATE_SERVICE}" ;;
        "${DOCKER_UNIT}") printf '%s\n' "${OPENRC_DOCKER_SERVICE}" ;;
        *) ;;
    esac
}

# What: path of the OpenRC init script that stands for $1
# Why: writer, reader and check agree on one place
# From: Issue #1683
openrc_init_file() {
    local name init_dir
    name=$(openrc_service_for_unit "$1") || exit $?
    [[ -n "${name}" ]] || return 0
    init_dir=$(prod_env_default OPENRC_INIT_DIR) || exit $?
    printf '%s/%s\n' "${init_dir}" "${name}"
}

# What: true if the init knows the unit or its service
# Why: timer handling is a no-op without the units
# From: Issue #1683 | PR #1858
host_unit_exists() {
    local unit="$1" manager init_file out rc=0
    manager=$(host_service_manager) || return $?
    case "${manager}" in
        systemd)
            out=$(systemctl list-unit-files --no-legend "${unit}" 2>&1) || rc=$?
            [[ -n "${out}" ]] || return 1
            [[ "${rc}" -eq 0 ]] || die "Failed to look up the systemd unit ${unit} (exit ${rc}): ${out}"
            ;;
        openrc)
            init_file=$(openrc_init_file "${unit}") || exit $?
            [[ -n "${init_file}" && -x "${init_file}" ]]
            ;;
        *) return 1 ;;
    esac
}

# What: OpenRC state of unit $1: 0 runs, 3 is stopped
# Why: a fault code must not read as a stopped service
# From: Issue #1683 | PR #2017
openrc_unit_status() {
    local name out rc=0
    name=$(openrc_service_for_unit "$1") || return $?
    [[ -n "${name}" ]] || return 1
    out=$(rc-service "${name}" status 2>&1) || rc=$?
    [[ "${rc}" -eq 0 || "${rc}" -eq 3 ]] \
        || print_warn "rc-service ${name} status ended with exit ${rc}: ${out}"
    return "${rc}"
}

# What: true while the unit or its OpenRC service runs
# Why: pause and resume keep the state the operator set
# From: Issue #1683 | PR #1858
host_unit_active() {
    local unit="$1" manager
    manager=$(host_service_manager) || return $?
    case "${manager}" in
        systemd) systemctl is-active --quiet "${unit}" ;;
        openrc)
            openrc_unit_status "${unit}"
            ;;
        *) return 1 ;;
    esac
}

# What: true if the unit starts at boot
# Why: OpenRC keeps this as a default runlevel entry
# From: Issue #1683 | PR #1858
host_unit_enabled() {
    local unit="$1" manager name runlevel
    manager=$(host_service_manager) || return $?
    case "${manager}" in
        systemd) systemctl is-enabled --quiet "${unit}" ;;
        openrc)
            name=$(openrc_service_for_unit "${unit}") || return $?
            [[ -n "${name}" ]] || return 1
            runlevel=$(rc-update show default) || die "rc-update show default failed (exit $?)."
            runlevel=$(awk '$2 == "|" { print $1 }' <<< "${runlevel}") || exit $?
            list_has "${name}" "${runlevel}"
            ;;
        *) return 1 ;;
    esac
}

# What: start, stop, enable or disable a unit; dies on error
# Why: callers must not need to know which init runs
# From: Issue #1683 | PR #1858
host_unit_action() {
    local unit="$1" action="$2" manager name out rc=0 limit
    local -a words
    manager=$(host_service_manager) || exit $?
    [[ -n "${manager}" ]] || die "Neither systemd nor OpenRC runs here; cannot ${action} ${unit}."
    # What: a start or stop ends after the SOT stop limit
    # Why: a hung stop must not hold up setup.sh update
    # From: Issue #1683 | PR #1858
    limit=$(prod_env_default OPENRC_STOP_TIMEOUT_SECONDS) || exit $?
    limit=$(( limit + 60 ))
    # What: units whose stack start may pass the lock
    # Why: Docker starts its dependent stack unit, too
    # From: Issue #1683 | PR #2017
    local -a via=(run_without_operation_lock)
    case "${action} ${unit}" in
        *"start ${STACK_UNIT}" | *"start ${DOCKER_UNIT}") via=(let_units_start run_without_operation_lock) ;;
        # What: the converge loop ends after its compose up
        # Why: that start waits for our lock; we wait for it
        # From: Issue #1683
        "stop ${CONVERGE_TIMER_UNIT}") via=(let_units_start run_without_operation_lock) ;;
        *) ;;
    esac
    host_unit_words_into words "${unit}" "${action}"
    name=$(host_unit_name "${unit}") || exit $?
    out=$("${via[@]}" timeout "${limit}" "${words[@]}" 2>&1) || rc=$?
    [[ "${rc}" -ne 124 ]] || die "Could not ${action} ${name} within ${limit} s: ${out}"
    [[ "${rc}" -eq 0 ]] || die "Failed to ${action} ${name} (exit ${rc}): ${out}"
}

# What: a unit's name on this host's init system
# Why: messages name what the operator sees on OpenRC
# From: Issue #1683 | PR #2017
host_unit_name() {
    local name="" manager
    manager=$(host_service_manager) || exit $?
    [[ "${manager}" != openrc ]] || name=$(openrc_service_for_unit "$1") || exit $?
    printf '%s\n' "${name:-$1}"
}

# What: the command for action $2 on unit $1, as words
# Why: setup.sh runs the command its hints show
# From: Issue #1683
host_unit_words_into() {
    local -n _words_ref="$1"
    local manager name
    manager=$(host_service_manager) || exit $?
    name=$(host_unit_name "$2") || exit $?
    case "${manager}:$3" in
        openrc:enable) _words_ref=(rc-update add "${name}" default) ;;
        openrc:disable) _words_ref=(rc-update del "${name}" default) ;;
        openrc:*) _words_ref=(rc-service "${name}" "$3") ;;
        *) _words_ref=(systemctl "$3" "${name}") ;;
    esac
}

# What: prints the command for action $2 on unit $1
# Why: hints name what works on this host
# From: Issue #1683
host_unit_command() {
    local -a words
    host_unit_words_into words "$1" "$2"
    printf '%s\n' "${words[*]}"
}

# What: lock, exit handler $2 and pause for a stack change
# Why: no tick or second command changes containers then
# From: Issue #1683 | PR #2017
begin_stack_change() {
    hold_operation_lock "$1" || exit $?
    on_exit "${2:-resume_convergence_at_exit}"
    pause_convergence
}

# What: stops and disables the convergence timer
# Why: after a power loss it must not start a half change
# From: Issue #1683 | PR #2017
pause_convergence() {
    local unit_name
    [[ -z "${CONVERGENCE_PAUSED_BY}" ]] || return 0
    CONVERGENCE_TIMER_WAS_ACTIVE=0
    CONVERGENCE_TIMER_WAS_ENABLED=0
    # What: marked before the first stop
    # Why: a die inside the pause still resumes
    # From: Issue #1683 | PR #1858
    CONVERGENCE_PAUSED_BY="${EXIT_FRAME_PID}"
    if host_unit_exists "${CONVERGE_TIMER_UNIT}"; then
        if host_unit_active "${CONVERGE_TIMER_UNIT}"; then
            print_step "Pausing convergence timer"
            CONVERGENCE_TIMER_WAS_ACTIVE=1
            host_unit_action "${CONVERGE_TIMER_UNIT}" stop
        fi
        if host_unit_enabled "${CONVERGE_TIMER_UNIT}"; then
            CONVERGENCE_TIMER_WAS_ENABLED=1
            host_unit_action "${CONVERGE_TIMER_UNIT}" disable
        fi
    fi
    # What: a run of older code that still works ends here
    # Why: it holds no lock, so nobody waited for it
    # From: Issue #1683 | PR #2017
    if host_unit_exists "${CONVERGE_SERVICE_UNIT}" && host_unit_active "${CONVERGE_SERVICE_UNIT}"; then
        host_unit_action "${CONVERGE_SERVICE_UNIT}" stop
        ! host_unit_active "${CONVERGE_SERVICE_UNIT}" \
            || {
                unit_name=$(host_unit_name "${CONVERGE_SERVICE_UNIT}") || exit $?
                die "${unit_name} is still active after stop; refusing to change the stack concurrently."
            }
    fi
}

# What: restores the timer that this shell paused
# Why: a timer the operator turned off must stay off
# From: Issue #1683 | PR #2017
resume_convergence() {
    [[ -n "${CONVERGENCE_PAUSED_BY}" && "${CONVERGENCE_PAUSED_BY}" = "${EXIT_FRAME_PID}" ]] || return 0
    CONVERGENCE_PAUSED_BY=""
    host_unit_exists "${CONVERGE_TIMER_UNIT}" || return 0
    [[ "${CONVERGENCE_TIMER_WAS_ENABLED}" != 1 ]] || host_unit_action "${CONVERGE_TIMER_UNIT}" enable
    [[ "${CONVERGENCE_TIMER_WAS_ACTIVE}" != 1 ]] || host_unit_action "${CONVERGE_TIMER_UNIT}" start
}

# What: exit handler of every stack change
# Why: only a broken rollback may leave the timer stopped
# From: Issue #1683 | PR #2017
resume_convergence_at_exit() {
    if [[ "${ROLLBACK_RUNS}" = 1 ]]; then
        keep_convergence_paused "The rollback did not finish. Manual recovery required."
    else
        resume_convergence
    fi
    return "$1"
}

# What: .env $1 may change from here; copy $2 is kept
# Why: without a copy the exit handler deletes the new .env
# From: Issue #1683
begin_settings_change() {
    [[ -z "$2" ]] || with_env_lock "$1" copy_with_attributes --content "$1" "$2" \
        || die "Failed to copy $1 to $2 (exit $?); it was not changed."
    SETTINGS_FILE="$1" SETTINGS_COPY="$2" SETTINGS_COMPLETE=0
}

# What: puts the replaced settings back; new ones go
# Why: what runs and what .env says must stay one state
# From: Issue #1683 | PR #2017
put_settings_back() {
    [[ "${#SETTINGS_ADDED[@]}" -eq 0 ]] || rm -f -- "${SETTINGS_ADDED[@]}" || return 1
    if [[ -n "${SETTINGS_COPY}" ]]; then
        with_env_lock "${SETTINGS_FILE}" mv -f -- "${SETTINGS_COPY}" "${SETTINGS_FILE}" || return 1
    else
        rm -f -- "${SETTINGS_FILE}" || return 1
    fi
    [[ -z "${SETTINGS_OVERRIDE_COPY}" ]] || mv -f -- "${SETTINGS_OVERRIDE_COPY}" "${SETTINGS_FILE}.local"
}

# What: exit handler: incomplete settings give way to old
# Why: the next tick or boot would start a half-done run
# From: Issue #1683 | PR #2017
settings_exit() {
    local by_hand=""
    # What: names the entry the primary may hold by now
    # Why: the primary has no way to take it back from here
    # From: Issue #1683
    [[ "$1" = 0 || -z "${SECONDARY_ENTRY}" ]] \
        || print_warn "The primary may already list this secondary (${SECONDARY_ENTRY}). Run the same command again to replace the entry, or remove it in the Admin UI of the primary: DNS, Secondary DNS."
    if [[ "${SETTINGS_COMPLETE}" != 1 ]]; then
        if ! ( put_settings_back ); then
            # What: a copy in WORK_PATHS gets a new name
            # Why: the exit frame would delete the last copy
            # From: Issue #1683 | PR #2017
            if [[ -f "${SETTINGS_COPY}" ]] && list_has "${SETTINGS_COPY}" "${WORK_PATHS[@]}"; then
                ! mv -- "${SETTINGS_COPY}" "${SETTINGS_COPY}.kept" || SETTINGS_COPY+=".kept"
            fi
            # What: names only the copies still there
            # Why: one of the two may be back in its place
            # From: Issue #1683
            [[ ! -f "${SETTINGS_COPY}" ]] || by_hand="${SETTINGS_COPY} to ${SETTINGS_FILE}"
            [[ ! -f "${SETTINGS_OVERRIDE_COPY}" ]] \
                || by_hand+="${by_hand:+, }${SETTINGS_OVERRIDE_COPY} to ${SETTINGS_FILE}.local"
            keep_convergence_paused "The run did not finish, and the previous settings could not be put back.${by_hand:+ Copy by hand: ${by_hand}.}"
            return "$1"
        fi
        print_warn "The run did not finish; ${SETTINGS_FILE} is as it was before."
    fi
    resume_convergence_at_exit "$1" || exit $?
}

# What: exit handler: an unfinished key change goes back
# Why: the next tick would apply values nobody checked
# From: Issue #1683
env_change_exit() {
    if [[ -n "${ENV_CHANGE_FILE}" ]]; then
        if ! ( with_env_lock "${ENV_CHANGE_FILE}" env_keys_write_locked "${ENV_CHANGE_FILE}" "${ENV_CHANGE_ROWS[@]}" ); then
            keep_convergence_paused "The change did not finish, and the previous values could not be put back into ${ENV_CHANGE_FILE}."
            return "$1"
        fi
        print_warn "The change did not finish; ${ENV_CHANGE_FILE} has the previous values again."
    fi
    resume_convergence_at_exit "$1" || exit $?
}

# What: gives the pause up; error $1 and how to end it
# Why: a timer start must not race the manual recovery
# From: Issue #1683 | PR #2017
keep_convergence_paused() {
    local resume
    resume=$(convergence_resume_command) || resume=""
    resume="${resume:+Convergence stays paused; after recovery run: ${resume}}"
    CONVERGENCE_PAUSED_BY=""
    if [[ -n "${1:-}" ]]; then
        print_error "$1${resume:+ ${resume}}"
    elif [[ -n "${resume}" ]]; then
        print_warn "${resume}"
    fi
}

# What: exit handler of resumed code until it took over
# Why: the timer is off by the old code; nobody else says so
# From: Issue #1683
resumed_update_stopped() {
    local exit_code="$1"
    [[ "${exit_code}" != 0 ]] || exit_code=1
    keep_convergence_paused "The update stopped right after the change to the new code (exit ${exit_code})."
    return "${exit_code}"
}

# What: a run that stops early runs command $2...
# Why: update and migration each go back their own way
# From: Issue #1683
roll_back_if_stopped() {
    _UPDATE_ROLLBACK_DIR="$1"
    _UPDATE_ROLLBACK=("${@:2}")
    on_exit rollback_stopped_update
}

# What: exit handler of an update up to its new start
# Why: units must not mix new code with old settings
# From: Issue #1683 | PR #2017
rollback_stopped_update() {
    # What: 0 reaches this only when a signal ended the run
    # Why: an update that was rolled back is no success
    # From: Issue #1683 | PR #2017
    local exit_code="$1"
    [[ "${exit_code}" != 0 ]] || exit_code=1
    run_rollback "${_UPDATE_ROLLBACK[@]}" \
        || die_convergence_kept_paused "The update stopped before its end, and its rollback failed too." "${_UPDATE_ROLLBACK_DIR}"
    resume_convergence
    print_error "The update stopped before its end (exit ${exit_code}) and was rolled back."
    print_recovery_help "${_UPDATE_ROLLBACK_DIR}"
    return "${exit_code}"
}

# What: ends the run unless result $1 of a change is 0
# Why: 1: back to the old state; else: stuck, stays paused
# From: Issue #1683
finish_gated_change() {
    case "$1" in
        0) ;;
        1) die_with_recovery_help "$2" "$4" ;;
        *) die_convergence_kept_paused "$3" "$4" ;;
    esac
}

# What: dies; convergence stays paused, prints how to resume
# Why: a timer `compose up` must not race manual recovery
# From: Issue #1683 | PR #1858
die_convergence_kept_paused() {
    keep_convergence_paused "$1 Manual recovery required."
    rollback_is_over
    print_recovery_help "$2"
    exit 1
}

# What: names the log bundle and where to report a failure
# Why: without the logs nobody can find the cause later
# From: Issue #1683
print_recovery_help() {
    local dir="${1:-${DEFAULT_INSTALL_DIR}}"
    print_error "Logs for a bug report: sudo ${SCRIPT_DIR}/setup.sh create-logs-for-issue ${dir}"
    print_error "Report the problem with that file at ${LANCACHE_REPO_URL}/issues"
}

# What: dies with message $1, then the recovery help
# Why: a failed run ends with the next step for the operator
# From: Issue #1683
die_with_recovery_help() {
    print_error "$1"
    print_recovery_help "${2:-}"
    exit 1
}

# What: the commands that undo the convergence pause
# Why: after a kept pause only the operator starts the timer
# From: Issue #1683 | PR #2017
convergence_resume_command() {
    local resume="" cmd
    if [[ "${CONVERGENCE_TIMER_WAS_ENABLED}" = "1" ]]; then
        resume=$(host_unit_command "${CONVERGE_TIMER_UNIT}" enable) || exit $?
    fi
    if [[ "${CONVERGENCE_TIMER_WAS_ACTIVE}" = "1" ]]; then
        cmd=$(host_unit_command "${CONVERGE_TIMER_UNIT}" start) || exit $?
        resume="${resume:+${resume} && }${cmd}"
    fi
    printf '%s\n' "${resume}"
}

# What: true for a vX.Y.Z or vX.Y.Z-rc.N release tag
# Why: SOT release.tag_final and tag_prerelease own it
# From: Issue #1683 | PR #1912
is_release_tag() {
    local tag="$1" final pre
    final=$(lancache_sot_value tag_final release) || exit $?
    pre=$(lancache_sot_value tag_prerelease release) || exit $?
    [[ "${tag}" =~ ${final} || "${tag}" =~ ${pre} ]]
}

# What: true for a sha-* commit image tag
# Why: SOT release.tag_commit owns the grammar
# From: Issue #1683 | PR #1912
is_commit_image_tag() {
    local tag="$1" commit
    commit=$(lancache_sot_value tag_commit release) || exit $?
    [[ "${tag}" =~ ${commit} ]]
}

# What: true for a tag that names one build for good
# Why: update, restore and check accept the same forms
# From: Issue #1683
is_fixed_image_tag() {
    is_commit_image_tag "$1" || is_release_tag "$1"
}

# What: a v0.3 sha- tag: less than 40 hex digits
# Why: AG-REL-015 needs 40 hex; the channel picks images
# From: Issue #1683
is_short_commit_tag() {
    [[ "$1" == sha-* ]] && ! is_commit_image_tag "$1"
}

# What: validates the image tag before any compose pull
# Why: mutable channels must resolve to one immutable tag
# From: Issue #1683 | PR #1858
validate_lancache_image_tag() {
    ! is_fixed_image_tag "$1" || return 0
    # What: a short or malformed sha- pin gets its own text
    # Why: AG-REL-015: full 40-hex SHA only
    # From: Issue #1683 | PR #1912
    [[ "$1" != sha-* ]] \
        || die "LANCACHE_IMAGE_TAG '$1' is not sha-<40-hex commit SHA>. Set the full commit SHA, a vX.Y.Z tag or a channel."
    die "LANCACHE_IMAGE_TAG must be sha-<40-hex commit SHA> or a vX.Y.Z / vX.Y.Z-rc.N release tag."
}

# What: SOT release rows of one kind, fields after it
# Why: a host has no yq to read the nested channels
# From: Issue #1683 | PR #1858
lancache_release_rows() {
    local kind="$1" sot="${LANCACHE_SOT}" rows counts n_channel n_release
    rows=$(sot_values_at release) || exit $?
    rows=$(awk -F'\t' '
        { n = split($1, p, ".") }
        n == 3 && p[1] == "channels" {
            if (!(p[2] in seen)) { seen[p[2]] = 1; print "channel", p[2] }
            if (p[3] == "release_tags" && $2 == "true") print "release", p[2]
            if (p[3] == "ref") print "ref", p[2], $2
            if (p[3] == "source_ref") print "source", p[2], $2
            if (p[3] == "former_names") {
                gsub(/^\[|\] *$/, "", $2); m = split($2, list, / *, */)
                for (i = 1; i <= m; i++) if (list[i] != "") print "former", list[i], p[2]
            }
        }
        n == 2 && p[1] == "retired_channels" { print "retired", p[2], $2 }' <<< "${rows}") \
        || die "Failed to read the release block of ${sot}."
    counts=$(awk '$1 == "channel" { c++ } $1 == "release" { r++ }
        END { print c + 0, r + 0 }' <<< "${rows}") || die "Failed to count the release rows of ${sot}."
    read -r n_channel n_release <<< "${counts}" || return $?
    [[ "${n_channel}" -ge 1 && "${n_release}" -eq 1 ]] \
        || die "${sot} needs release channels and one release_tags channel."
    awk -v k="${kind}" '$1 == k { sub(/^[^ ]+ /, ""); print }' <<< "${rows}"
}

# What: the SOT channel names and their former names
# Why: an old .env must still name a stack pointer
# From: Issue #1683 | PR #1858
lancache_channel_words() {
    local channels formers
    channels=$(lancache_release_rows channel) || exit $?
    formers=$(lancache_release_rows former) || exit $?
    printf '%s\n' "${channels}"
    awk '{ print $1 }' <<< "${formers}"
}

# What: accepts SOT channels and their former names
# Why: a silent fallback would install another channel
# From: Issue #1683 | PR #2020
validate_lancache_image_channel() {
    local channel="$1" accepted reason valid
    accepted=$(lancache_channel_words) || exit $?
    [[ -z "${channel}" ]] || ! list_has "${channel}" "${accepted}" || return 0
    valid=$(lancache_release_rows channel) || exit $?
    valid=$(lines_joined ' ' "${valid}") || exit $?
    reason=$(retired_channel_reason "${channel}") || exit $?
    [[ -z "${reason}" ]] \
        || die "LANCACHE_IMAGE_CHANNEL=${channel} is ${reason}. Set LANCACHE_IMAGE_CHANNEL to one of: ${valid}; then re-run setup.sh."
    die "LANCACHE_IMAGE_CHANNEL must be one of: ${valid}."
}

# What: the tags at HEAD of checkout $1
# Why: a release checkout is known only by its tag
# From: Issue #1683 | PR #2017
checkout_head_tags() {
    git -C "$1" tag --points-at HEAD || die "Failed to list the tags at HEAD of $1 (exit $?)."
}

# What: vX.Y.Z[-rc.N] from the git tag or the archive tag
# Why: rc 1 means no tag; rc 2 means found but malformed
# From: Issue #1683 | PR #1912
derive_release_archive_image_tag() {
    local tag tags line joined

    # What: only a checkout that holds the stack counts
    # Why: a lone setup.sh may lie in any git repository
    # From: Issue #1683
    if [[ -e "${SCRIPT_DIR}/.git" && -f "${PROD_COMPOSE}" ]]; then
        ( require_usable_checkout "${SCRIPT_DIR}" ) || return 2
        tags=$(checkout_head_tags "${SCRIPT_DIR}") || return 2
        [[ -n "${tags}" ]] || return 1
        tag=""
        while IFS= read -r line; do
            is_release_tag "${line}" && tag+="${tag:+$'\n'}${line}"
        done <<< "${tags}"
        if [[ -z "${tag}" ]]; then
            joined=$(lines_joined ' ' "${tags}") || exit $?
            print_error "Invalid release tag from git checkout: ${joined}"
            return 2
        fi
        if [[ "${tag}" == *$'\n'* ]]; then
            joined=$(lines_joined ' ' "${tag}") || exit $?
            print_error "Several release tags point at HEAD: ${joined}"
            return 2
        fi
        printf '%s\n' "${tag}"
        return 0
    fi

    # What: the tag git wrote into this source archive
    # Why: the version is the tag; no SOT copy of it
    # From: Issue #1683 | PR #1858
    tag="${LANCACHE_ARCHIVE_REF}"
    [[ "${tag}" != *"Format:"* ]] || return 1
    is_release_tag "${tag}" || return 1
    printf '%s\n' "${tag}"
}

# What: resolves the registry: shell env, .env, then the SOT
# Why: a bad value would fail only at the first pull
# From: Issue #1683 | PR #1858
resolve_lancache_image_registry() {
    local env_file="${1:-}" registry

    registry=$(shell_or_env_value LANCACHE_IMAGE_REGISTRY "${env_file}") || exit $?
    if [[ -z "${registry}" ]]; then
        registry=$(lancache_sot_value registry release) || exit $?
    fi
    [[ "${registry}" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*(:[0-9]+)?$ ]] \
        || die "LANCACHE_IMAGE_REGISTRY must be a registry hostname with an optional port."
    printf '%s\n' "${registry}"
}

# What: resolves the prefix: shell env, .env, then the repo
# Why: a fork publishes its images under its own name
# From: Issue #1683 | PR #1858
resolve_lancache_image_prefix() {
    local env_file="${1:-}" prefix

    prefix=$(shell_or_env_value LANCACHE_IMAGE_PREFIX "${env_file}") || exit $?
    prefix="${prefix:-${LANCACHE_REPO_SLUG}}"
    [[ "${prefix}" =~ ^[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*$ ]] \
        || die "LANCACHE_IMAGE_PREFIX must be a slash-separated image namespace."
    printf '%s\n' "${prefix}"
}

# What: picks the channel from env, tag, or derived release
# Why: an untagged install gets the release-tag channel
# From: Issue #1683 | PR #1858
resolve_lancache_image_channel() {
    local env_file="${1:-}" channel tag release

    channel=$(shell_or_env_value LANCACHE_IMAGE_CHANNEL "${env_file}") || exit $?
    tag=$(stack_image_tag "${env_file}") || exit $?
    channel=$(lancache_channel_of "${channel}" "${tag}") || exit $?

    release=$(lancache_release_rows release) || exit $?
    channel="${channel:-${release}}"
    validate_lancache_image_channel "${channel}"
    lancache_stack_pointer_channel_for "${channel}"
}

# What: the channel a channel and a tag input mean, or ""
# Why: LANCACHE_IMAGE_TAG may hold a channel word
# From: Issue #1683 | PR #2020
lancache_channel_of() {
    local channel="$1" tag="$2" kind
    if [[ -z "${channel}" ]]; then
        kind=$(lancache_tag_kind "${tag}") || exit $?
        [[ "${kind}" != channel ]] || channel="${tag}"
    fi
    printf '%s\n' "${channel}"
}

# What: what an image tag names: channel, fixed or nothing
# Why: one rule; a new tag form changes only this place
# From: Issue #1683
lancache_tag_kind() {
    local tag="$1" words
    [[ -n "${tag}" ]] || return 0
    words=$(lancache_channel_words) || exit $?
    if list_has "${tag}" "${words}"; then
        printf 'channel\n'
    elif [[ "${tag}" == sha-* || "${tag}" == v[0-9]* ]]; then
        printf 'fixed\n'
    fi
}

# What: maps a former name to its channel; others pass
# Why: a former name has no stack tag of its own
# From: Issue #1683 | PR #1858
lancache_stack_pointer_channel_for() {
    local channel="$1" formers target
    formers=$(lancache_release_rows former) || exit $?
    target=$(row_value "${channel}" ' ' "${formers}") || target="${channel}"
    printf '%s\n' "${target}"
}

# What: "channel branch" per SOT channel, prefix removed
# Why: one place cuts refs/heads/ off the source_ref
# From: Issue #1683 | PR #2017
lancache_channel_source_branches() {
    local sources
    sources=$(lancache_release_rows source) || exit $?
    awk '{ sub(/^refs\/heads\//, "", $2); print $1, $2 }' <<< "${sources}"
}

# What: true if $1 is the branch of a channel, but not $2
# Why: an update moves only channel branches
# From: Issue #1683 | PR #2017
is_channel_branch() {
    local rows
    [[ "$1" != "${2:-}" ]] || return 1
    rows=$(lancache_channel_source_branches) || exit $?
    rows=$(cut -d' ' -f2 <<< "${rows}") || exit $?
    list_has "$1" "${rows}"
}

# What: git branch, tag or commit of a channel's code
# Why: AG-REL-009: compose and images from one ref
# From: Issue #1683 | PR #1858
lancache_channel_code_ref() {
    local channel="$1" tag="$2" pairs ref kind
    kind=$(lancache_tag_kind "${tag}") || exit $?
    if [[ "${kind}" = fixed ]]; then
        # What: sha-<commit> is a commit, vX.Y.Z a tag
        # Why: a bad tag stops here, not at the caller
        # From: Issue #1683 | PR #1858
        validate_lancache_image_tag "${tag}"
        printf '%s\n' "${tag#sha-}"
        return 0
    fi
    channel=$(lancache_stack_pointer_channel_for "${channel}") || exit $?
    pairs=$(lancache_channel_source_branches) || exit $?
    ref=$(row_value "${channel}" ' ' "${pairs}") || ref=""
    [[ -n "${ref}" ]] || die "${LANCACHE_SOT} defines no release.channels.${channel}.source_ref."
    printf '%s\n' "${ref}"
}

# What: ref variable and slug of each first-party image
# Why: the prod compose decides which images a stack needs
# From: Issue #1683 | PR #1858
lancache_image_ref_vars() {
    local vars text
    # What: the compose text from the checkout or the ref
    # Why: a curl|bash secondary has no $PROD_COMPOSE file
    # From: Issue #1683
    text=$(lancache_repo_file_text "${PROD_COMPOSE_REL}") || exit $?
    vars=$(sed -nE 's/^ *image: \$\{(LANCACHE_IMAGE_REF_([A-Z_]+)):\?.*$/\1 \2/p' <<< "${text}" \
        | awk '{ print $1, tolower($2) }' | sort -u) \
        || die "Failed to read the first-party image refs from ${PROD_COMPOSE}."
    [[ -n "${vars}" ]] || die "${PROD_COMPOSE} declares no LANCACHE_IMAGE_REF_* image; cannot pin a channel."
    printf '%s\n' "${vars}"
}

# What: SOT values at path $1, else "subpath<TAB>value"
# Why: the one reader of the SOT YAML; list items end in []
# From: Issue #1683
sot_values_at() {
    awk -v at="$1" '
        function unq(v) { sub(/^"/, "", v); sub(/"$/, "", v); return v }
        /^ *(#|$)/ { next }
        { depth = match($0, /[^ ]/) - 1; line = substr($0, depth + 1); level = depth / 2
          if (line ~ /^- /) { path = up[level - 1] "[]"; val = substr(line, 3) }
          else {
              key = val = line; sub(/:.*/, "", key); sub(/^[^:]*: */, "", val)
              path = (level ? up[level - 1] "." : "") key; up[level] = path
          }
          hit = path == at; if (!hit && index(path, at ".") != 1) { if (seen) exit; next }
          seen = 1; if (val == "" || val == line) next
          print (hit ? "" : substr(path, length(at) + 2) "\t") unq(val) }' <<< "${LANCACHE_SOT_TEXT}" \
        || die "Failed to read $1 from ${LANCACHE_SOT}."
}

# What: prints the scalar or the list items of a SOT key
# Why: a missing key stops the run; no silent default
# From: Issue #1683
lancache_sot_read() {
    local kind="$1" key="$2" block="$3" at value
    at="${block}.${key}"
    [[ "${kind}" != list ]] || at+="[]"
    value=$(sot_values_at "${at}") || exit $?
    # What: a tab marks rows of a mapping, not one value
    # Why: a caller must not take a subtree for its value
    # From: Issue #1683
    [[ -n "${value}" && "${value}" != *$'\t'* ]] || die "${LANCACHE_SOT} defines no ${block}.${key} ${kind}."
    printf '%s\n' "${value}"
}

# What: one value of KEY in a named SOT block
# Why: setup.sh reads product values, never copies them
# From: Issue #1683 | PR #1858
lancache_sot_value() {
    lancache_sot_read value "$1" "$2"
}

# What: the entries of one SOT block list, one per line
# Why: the installer reads lists too; yq is not on a host
# From: Issue #1683 | PR #1912
lancache_sot_list() {
    lancache_sot_read list "$1" "$2"
}

# What: host directory of Docker volume $1
# Why: setup.sh runs on the Docker host; no container needed
# From: Issue #1683 | PR #2020
volume_dir() {
    local rows dir
    rows=$(docker volume inspect --format '{{.Mountpoint}}|{{with .Options}}{{index . "device"}}{{end}}' "$1") \
        || die "Cannot read the Docker volume $1 (exit $?)."
    # What: the device of a bind volume, else its mountpoint
    # Why: Docker mounts a bind volume only while it is used
    # From: Issue #1683 | PR #2020
    dir="${rows#*|}"
    is_absolute_path "${dir}" || dir="${rows%%|*}"
    [[ -d "${dir}" && -r "${dir}" && -x "${dir}" ]] \
        || die "The Docker volume $1 is at ${dir}, which is not readable here. Run setup.sh as root on the Docker host."
    printf '%s\n' "${dir}"
}

# What: prints a file of a volume; nothing if it is absent
# Why: an old install may never have written that file
# From: Issue #1683 | PR #2017
volume_file() {
    local dir
    dir=$(volume_dir "$1") || return $?
    [[ ! -e "${dir}/$2" ]] || cat -- "${dir}/$2"
}

# What: true while the channel's promote lock ref exists
# Why: promote moves every channel tag inside this lock
# From: Issue #1683 | PR #1858
lancache_promote_lock_held() {
    local lock_ref="$1" out
    out=$(git -C "${LOCK_REPO:-${SCRIPT_DIR}}" ls-remote origin "${lock_ref}") \
        || die "Failed to read the promote lock ${lock_ref} from origin (exit $?). A channel install needs the git checkout's origin; set LANCACHE_IMAGE_TAG to a vX.Y.Z tag otherwise."
    [[ -n "${out}" ]]
}

# What: digest of image $2 into $1; rc 1 not found, 2 fault
# Why: a network fault must not read as a missing image
# From: Issue #1683 | PR #1980
image_digest_into() {
    local -n _digest_ref="$1"
    local _digest_rc=0
    _digest_ref=$(docker buildx imagetools inspect "$2" --format '{{.Manifest.Digest}}' 2>&1) || _digest_rc=2
    [[ "${_digest_rc}" = 0 || "${_digest_ref}" != *"not found"* ]] || _digest_rc=1
    # What: older Buildx prints a text with a Digest line
    # Why: it ignores the format for a single manifest
    # From: Issue #1683
    if [[ "${_digest_rc}" = 0 ]]; then
        if [[ "${_digest_ref}" =~ (^|$'\n')(Digest:[[:space:]]+)?(sha256:[0-9a-f]{64})($|[[:space:]]) ]]; then
            _digest_ref="${BASH_REMATCH[3]}"
        else
            _digest_ref="no digest in: ${_digest_ref:-<empty>}" _digest_rc=2
        fi
    fi
    return "${_digest_rc}"
}

# What: registry $1, prefix $2, image $3, tag $4 as a name
# Why: one form for pins, digests and the platform check
# From: Issue #1683
lancache_image_name() {
    printf '%s/%s/%s:%s\n' "$1" "$2" "$3" "$4"
}

# What: VAR=<image>@<digest> per image, one registry pass
# Why: a channel tag can move between two pulls
# From: Issue #1683 | PR #1858
lancache_channel_ref_pass() {
    local registry="$1" prefix="$2" pointer_channel="$3" vars="$4" var slug ref digest digest_rc
    local release testing
    release=$(lancache_release_rows release) || exit $?
    testing=$(lancache_testing_channel) || exit $?
    while read -r var slug; do
        ref=$(lancache_image_name "${registry}" "${prefix}" "${slug}" "${pointer_channel}") || exit $?
        digest_rc=0
        image_digest_into digest "${ref}" || digest_rc=$?
        if [[ "${digest_rc}" != 0 ]]; then
            # What: a missing image is no network fault.
            # Why: not found: the channel lacks this image.
            # From: Issue #1683 | PR #1980
            [[ "${digest_rc}" != 1 ]] \
                || die "${ref} does not exist: channel '${pointer_channel}' has no '${slug}' image. This checkout may need another channel, e.g. LANCACHE_IMAGE_CHANNEL=${testing} ./setup.sh install."
            if [[ "${pointer_channel}" = "${release}" ]]; then
                print_error "Cannot resolve the '${release}' release channel."
                cat >&2 <<EOF || exit $?

To proceed, choose one of these options:

  1. Check the network access to the registry, then run setup.sh again.

  2. Pin to a specific release version or commit (immutable):
     LANCACHE_IMAGE_TAG=vX.Y.Z ./setup.sh install
     LANCACHE_IMAGE_TAG=sha-<40-hex commit SHA> ./setup.sh install

  3. Use the '${testing}' channel (experimental, may break, not for production):
     LANCACHE_IMAGE_CHANNEL=${testing} ./setup.sh install

For details on release channels and their stability, see:
  docs/combined-release-and-checklist.md

EOF
                die "Cannot resolve the ${release} channel image ${ref} (${digest})."
            fi
            die "Failed to resolve ${ref} to a digest (${digest}). Check registry access or set LANCACHE_IMAGE_TAG to an immutable sha-* / vX.Y.Z tag."
        fi
        printf '%s=%s@%s\n' "${var}" "${ref%:*}" "${digest}"
    done <<< "${vars}"
}

# What: lock-free, twice-identical channel refs, else retry
# Why: a promote between reads must not mix a stack
# From: Issue #1683 | PR #1858
lancache_channel_image_refs() {
    local env_file="$1" channel="$2"
    local registry prefix pointer_channel vars max backoff lock_ref n=1 first second reason line changed
    pointer_channel=$(lancache_stack_pointer_channel_for "${channel}") || exit $?
    registry=$(resolve_lancache_image_registry "${env_file}") \
        || die "Cannot resolve the image registry for channel ${channel} (exit $?)."
    prefix=$(resolve_lancache_image_prefix "${env_file}") \
        || die "Cannot resolve the image prefix for channel ${channel} (exit $?)."
    vars=$(lancache_image_ref_vars) \
        || die "Cannot list the first-party images for channel ${channel} (exit $?)."
    max=$(lancache_sot_value install_lock_tries release) \
        || die "Cannot read release.install_lock_tries (exit $?)."
    backoff=$(lancache_sot_value install_lock_poll_seconds release) \
        || die "Cannot read release.install_lock_poll_seconds (exit $?)."
    lock_ref=$(lancache_sot_value promote_lock_ref release) \
        || die "Cannot read release.promote_lock_ref (exit $?)."
    lock_ref="${lock_ref}/${pointer_channel}"

    require_docker_buildx "resolve LANCACHE_IMAGE_CHANNEL=${channel}"

    print_step "Resolving image channel ${channel}" >&2
    # What: every non-default pointer warns on each run
    # Why: the other channels are untested daily builds
    # From: Issue #1683 | PR #1858
    if is_experimental_channel "${channel}"; then
        warn_experimental_channel "${channel}" >&2
    fi
    while [[ "${n}" -le "${max}" ]]; do
        reason="promote lock ${lock_ref} is held"
        if ! lancache_promote_lock_held "${lock_ref}"; then
            first=$(lancache_channel_ref_pass "${registry}" "${prefix}" "${pointer_channel}" "${vars}") \
                || die "First read of channel ${channel} failed (exit $?)."
            if ! lancache_promote_lock_held "${lock_ref}"; then
                second=$(lancache_channel_ref_pass "${registry}" "${prefix}" "${pointer_channel}" "${vars}") \
                    || die "Second read of channel ${channel} failed (exit $?)."
                if ! lancache_promote_lock_held "${lock_ref}"; then
                    if [[ "${first}" == "${second}" ]]; then
                        printf '%s\n' "${first}"
                        return 0
                    fi
                    changed=""
                    while IFS= read -r line; do
                        list_has "${line}" "${first}" || changed+=" ${line}"
                    done <<< "${second}"
                    reason="digests changed between two reads:${changed}"
                fi
            fi
        fi
        print_warn "Channel ${channel}: ${reason}; retry in ${backoff}s (${n}/${max})." >&2
        sleep "${backoff}" || exit $?
        n=$((n + 1))
    done
    die "Channel ${channel}: ${reason}; no consistent stack after ${max} attempts."
}

# What: short fingerprint of a set of image pins, or empty
# Why: auto-update compares stack states, not channel words
# From: Issue #1683 | PR #1858
lancache_image_refs_fingerprint() {
    local refs="$1" sum
    [[ -n "${refs}" ]] || return 0
    sum=$(LC_ALL=C sort <<< "${refs}" | sha256sum) || die "Failed to fingerprint the image pins (exit $?)."
    printf 'refs-%s\n' "${sum:0:12}"
}

# What: true if code of branch $1 must match its images
# Why: a branch LANCACHE_SETUP_GIT_REF names is taken as is
# From: Issue #1683 | PR #2017
channel_follows_images() {
    local ref
    ref="${LANCACHE_SETUP_GIT_REF:-}"
    is_channel_branch "$1" "${ref}"
}

# What: first line of LANCACHE_CHANNEL_PINS for $1
# Why: pins of another channel or registry never count
# From: Issue #1683 | PR #2020
channel_pins_head() {
    local channel registry prefix
    channel=$(lancache_stack_pointer_channel_for "$1") || exit $?
    registry=$(resolve_lancache_image_registry "${2:-}") || exit $?
    prefix=$(resolve_lancache_image_prefix "${2:-}") || exit $?
    printf '%s %s %s\n' "${channel}" "${registry}" "${prefix}"
}

# What: true if the kept pins were read for head line $1
# Why: another registry or channel needs a new read
# From: Issue #1683
channel_pins_match() {
    [[ "${LANCACHE_CHANNEL_PINS:-}" = "$1"$'\n'* ]]
}

# What: the image pins of LANCACHE_CHANNEL_PINS, no head
# Why: channel_pins_head writes line one; this skips it
# From: Issue #1683 | PR #2020
channel_pin_rows() {
    printf '%s\n' "${LANCACHE_CHANNEL_PINS#*$'\n'}"
}

# What: reads the pins of branch $2 once for this run
# Why: code and images come from one read, over an exec too
# From: Issue #1683 | PR #2020
pin_channel_stack() {
    local LOCK_REPO="$1" branch="$2" env_file="${3:-}" pairs channel head rows
    channel_follows_images "${branch}" || return 0
    pairs=$(lancache_channel_source_branches) || exit $?
    channel=$(awk -v b="${branch}" '$2 == b { print $1; exit }' <<< "${pairs}") || exit $?
    # What: without an env file any pins of it count
    # Why: the plan read them with the stored registry
    # From: Issue #1683 | PR #2020
    [[ -n "${env_file}" || "${LANCACHE_CHANNEL_PINS:-}" != "${channel} "* ]] || return 0
    head=$(channel_pins_head "${channel}" "${env_file}") || exit $?
    ! channel_pins_match "${head}" || return 0
    rows=$(lancache_channel_image_refs "${env_file}" "${channel}") || exit $?
    export LANCACHE_CHANNEL_PINS="${head}"$'\n'"${rows}"
}

# What: newest build commit of the channel images, or empty
# Why: code older than its images would not fit them
# From: Issue #1683 | PR #2017
channel_images_commit() {
    local repo="$1" code="$2" name="$3" newest="" rows ref json revs rev
    rows=$(channel_pin_rows) || exit $?
    while IFS= read -r ref; do
        ref="${ref#*=}"
        json=$(docker buildx imagetools inspect "${ref}" --format '{{json .Image}}') \
            || die "Failed to read the labels of ${ref} (exit $?)."
        # What: only JSON output is searched for labels
        # Why: older Buildx prints text despite --format
        # From: Issue #1683 | PR #2020
        revs=""
        if [[ "${json}" == "{"* ]]; then
            revs=$(jq -r '[.. | objects | .Labels? | objects | .["org.opencontainers.image.revision"] // empty] | unique[]' <<< "${json}") \
                || die "Failed to read the revision label of ${ref} (exit $?)."
        fi
        # What: no label: an image not built by the CI
        # Why: its commit is unknown; nothing to compare
        # From: Issue #1683 | PR #2020
        if [[ -z "${revs}" ]]; then
            print_warn "${ref} names no build commit; ${name} is taken as it is." >&2
            return 0
        fi
        while IFS= read -r rev; do
            git -C "${repo}" merge-base --is-ancestor "${rev}" "${code}" \
                || die "${ref} was built from ${rev}, which is not in ${name}; the code does not fit its images. The stack was not changed."
            [[ -n "${newest}" ]] && yes_no_or_die "whether ${newest} contains ${rev}" \
                git -C "${repo}" merge-base --is-ancestor "${rev}" "${newest}" || newest="${rev}"
        done <<< "${revs}"
    done <<< "${rows}"
    printf '%s\n' "${newest}"
}

# What: commit of branch $2 that fits the pinned images
# Why: labels name build commits, sha tags name later ones
# From: Issue #1683 | PR #2020
channel_stack_commit() {
    local repo="$1" tip newest rows ref commit commits fits digest digest_rc max
    tip=$(commit_of_ref "${repo}" "${ORIGIN_BRANCHES}/$2") || exit $?
    newest=$(channel_images_commit "${repo}" "${tip}" "$2") || exit $?
    [[ -n "${newest}" ]] || { printf '%s\n' "${tip}"; return 0; }
    rows=$(channel_pin_rows) || exit $?
    # What: later commits count when their tags are the pins
    # Why: such a commit changed no image, only other files
    # From: Issue #1683 | PR #2020
    max=$(prod_env_default SETUP_CHANNEL_COMMITS_MAX) || exit $?
    commits=$(git -C "${repo}" rev-list --first-parent --max-count="${max}" "${tip}" "^${newest}") \
        || die "Failed to list the commits of $2 (exit $?)."
    while IFS= read -r commit; do
        [[ -n "${commit}" ]] || continue
        fits=1
        while IFS= read -r ref; do
            ref="${ref#*=}"
            # What: only "not found" means: not this commit
            # Why: a registry fault must not pick older code
            # From: Issue #1683 | PR #2020
            digest_rc=0
            image_digest_into digest "${ref%@*}:sha-${commit}" || digest_rc=$?
            [[ "${digest_rc}" != 2 ]] || die "Failed to read ${ref%@*}:sha-${commit} (${digest})."
            if [[ "${digest_rc}" = 1 || "${digest}" != "${ref#*@}" ]]; then
                fits=0
                break
            fi
        done <<< "${rows}"
        if [[ "${fits}" = 1 ]]; then
            newest="${commit}"
            break
        fi
    done <<< "${commits}"
    [[ "${newest}" = "${tip}" ]] \
        || print_warn "The images are of ${newest}; the code follows them, not the newer tip of $2." >&2
    printf '%s\n' "${newest}"
}

# What: image pins for a tag; a channel resolves to digests
# Why: the prod compose has no image default; resolve first
# From: Issue #1683 | PR #1858
lancache_image_refs_for_tag() {
    local env_file="$1" tag="$2" channels registry prefix vars var slug name head pinned pinned_keys var_keys
    channels=$(lancache_release_rows channel) || exit $?
    if list_has "${tag}" "${channels}"; then
        # What: the pins the code was chosen by, if complete
        # Why: a second read could meet a newer promotion
        # From: Issue #1683 | PR #2020
        head=$(channel_pins_head "${tag}" "${env_file}") || exit $?
        if channel_pins_match "${head}"; then
            pinned=$(channel_pin_rows) || exit $?
            vars=$(lancache_image_ref_vars) || exit $?
            pinned_keys=$(cut -d= -f1 <<< "${pinned}" | sort) || exit $?
            var_keys=$(cut -d' ' -f1 <<< "${vars}" | sort) || exit $?
            if [[ "${pinned_keys}" = "${var_keys}" ]]; then
                printf '%s\n' "${pinned}"
                return
            fi
        fi
        lancache_channel_image_refs "${env_file}" "${tag}"
        return
    fi
    registry=$(resolve_lancache_image_registry "${env_file}") || exit $?
    prefix=$(resolve_lancache_image_prefix "${env_file}") || exit $?
    vars=$(lancache_image_ref_vars) || exit $?
    while read -r var slug; do
        name=$(lancache_image_name "${registry}" "${prefix}" "${slug}" "${tag}") || exit $?
        printf '%s=%s\n' "${var}" "${name}"
    done <<< "${vars}"
}

# What: the tag and image pins an update would write now
# Why: install, update, its check and auto-update agree
# From: Issue #1683
lancache_expected_image_pins() {
    local -n _pins_tag="$1" _pins_refs="$2"
    local env_file="$3"
    _pins_tag=$(resolve_lancache_image_tag "${env_file}") || exit $?
    _pins_refs=$(lancache_image_refs_for_tag "${env_file}" "${_pins_tag}") \
        || die "Cannot pin the images of ${_pins_tag} for ${env_file}; it stays unchanged (exit $?)."
}

# What: wanted and deployed pin fingerprints; $4 = tag var
# Why: auto-update and the update check compare these two
# From: Issue #1683 | PR #2017
image_pin_fingerprints() {
    local -n _want_fp="$1" _have_fp="$2"
    local env_file="$3" want_refs have_refs want_tag
    lancache_expected_image_pins want_tag want_refs "${env_file}"
    if [[ -n "${4:-}" ]]; then
        local -n _want_tag="$4"
        _want_tag="${want_tag}"
    fi
    _want_fp=$(lancache_image_refs_fingerprint "${want_refs}") || exit $?
    have_refs=$(lancache_image_refs_in_env "${env_file}") || exit $?
    _have_fp=$(lancache_image_refs_fingerprint "${have_refs}") || exit $?
}

# What: the image pin lines of env file $1, as stored
# Why: the stored pins are what the stack really runs
# From: Issue #1683 | PR #2017
lancache_image_refs_in_env() {
    local i _ENV_P_FILE_ONLY=1
    env_file_parse "$1" || die "Failed to read the image pins from $1: ${_ENV_P_ERROR}."
    for i in "${!_ENV_P_KEY[@]}"; do
        [[ "${_ENV_P_KEY[i]}" == LANCACHE_IMAGE_REF_* ]] || continue
        printf '%s=%s\n' "${_ENV_P_KEY[i]}" "${_ENV_P_RAW[i]}"
    done
}

# What: replaces all image pins in an env file
# Why: a stale channel pin must never shadow a chosen tag
# From: Issue #1683 | PR #1858
write_lancache_image_refs() {
    local env_file="$1" refs="$2" vars names var line want
    vars=$(lancache_image_ref_vars) \
        || die "Cannot list the first-party images to rewrite pins in ${env_file} (exit $?)."
    names=$(cut -d' ' -f1 <<< "${vars}") || exit $?
    while IFS= read -r line; do
        [[ -n "${line}" ]] || continue
        list_has "${line%%=*}" "${names}" \
            || die "${line%%=*} is no first-party image pin of ${PROD_COMPOSE}; ${env_file} was not changed."
        validate_env_value "${line%%=*}" "${line#*=}"
    done <<< "${refs}"
    while read -r var _; do
        want=$(row_value "${var}" = "${refs}") || want=""
        if [[ -z "${want}" ]]; then
            remove_env_key "${var}" "${env_file}" \
                || die "Failed to remove ${var} from ${env_file} (exit $?)."
        else
            set_env_key "${var}" "${want}" "${env_file}" \
                || die "Failed to write ${var} to ${env_file} (exit $?)."
        fi
    done <<< "${vars}"
}

# What: pointer for a channel word, else a checked fixed tag
# Why: the env tag and the .env tag follow one rule
# From: Issue #1683 | PR #1912
lancache_direct_image_tag() {
    local tag="$1" kind
    kind=$(lancache_tag_kind "${tag}") || exit $?
    case "${kind}" in
        channel) lancache_stack_pointer_channel_for "${tag}" ;;
        fixed)
            validate_lancache_image_tag "${tag}"
            printf '%s\n' "${tag}"
            ;;
        *) return 1 ;;
    esac
}

# What: release tag of this checkout, empty if it has none
# Why: a malformed tag stops; no tag lets the channel decide
# From: Issue #1683 | PR #1912
lancache_release_archive_tag_or_empty() {
    local tag
    if tag=$(derive_release_archive_image_tag); then
        printf '%s\n' "${tag}"
    elif [[ "$?" = "2" ]]; then
        die "Cannot derive a valid release image tag from this checkout/archive."
    fi
}

# What: a channel's pointer word or a fixed tag
# Why: channel pins live in LANCACHE_IMAGE_REF_*, tags stay
# From: Issue #1683 | PR #1858
resolve_lancache_image_tag() {
    local env_file="${1:-}" tag="${LANCACHE_IMAGE_TAG:-}" channel="" kind

    lancache_direct_image_tag "${tag}" && return 0

    # What: a stored fixed tag wins over the channel word
    # Why: the fixed tag is the one sign of a fixed install
    # From: Issue #1683 | PR #2020
    if [[ -z "${tag}" ]]; then
        tag=$(stack_image_tag "${env_file}") || exit $?
        kind=$(lancache_tag_kind "${tag}") || exit $?
        if [[ "${kind}" = fixed ]]; then
            lancache_direct_image_tag "${tag}" || exit $?
            return 0
        fi
    fi

    channel=$(shell_or_env_value LANCACHE_IMAGE_CHANNEL "${env_file}") || exit $?

    if [[ -z "${channel}" ]]; then
        lancache_direct_image_tag "${tag}" && return 0
        [[ -n "${tag}" ]] || tag=$(lancache_release_archive_tag_or_empty) || exit $?
    fi
    if [[ -n "${channel}" || -z "${tag}" ]]; then
        resolve_lancache_image_channel "${env_file}"
        return
    fi

    validate_lancache_image_tag "${tag}"
    printf '%s\n' "${tag}"
}

# What: the image tag of a stack: the shell's, else .env's
# Why: a stored short pin counts as none; update drops it
# From: Issue #1683
stack_image_tag() {
    local tag
    tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "${1:-}") || exit $?
    [[ -n "${LANCACHE_IMAGE_TAG:-}" ]] || ! is_short_commit_tag "${tag}" || return 0
    printf '%s\n' "${tag}"
}

# What: puts the changed keys back unless the run finished
# Why: what the Admin UI wrote meanwhile must stay
# From: Issue #1683 | PR #1912
migrate_env_restore() {
    local entry file
    _ENV_CHANGES_NOTED=0
    [[ "$2" != 1 && "${#_ENV_CHANGES[@]}" -gt 0 ]] || return "$1"
    for entry in "${!_ENV_CHANGES[@]}"; do
        file="${entry%|*}"
        ( with_env_lock "${file}" env_keys_write_locked "${file}" "${_ENV_CHANGES[${entry}]}" ) \
            || print_error "Could not put ${entry##*|} back in ${file}; the backup made before the update has its old value."
    done
    print_warn "Put ${#_ENV_CHANGES[@]} changed key(s) of ${migrate_target} back to their state before the update"
    return "$1"
}

# What: adds missing keys and normalizes legacy .env state
# Why: updates must be idempotent and keep operator secrets
# From: Issue #1683 | PR #1858
migrate_env_for_update() (
    # What: keeps a valid tag when preserve_image_tag is 1
    # Why: restore must not re-resolve a rolled-back tag
    # From: Issue #1683 | PR #1858
    local install_dir="$1" preserve_image_tag="${2:-0}" env_file dhcp_enabled dhcp_mode https_on
    local cache_dir cache_default dhcp_mode_default cache_max_gb cache_max_size cache_gb ip_https ui_password ui_password_hash ui_user
    local compose_profiles ip_http dhcp_key dhcp_value ui_bind_ip stored_ip_http
    local role_sub state_default in_effect existing_path
    local -A dhcp=()
    local -a dhcp_keys=(DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY UPSTREAM_DHCP_IP
        DHCP_RELAY_LOCAL_ADDR DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN
        DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER
        DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI)
    local state_keys state_key state_sub state_sub_dir legacy_path
    local state_dir legacy_ca_root
    local legacy_cache_http legacy_cache_https existing_image_tag pdns_default pdns_dir
    local required_keys required_key
    local -a required_key_list=() profile_list=()
    local lancache_image_registry lancache_image_prefix lancache_image_channel lancache_image_tag
    env_file=$(writable_env_file "${install_dir}") || exit $?

    require_env_file "${install_dir}" "${env_file}"
    note_env_overrides "${env_file}"

    # What: a failed run puts each changed key back
    # Why: no failed check may leave .env half-written
    # From: Issue #1683 | PR #1858
    local -A _ENV_CHANGES=()
    migrate_target="${env_file}" _ENV_CHANGES_NOTED=1
    on_exit migrate_env_restore

    print_step "Checking runtime .env"

    env_key_or_old_name "${env_file}" move || exit $?
    require_env_value IP_HTTP "${env_file}" "Set it before running setup.sh update."
    ip_http=$(get_env_var IP_HTTP "${env_file}") || exit $?
    require_lan_ip "${ip_http}"
    # What: the second LAN IP only with HTTPS mode on
    # Why: HTTPS is optional; HTTP mode runs on one IP
    # From: Issue #1683 | PR #1858
    https_on=$(get_env_var HTTPS_ENABLED "${env_file}") || exit $?
    https_on=$(bool_word HTTPS_ENABLED "${https_on}") || exit $?
    if [[ "${https_on}" = 1 ]]; then
        require_env_value IP_HTTPS "${env_file}" "Set it before running setup.sh update."
        ip_https=$(get_env_var IP_HTTPS "${env_file}") || exit $?
        require_separate_lan_ips "${ip_http}" "${ip_https}"
    fi

    # What: resolves and checks the image tag first
    # Why: a platform failure leaves other keys untouched
    # From: Issue #1683 | PR #1858
    lancache_image_registry=$(resolve_lancache_image_registry "${env_file}") || exit $?
    lancache_image_prefix=$(resolve_lancache_image_prefix "${env_file}") || exit $?
    lancache_image_channel=$(resolve_lancache_image_channel "${env_file}") || exit $?
    existing_image_tag=$(get_env_var LANCACHE_IMAGE_TAG "${env_file}" last only) || exit $?
    # What: a short v0.3 sha- pin leaves .env, not the run
    # Why: the channel picks the images from here on
    # From: Issue #1683
    if is_short_commit_tag "${existing_image_tag}"; then
        remove_env_key LANCACHE_IMAGE_TAG "${env_file}" || exit $?
        print_warn "Dropped the short image pin LANCACHE_IMAGE_TAG=${existing_image_tag}; the channel picks the images."
        existing_image_tag=""
    fi
    local lancache_image_refs="" keep_image_refs=0 archived_refs
    archived_refs=$(lancache_image_refs_in_env "${env_file}") || exit $?
    local stack_channels
    stack_channels=$(lancache_release_rows channel) || exit $?
    if [[ "${preserve_image_tag}" = "1" ]] \
        && is_fixed_image_tag "${existing_image_tag}"; then
        # What: keeps the archived immutable tag as-is
        # Why: re-resolving would pull the bad channel image
        # From: Issue #1683 | PR #1858
        validate_lancache_image_tag "${existing_image_tag}"
        lancache_image_tag="${existing_image_tag}"
        lancache_image_refs=$(lancache_image_refs_for_tag "${env_file}" "${lancache_image_tag}") \
            || die "Cannot name the images of ${lancache_image_tag} for ${env_file}; it stays unchanged (exit $?)."
    elif [[ "${preserve_image_tag}" = "1" && -n "${existing_image_tag}" && -n "${archived_refs}" ]] \
        && list_has "${existing_image_tag}" "${stack_channels}"; then
        # What: a restore keeps archived channel pins
        # Why: re-resolving pulls the current stack
        # From: Issue #1683 | PR #1858
        lancache_image_tag="${existing_image_tag}"
        keep_image_refs=1
    else
        # What: re-derives the channel from the tag itself
        # Why: no channel write to .env is needed first
        # From: Issue #1683 | PR #1858
        lancache_expected_image_pins lancache_image_tag lancache_image_refs "${env_file}"
    fi
    # What: a restore skips the registry platform check
    # Why: pins were checked once; a rollback needs no GHCR
    # From: Issue #1683 | PR #1858
    if [[ "${preserve_image_tag}" != "1" ]]; then
        assert_resolved_image_tag_platform_supported \
            "${lancache_image_registry}" "${lancache_image_prefix}" "${lancache_image_tag}"
    fi
    env_key_fill LANCACHE_IMAGE_REGISTRY "${env_file}" empty "${lancache_image_registry}" || exit $?
    env_key_fill LANCACHE_IMAGE_PREFIX "${env_file}" empty "${lancache_image_prefix}" || exit $?
    env_key_fill LANCACHE_IMAGE_CHANNEL "${env_file}" empty "${lancache_image_channel}" || exit $?
    # What: a former channel name in .env becomes current
    # Why: a former name has no stack tag of its own
    # From: Issue #1683 | PR #1858
    local env_channel current_channel
    env_channel=$(get_env_var LANCACHE_IMAGE_CHANNEL "${env_file}" last only) || exit $?
    current_channel=""
    [[ -z "${env_channel}" ]] || current_channel=$(lancache_stack_pointer_channel_for "${env_channel}") || exit $?
    if [[ "${current_channel}" != "${env_channel}" ]]; then
        set_env_key LANCACHE_IMAGE_CHANNEL "${current_channel}" "${env_file}" || exit $?
        print_ok "LANCACHE_IMAGE_CHANNEL=${env_channel} is now ${current_channel} in ${env_file}"
    fi
    set_env_key LANCACHE_IMAGE_TAG "${lancache_image_tag}" "${env_file}" || exit $?
    [[ "${keep_image_refs}" = "1" ]] || write_lancache_image_refs "${env_file}" "${lancache_image_refs}"
    adopt_moved_config_prod_keys "${install_dir}" "${env_file}" copy || exit $?
    # What: drops NATS, Netdata and cachehamster URL keys.
    # Why: no reader; after the adopt, which copies one in.
    # From: Issue #1683 | PR #2020
    local retired
    for retired in NATS_DNS_REPLICA_USER NATS_DNS_REPLICA_PASSWORD \
        NATS_UI_PASSWORD NATS_DNS_WRITER_PASSWORD NATS_CALLOUT_PASSWORD \
        NATS_SYS_PASSWORD NATS_BIND_IP NATS_ADVERTISE_URL NATS_DATA_DIR \
        NATS_CONF_DIR NETDATA_ALARM_TOKEN CACHEHAMSTER_URLS; do
        remove_env_key "${retired}" "${env_file}" || exit $?
    done
    # What: config/prod may bring back SSL_ENABLED
    # Why: the adopted old name moves like any other
    # From: Issue #1683 | PR #1912
    env_key_or_old_name "${env_file}" move || exit $?
    # What: old ui settings merge once names and pins exist
    # Why: the merge asks compose, which needs a full .env
    # From: Issue #1683 | PR #2017
    [[ "${3:-}" = check ]] || merge_retired_ui_settings "${install_dir}" "${env_file}" merge

    # What: validates an operator TTL; default is the SOT
    # Why: .env never repeats a runtime.defaults value
    # From: Issue #1683 | PR #1912
    stored_ui_session_ttl "${env_file}" > /dev/null || exit $?

    # What: an install without the key gets auto-update off
    # Why: the user never agreed; a SOT change must not
    # From: Issue #1683 | PR #1912
    env_key_fill AUTO_UPDATE_ENABLED "${env_file}" empty "0" || exit $?

    state_dir=$(install_state_root "${install_dir}" "${env_file}") \
        || die "Cannot resolve the state root of ${install_dir} (exit $?)."
    env_key_fill LANCACHE_STATE_DIR "${env_file}" empty "${state_dir}" || exit $?

    # What: CACHE_DIR is the canonical cache path
    # Why: legacy split cache keys must collapse into it
    # From: Issue #1683 | PR #1858
    cache_default=$(prod_state_dir_for_key CACHE_DIR "" "${state_dir}") || exit $?
    cache_dir=$(get_env_var CACHE_DIR "${env_file}" last only) || exit $?
    legacy_cache_http=$(get_env_var CACHE_DIR_STANDARD "${env_file}" last only) || exit $?
    legacy_cache_https=$(get_env_var CACHE_DIR_SSL "${env_file}" last only) || exit $?
    if [[ -z "${cache_dir}" ]]; then
        if [[ -n "${legacy_cache_http}" && -n "${legacy_cache_https}" && "${legacy_cache_http}" != "${legacy_cache_https}" ]]; then
            die "CACHE_DIR_STANDARD and CACHE_DIR_SSL point to different paths in ${env_file}. Set CACHE_DIR to one shared cache directory before rerunning setup.sh update. The update will not keep two cache directories."
        fi

        cache_dir="${legacy_cache_http:-${legacy_cache_https}}"
    fi
    if [[ -z "${cache_dir}" ]]; then
        legacy_path=$(legacy_state_path cache) || exit $?
        cache_dir=$(legacy_dir_or_default "${legacy_path}" "${cache_default}") || exit $?
    fi
    set_optional_env_path_override_if_needed CACHE_DIR "${cache_dir}" "${cache_default}" "${env_file}" || exit $?
    remove_env_key CACHE_DIR_STANDARD "${env_file}" || exit $?
    remove_env_key CACHE_DIR_SSL "${env_file}" || exit $?

    # What: PDNS_DIR names a legacy pdns-standard with data
    # Why: moving the key must not move the zone data.
    # From: Issue #1683 | PR #1912
    pdns_default=$(prod_state_dir_for_key PDNS_DIR "" "${state_dir}") || exit $?
    pdns_dir=$(get_env_var PDNS_DIR "${env_file}" nonempty only) || exit $?
    if [[ -z "${pdns_dir}" && ! -d "${pdns_default}" ]] \
        && legacy_dir_holds_data "${state_dir}/${LEGACY_PDNS_SUBDIR}"; then
        set_env_key PDNS_DIR "${state_dir}/${LEGACY_PDNS_SUBDIR}" "${env_file}" || exit $?
    fi

    # What: derives state dirs from the legacy root
    # Why: an old install keeps its data where it is
    # From: Issue #1683 | PR #1858
    state_keys=$(prod_state_keys) || die "Cannot list the state keys of the SOT (exit $?)."
    while IFS= read -r state_key; do
        state_sub=$(prod_state_subdir "${state_key}") \
            || die "Cannot read the default directory of ${state_key} (exit $?)."
        [[ "${state_key}" != CACHE_DIR ]] || continue
        role_sub=$(prod_state_role_sub "${state_key}" "") || exit $?
        state_default="${state_dir}/${state_sub}${role_sub}"
        # What: a set path stays while flat data outranks it
        # Why: else the other directory would count
        # From: Issue #1683 | PR #2017
        in_effect=$(prod_state_dir_for_key "${state_key}" "" "${state_dir}") || exit $?
        existing_path=$(get_env_var "${state_key}" "${env_file}" nonempty only) || exit $?
        [[ "${in_effect}" = "${state_default}" ]] || ! is_absolute_path "${existing_path}" || continue
        state_sub_dir="${state_default}"
        if list_has "${state_sub}" "${LEGACY_STATE_CHILDREN[@]}"; then
            legacy_path=$(legacy_state_path "${state_sub}") || exit $?
            state_sub_dir=$(legacy_dir_or_default "${legacy_path}" "${state_sub_dir}") || exit $?
        fi
        set_optional_env_path_override_if_needed "${state_key}" "${state_sub_dir}" "${state_default}" "${env_file}" || exit $?
    done <<< "${state_keys}"
    # What: the checkout CA becomes the CA state dir
    # Why: the old compose mounts ../../certs
    # From: Issue #1683 | PR #1912
    legacy_ca_root=$(legacy_repo_root "${install_dir}") || exit $?
    migrate_legacy_ca "${legacy_ca_root}/certs" "${env_file}"

    # What: a user cache size fills its missing partner key
    # Why: no size set means the SOT default; none is copied
    # From: Issue #1683 | PR #1912
    cache_max_size=$(get_env_var CACHE_MAX_SIZE "${env_file}" nonempty only) || exit $?
    cache_max_gb=$(get_env_var CACHE_MAX_GB "${env_file}" nonempty only) || exit $?
    if cache_gb=$(cache_size_gb_from_env "${cache_max_size:-${cache_max_gb}}"); then
        env_key_fill CACHE_MAX_GB "${env_file}" empty "${cache_gb}" || exit $?
    elif [[ -n "${cache_max_size}" ]]; then
        # What: name an old size that is no whole GiB number
        # Why: the cache would change its size unannounced
        # From: Issue #1683
        cache_gb=$(env_or_sot_default CACHE_MAX_GB "${env_file}") || exit $?
        print_warn "CACHE_MAX_SIZE=${cache_max_size} is no whole number of GiB, so no container uses it. The cache size is now ${cache_gb} GiB. Set CACHE_MAX_GB to another size if needed."
    fi
    # What: a broken CACHE_MEM_MB is removed, not replaced
    # Why: the image then takes the SOT default itself
    # From: Issue #1683 | PR #1912
    drop_non_positive_env_key CACHE_MEM_MB "${env_file}" || exit $?
    # What: kept cache days below 1 are removed
    # Why: 0 empties the cache; the setting needs >= 1
    # From: Issue #1683 | PR #2020
    drop_non_positive_env_key CACHE_VALID_DAYS "${env_file}" || exit $?
    note_strict_proxy_networks "${env_file}"
    note_unread_dhcp_options "${env_file}"
    # What: a copy of IP_HTTP in UI_BIND_IP is removed
    # Why: compose derives it; another address stays set
    # From: Issue #1683 | PR #2017
    ui_bind_ip=$(get_env_var UI_BIND_IP "${env_file}" last only) || exit $?
    stored_ip_http=$(get_env_var IP_HTTP "${env_file}" last only) || exit $?
    [[ -n "${ui_bind_ip}" && "${ui_bind_ip}" != "${stored_ip_http}" ]] || remove_env_key UI_BIND_IP "${env_file}" || exit $?
    migrate_dhcp_mode_for_update "${env_file}" || exit $?

    # What: drops the retired global logging switch
    # Why: the Admin UI holds one switch per service
    # From: Issue #1683 | PR #1912
    remove_env_key LOGGING_ENABLED "${env_file}" || exit $?

    compose_profiles=$(get_env_var COMPOSE_PROFILES "${env_file}" last only) || exit $?
    dhcp_enabled=$(get_env_var DHCP_ENABLED "${env_file}" last only) || exit $?
    dhcp_enabled=$(bool_word DHCP_ENABLED "${dhcp_enabled}") || exit $?
    dhcp_mode=$(get_env_var DHCP_MODE "${env_file}" last only) || exit $?
    # What: 1.x "1", profiles or DHCP_ENABLED give the mode
    # Why: an empty or unknown value must still converge
    # From: Issue #1683 | PR #1912
    if [[ "${dhcp_mode}" = "1" ]]; then
        dhcp_mode=kea
    elif ! is_valid_dhcp_mode "${dhcp_mode}"; then
        list_items_into profile_list "${compose_profiles}"
        if list_has dhcp-proxy "${profile_list[@]}"; then
            dhcp_mode="dnsmasq-proxy"
        elif [[ "${dhcp_enabled}" = "1" ]] || list_has dhcp-kea "${profile_list[@]}"; then
            dhcp_mode="kea"
        else
            dhcp_mode="off"
        fi
    fi

    dhcp_mode_default=$(prod_env_default DHCP_MODE) || exit $?
    set_env_key_unless_default DHCP_MODE "${dhcp_mode}" "${dhcp_mode_default}" "${env_file}" || exit $?
    # What: drops the 1.x Kea switch after it was read
    # Why: DHCP_MODE owns the choice; nothing reads the key
    # From: Issue #1683 | PR #1912
    remove_env_key DHCP_ENABLED "${env_file}" || exit $?
    # What: the checks see what compose sees
    # Why: .env.local may hold the mode or an address
    # From: Issue #1683
    dhcp_mode=$(env_or_sot_default DHCP_MODE "${env_file}") || exit $?
    for dhcp_key in "${dhcp_keys[@]}"; do
        dhcp["${dhcp_key}"]=$(get_env_var "${dhcp_key}" "${env_file}") || exit $?
    done

    case "${dhcp_mode}" in
        dnsmasq-proxy)
            # What: an empty subnet start stays empty
            # Why: dnsmasq_conf::proxy_range owns blank
            # From: Issue #1683 | PR #2017
            [[ -z "${dhcp[DHCP_SUBNET_START]}" ]] || is_dnsmasq_subnet_start "${dhcp[DHCP_SUBNET_START]}" \
                || die "DHCP_MODE=dnsmasq-proxy has an invalid DHCP_SUBNET_START in ${env_file}. Set a network address ending in .0, or leave it empty for the LAN of IP_HTTP, then rerun setup.sh update."
            # What: an empty primary/secondary stays empty
            # Why: dhcp::dns_addrs owns the rule for empty
            # From: Issue #1683 | PR #1912
            [[ -z "${dhcp[DHCP_DNS_PRIMARY]}" ]] || is_valid_ipv4 "${dhcp[DHCP_DNS_PRIMARY]}" \
                || die "DHCP_MODE=dnsmasq-proxy has invalid DHCP_DNS_PRIMARY in ${env_file}. Set a valid IPv4 address or leave it empty (the services then use IP_HTTP)."
            [[ -z "${dhcp[DHCP_DNS_SECONDARY]}" ]] || is_valid_ipv4 "${dhcp[DHCP_DNS_SECONDARY]}" \
                || die "DHCP_MODE=dnsmasq-proxy has invalid DHCP_DNS_SECONDARY in ${env_file}. Set a valid IPv4 address or leave it empty (then clients get only the primary DNS)."
            # What: optional fields are checked when set
            # Why: empty means the option is not used
            # From: Issue #1683 | PR #1858
            [[ -z "${dhcp[DHCP_PROXY_INTERFACE]}" ]] || is_valid_dhcp_proxy_interface "${dhcp[DHCP_PROXY_INTERFACE]}" \
                || die "DHCP_PROXY_INTERFACE in ${env_file} must be a valid interface name (letters, digits, '.', '-', '_') or empty."
            for dhcp_key in DHCP_PROXY_ROUTER DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER; do
                [[ -z "${dhcp[${dhcp_key}]}" ]] || is_valid_ipv4 "${dhcp[${dhcp_key}]}" \
                    || die "${dhcp_key} in ${env_file} must be a valid IPv4 address or empty."
            done
            [[ -z "${dhcp[DHCP_NTP_SERVERS]}" ]] || is_valid_dhcp_ntp_list "${dhcp[DHCP_NTP_SERVERS]}" \
                || die "DHCP_NTP_SERVERS in ${env_file} must be a comma-separated list of IPv4 addresses or host names."
            [[ -z "${dhcp[DHCP_PROXY_DOMAIN]}" ]] || is_valid_dns_name "${dhcp[DHCP_PROXY_DOMAIN]}" \
                || die "DHCP_PROXY_DOMAIN in ${env_file} must be a valid DNS domain name or empty."
            for dhcp_key in DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI; do
                [[ -z "${dhcp[${dhcp_key}]}" ]] || is_valid_dhcp_proxy_boot_filename "${dhcp[${dhcp_key}]}" \
                    || die "${dhcp_key} in ${env_file} must not contain whitespace, commas, or other characters unsafe in a .env value (${ENV_UNSAFE_CHARS_TEXT})."
            done
            # What: PXE needs both server and filename
            # Why: update is unattended; never clears input
            # From: Issue #1683 | PR #1858
            require_complete_pxe_boot_pointer "${dhcp[DHCP_PROXY_PXE_BOOT_SERVER]}" "${dhcp[DHCP_PROXY_PXE_BOOT_FILENAME_BIOS]}" \
                "${dhcp[DHCP_PROXY_PXE_BOOT_FILENAME_UEFI]}" "in ${env_file}" "then rerun setup.sh update."
            ;;
        dnsmasq-relay)
            # What: needs upstream IP; empty local IP kept
            # Why: dnsmasq_conf::render owns the blank case
            # From: Issue #1683 | PR #2017
            [[ -z "${dhcp[DHCP_RELAY_LOCAL_ADDR]}" ]] || is_valid_ipv4 "${dhcp[DHCP_RELAY_LOCAL_ADDR]}" \
                || die "DHCP_MODE=dnsmasq-relay has an invalid DHCP_RELAY_LOCAL_ADDR in ${env_file}. Set this relay's own IPv4 on the client network, or leave it empty for IP_HTTP, then rerun setup.sh update."
            is_valid_ipv4 "${dhcp[UPSTREAM_DHCP_IP]}" \
                || die "DHCP_MODE=dnsmasq-relay requires the upstream DHCP server IPv4 in UPSTREAM_DHCP_IP in ${env_file}. Set it, then rerun setup.sh update."
            ;;
        *) ;;
    esac

    # What: .env gets its own values back, one line per key
    # Why: a value of .env.local must not move into .env
    # From: Issue #1683
    for dhcp_key in "${dhcp_keys[@]}"; do
        dhcp_value=$(get_env_var "${dhcp_key}" "${env_file}" last only) || exit $?
        # What: no dnsmasq mode: a broken address is emptied
        # Why: Kea and "off" need none; a later switch would
        # From: Issue #1683
        case "${dhcp_mode}:${dhcp_key}" in
            dnsmasq-*) ;;
            *:DHCP_SUBNET_START | *:DHCP_DNS_PRIMARY | *:DHCP_DNS_SECONDARY | *:UPSTREAM_DHCP_IP)
                is_valid_ipv4 "${dhcp_value}" || dhcp_value=""
                ;;
            *) ;;
        esac
        set_env_key "${dhcp_key}" "${dhcp_value}" "${env_file}" || exit $?
    done

    # What: generates empty or placeholder SOT secrets
    # Why: real operator values are preserved
    # From: Issue #1683 | PR #1858
    secret_rows=$(managed_secret_rows stack) || exit $?
    while read -r secret_key _; do
        ensure_secret_env_key "${secret_key}" "${env_file}" stack || exit $?
    done <<< "${secret_rows}"

    # What: role profile in, retired project profiles out
    # Why: old installs lack the role, list dhcp-kea, ntp
    # From: Issue #1683 | PR #1912
    set_compose_profiles "${install_dir}" "${env_file}" || exit $?

    # What: UI auth is user-chosen; user needs a password
    # Why: unset user and password mean insecure UI
    # From: Issue #1683 | PR #1858
    env_key_fill UI_AUTH_USER "${env_file}" absent "" || exit $?
    env_key_fill UI_AUTH_PASSWORD_HASH "${env_file}" absent "" || exit $?
    ui_user=$(get_env_var UI_AUTH_USER "${env_file}") || exit $?
    ui_password=$(get_env_var UI_AUTH_PASSWORD "${env_file}") || exit $?
    ui_password_hash=$(get_env_var UI_AUTH_PASSWORD_HASH "${env_file}") || exit $?

    # What: an install without UI login keeps running open
    # Why: an open install stays open; others use the SOT
    # From: Issue #1683 | PR #1912
    if [[ -z "${ui_user}" && -z "${ui_password}" && -z "${ui_password_hash}" ]]; then
        env_key_fill ALLOW_INSECURE_UI "${env_file}" absent true || exit $?
    fi

    # What: every SOT-required key holds a value by now
    # Why: an empty required key breaks the stack at up
    # From: Issue #1683 | PR #1912
    required_keys=$(lancache_sot_value setup_required_repairs validation) || exit $?
    list_items_into required_key_list "${required_keys}"
    for required_key in "${required_key_list[@]}"; do
        require_env_value "${required_key}" "${env_file}" "The update did not fill it."
    done

    print_ok ".env is complete for the current deploy/prod template"
    EXIT_COMPLETE=1
)

# What: maps a tool to its package for the host manager
# Why: dig and ss ship in differently named packages
# From: Issue #1683 | PR #1858
package_name_for_tool() {
    local manager package
    manager=$(host_package_manager) || exit $?
    case "${manager}:$1" in
        apk:dig) printf 'bind-tools\n' ;;
        dnf:dig|yum:dig) printf 'bind-utils\n' ;;
        pacman:dig) printf 'bind\n' ;;
        dnf:ss|dnf:ip|yum:ss|yum:ip) printf 'iproute\n' ;;
        *:ss|*:ip) printf 'iproute2\n' ;;
        apt-get:arping|apk:arping) printf 'iputils-arping\n' ;;
        *:arping) printf 'iputils\n' ;;
        apk:flock) printf 'flock\n' ;;
        *:flock) printf 'util-linux\n' ;;
        *:realpath) printf 'coreutils\n' ;;
        apt-get:dig)
            package=$(first_apt_package apt_package_available bind9-dnsutils) || exit $?
            printf '%s\n' "${package:-dnsutils}"
            ;;
        *)
            printf '%s\n' "$1"
            ;;
    esac
}

# What: installs only the missing tools for an operation
# Why: keeps minimal hosts able to back up and restore
# From: Issue #1683 | PR #1858
install_missing_tools() {
    local -a missing=() packages=() tools=("$@")
    local tool package
    for tool in "${tools[@]}"; do
        tool_usable "${tool}" || missing+=("${tool}")
    done
    (( ${#missing[@]} == 0 )) && return 0
    for tool in "${missing[@]}"; do
        package=$(package_name_for_tool "${tool}") || die "Cannot resolve the package of ${tool} (exit $?)."
        packages+=("${package}")
    done
    install_packages "missing tool(s) ${missing[*]}" "${packages[@]}" >&2 \
        || die "Failed to install required tool(s): ${missing[*]}"
    for tool in "${missing[@]}"; do
        tool_usable "${tool}" \
            || die "${tool} is still missing or only BusyBox's after installing package(s): ${packages[*]}"
    done
}

# What: command_available, and no BusyBox applet
# Why: applets lack options like flock -w or realpath -m
# From: Issue #1683
tool_usable() {
    local cmd_path real_path
    command_available "$1" || return 1
    cmd_path=$(command -v "$1") || return $?
    real_path=$(readlink -f "${cmd_path}") || return $?
    [[ "${real_path}" != */busybox ]]
}

# What: lists the paths a config or full backup includes
# Why: the cache is huge and can be fetched again
# From: Issue #1683 | PR #1858
backup_manifest() {
    local install_dir="$1" mode="$2"
    local env_file="" state_dir=""
    local cache_dir keys key dir sub bundle copy settings legacy_dir
    local -a files=()
    settings=$(stack_settings_dir "${install_dir}") || exit $?
    stack_env_context "${install_dir}" env_file state_dir
    cache_dir=$(prod_state_dir_for_key CACHE_DIR "${env_file}" "${state_dir}") || exit $?

    # What: lists the operator files, also the absent ones
    # Why: restore then knows which files the stack had
    # From: Issue #1683 | PR #2017
    settings_files_into files "${settings}" "${env_file}"
    for copy in "${files[@]}"; do
        printf '%s\n' "${settings}/${copy}"
    done
    printf '%s\n' "${install_dir}/docker-compose.yml"
    # What: quickstart helper copies from the SOT list
    # Why: a quickstart does not start without them
    # From: Issue #1683 | PR #1912
    bundle=$(lancache_sot_list quickstart_bundle_copies runtime) || exit $?
    while IFS= read -r copy; do
        [[ -n "${copy}" ]] && printf '%s\n' "${install_dir}/${copy}"
    done <<< "${bundle}"
    deploy_prod_repo_input_paths "${install_dir}"
    # What: every compose state dir but cache and logs
    # Why: cache: full mode only; logs are no rollback state
    # From: Issue #1683 | PR #1858
    keys=$(prod_state_keys) || die "Cannot list the state keys of the SOT (exit $?)."
    while IFS= read -r key; do
        case "${key}" in CACHE_DIR|SYSLOG_NG_LOG_DIR) continue ;; *) ;; esac
        dir=$(prod_state_dir_for_key "${key}" "${env_file}" "${state_dir}") \
            || die "Cannot resolve the directory of ${key} (exit $?)."
        [[ -d "${dir}" ]] && printf '%s\n' "${dir}"
        sub=$(prod_state_subdir "${key}") || die "Cannot read the default directory of ${key} (exit $?)."
        legacy_dir=$(legacy_state_path "${sub}") || exit $?
        [[ -d "${legacy_dir}" ]] && printf '%s\n' "${legacy_dir}"
    done <<< "${keys}"
    if [[ "${mode}" = "full" ]]; then
        [[ -d "${cache_dir}" ]] && printf '%s\n' "${cache_dir}"
        legacy_dir=$(legacy_state_path cache) || exit $?
        [[ -d "${legacy_dir}" ]] && printf '%s\n' "${legacy_dir}"
    fi
    # What: success even when the last test is false
    # Why: a false && test would become its return value
    # From: Issue #1683 | PR #2017
    true
}

# What: true if child path is inside parent path
# Why: recursive backups can fill disks and corrupt restores
# From: Issue #1683 | PR #1858
path_is_inside() {
    local child="$1" parent="$2"
    child=$(realpath -m "${child}") || exit $?
    parent=$(realpath -m "${parent}") || exit $?
    [[ "${child}" = "${parent}" || "${child}" = "${parent}"/* ]]
}

# What: fails with a secondary-directory hint
# Why: a secondary stack lives outside the install dir
# From: Issue #1683 | PR #1858
die_no_stack_found() {
    local install_dir="$1"
    die "No stack found in ${install_dir}. If this is a fresh primary install, run ./setup.sh install. If this is a secondary DNS node, pass its directory: deploy/prod of its channel checkout, or for an old secondary the directory named after --name, e.g.: ./setup.sh <command> /path/to/that-directory"
}

# What: prints the stack's env file; dies when it is absent
# Why: a command without settings would act on defaults
# From: Issue #1683 | PR #1858
require_stack_env_file() {
    local install_dir env_file
    install_dir=$(resolve_stack_dir_checked "$1") || exit $?
    if [[ "${2:-}" = write ]]; then
        env_file=$(writable_env_file "${install_dir}") || exit $?
    else
        env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    fi
    require_env_file "${install_dir}" "${env_file}"
    printf '%s\n' "${env_file}"
}

# What: dies unless env file $2 of stack dir $1 exists
# Why: without it the stack has no settings to run with
# From: Issue #1683
require_env_file() {
    [[ ! -f "$2" ]] || return 0
    [[ -f "$1/docker-compose.yml" ]] || die_no_stack_found "$1"
    die "No .env found for $1 (expected $2)."
}

# What: compose helpers return early without a stack
# Why: backup and restore must handle damaged installs
# From: Issue #1683 | PR #1858
compose_stack_available() {
    local install_dir="$1" action="${2:-}"
    [[ -f "${install_dir}/docker-compose.yml" ]] && command_available docker && return 0
    # What: with an action text a SKIP line says why
    # Why: a skipped step must say that it was skipped
    # From: Issue #1683 | PR #1858
    [[ -z "${action}" ]] || print_skip "${action}: no docker-compose.yml or no docker for ${install_dir}"
    return 1
}

# What: restarts the stack after backup or restore
# Why: a failed start must not undo a finished backup
# From: Issue #1683 | PR #1858
compose_stack_start() {
    local install_dir="$1" wait="${2:-0}" env_file rc=0
    local -a flags=(-d)
    compose_stack_available "${install_dir}" "Starting the stack" || return 0
    print_step "Starting stack"
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    [[ "${wait}" != 1 ]] || flags+=(--wait-healthy)
    stack_up "${install_dir}" "${env_file}" "${flags[@]}" || rc=$?
    if [[ "${rc}" -eq 3 || ( "${wait}" != 1 && "${rc}" -ne 0 ) ]]; then
        print_warn "docker compose up failed (exit ${rc}); start it with: ${SCRIPT_DIR}/setup.sh compose ${install_dir} up -d"
    fi
    return "${rc}"
}

# What: container ids of stack $1, env $2; $3.. go to ps
# Why: a failed list must not read as "no containers"
# From: Issue #1683
stack_container_ids() {
    stack_compose "$1" "$2" ps "${@:3}" -q || die "Failed to list the containers of $1${3:+ (${*:3})} (exit $?)."
}

# What: stops stack $1 with env $2; $3 ends the error text
# Why: a stack that still runs must never count as stopped
# From: Issue #1683
stop_stack() {
    stack_compose "$1" "$2" stop || die "Failed to stop the stack in $1 (exit $?)${3:-}."
}

# What: notes whether the stack ran, then stops it
# Why: files of a running stack can be torn mid-copy
# From: Issue #1683 | PR #1858
stop_stack_noting_state() {
    local install_dir="$1" env_file running
    compose_stack_available "${install_dir}" "Stopping the stack" || return 0
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    # What: without .env and containers nothing is stopped
    # Why: a new host gets its .env only from the restore
    # From: Issue #1683
    if [[ ! -e "${env_file}" ]]; then
        running=$(containers_of_dir "${install_dir}") || exit $?
        [[ -z "${running}" ]] \
            || die "${env_file} is missing, but ${install_dir} still has containers. Remove them with docker rm -f, then run this again."
        print_skip "Stopping the stack: ${install_dir} has no .env and no containers"
        return 0
    fi
    running=$(stack_container_ids "${install_dir}" "${env_file}") || exit $?
    [[ -z "${running}" ]] || stack_was_running=1
    stack_stopped=1
    print_step "Stopping stack for consistent backup/restore"
    stop_stack "${install_dir}" "${env_file}" "; nothing was copied"
}

# What: runs docker compose config as a dry-run check
# Why: catches invalid config before containers restart
# From: Issue #1683 | PR #1858
validate_compose_config() {
    local install_dir="$1"
    local env_file
    print_step "Validating Docker Compose configuration"
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    stack_compose "${install_dir}" "${env_file}" config --quiet \
        || die "Docker Compose configuration is not valid. The stack was not pulled or restarted."
    print_ok "Docker Compose configuration is valid"
}

# What: the named volumes that carry project label $1
# Why: compose marks its volumes only with this label
# From: Issue #1683 | PR #2017
compose_project_volumes() {
    local -a filters=(--filter "label=com.docker.compose.project=$1")
    # What: optional key $2 picks one volume by its label
    # Why: an old volume can outlive its key in compose
    # From: Issue #1683 | PR #1858
    [[ -z "${2:-}" ]] || filters+=(--filter "label=com.docker.compose.volume=$2")
    docker volume ls "${filters[@]}" --format '{{.Name}}' \
        || die "Failed to list the volumes of compose project $1 (exit $?)."
}

# What: lists volumes of containers and the project label
# Why: compose down removes containers but keeps volumes
# From: Issue #1683 | PR #1858
compose_volume_names() {
    local install_dir="$1" container env_file project containers mounts volumes names=""
    compose_stack_available "${install_dir}" "Listing the Docker volumes" || return 0
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    project=$(compose_config_value "${install_dir}" "${env_file}" --project) || exit $?
    containers=$(stack_container_ids "${install_dir}" "${env_file}" --all) || exit $?
    while IFS= read -r container; do
        [[ -n "${container}" ]] || continue
        mounts=$(docker inspect --format '{{range .Mounts}}{{if eq .Type "volume"}}{{println .Name}}{{end}}{{end}}' "${container}") \
            || die "Failed to read the volumes of container ${container} (exit $?)."
        names+="${mounts}"$'\n'
    done <<< "${containers}"
    volumes=$(compose_project_volumes "${project}") || exit $?
    names+="${volumes}"
    awk 'NF' <<< "${names}" | sort -u
}

# What: copies file or dir $1 to $2 with all attributes
# Why: every kept copy has the owner, mode and time of $1
# From: Issue #1683 | PR #2017
copy_with_attributes() {
    # What: --content copies one file, through any link
    # Why: a .bak must hold the content, not a link to it
    # From: Issue #1683 | PR #2017
    if [[ "$1" = --content ]]; then
        cp -p -- "$2" "$3"
        return
    fi
    local src="$1" dst="$2" parent
    if [[ -d "${src}" ]]; then
        mkdir -p "${dst}" || die "Failed to create ${dst} (exit $?)."
        rsync -aH --numeric-ids "${src}/" "${dst}/"
    else
        parent=$(dirname "${dst}") || exit $?
        mkdir -p "${parent}" || die "Failed to create ${parent} (exit $?)."
        rsync -aH --numeric-ids "${src}" "${dst}"
    fi
}

# What: archives named volumes; cache volume only in full
# Why: cache payloads can be huge; config backups skip them
# From: Issue #1683 | PR #1858
backup_compose_volumes() {
    local install_dir="$1" volume_root="$2" mode="$3" volume env_file cache_volume volumes dir
    compose_stack_available "${install_dir}" "Archiving the Docker volumes" || return 0
    mkdir -p "${volume_root}" || die "Failed to create ${volume_root} (exit $?)."
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    # What: a secondary has no cache volume to leave out
    # Why: its role profile renders neither proxy nor cache
    # From: Issue #1683 | PR #2017
    cache_volume=""
    if ! install_dir_is secondary "${install_dir}"; then
        cache_volume=$(compose_config_value "${install_dir}" "${env_file}" --cache) \
            || die "Cannot resolve the cache volume of ${install_dir} (exit $?)."
    fi
    volumes=$(compose_volume_names "${install_dir}") \
        || die "Cannot list the Docker volumes of ${install_dir} (exit $?)."
    while IFS= read -r volume; do
        [[ -n "${volume}" ]] || continue
        if [[ "${mode}" != "full" && "${volume}" = "${cache_volume}" ]]; then
            print_skip "Cache volume ${volume}: a ${mode} backup leaves it out"
            continue
        fi
        print_ok "Including Docker volume: ${volume}"
        dir=$(volume_dir "${volume}") || exit $?
        tar -C "${dir}" -cpf "${volume_root}/${volume}.tar" . \
            || die "Failed to archive Docker volume ${volume} (exit $?)."
    done <<< "${volumes}"
}

# What: unpacks tar archive $1 into the directory $2
# Why: rights come from the archive, never from the umask
# From: Issue #1683 | PR #2017
unpack_tar() {
    tar -C "$2" -xpf "$1"
}

# What: wipes each volume and replaces it from its archive
# Why: skipping would restore an incomplete stack
# From: Issue #1683 | PR #1858
restore_compose_volumes() {
    local install_dir="$1" volume_root="$2" volume archive archives dir
    if [[ ! -d "${volume_root}" ]]; then
        print_skip "Restoring Docker volumes: the backup holds no docker-volumes directory"
        return 0
    fi
    compose_stack_available "${install_dir}" \
        || die "Backup contains Docker volume payloads, but ${install_dir} has no docker-compose.yml or Docker is not available. Check the restored files and Docker, then restore again."
    archives=$(find "${volume_root}" -maxdepth 1 -type f -name '*.tar') \
        || die "Failed to list the volume archives in ${volume_root} (exit $?)."
    archives=$(sort <<< "${archives}") || exit $?
    while IFS= read -r archive; do
        [[ -n "${archive}" ]] || continue
        volume="$(basename "${archive}" .tar)" || exit $?
        [[ -n "${volume}" ]] || continue
        print_ok "Restoring Docker volume: ${volume}"
        docker volume create "${volume}" \
            || die "Failed to create Docker volume ${volume} (exit $?)."
        dir=$(volume_dir "${volume}") || exit $?
        find "${dir}" -mindepth 1 -delete \
            || die "Failed to empty Docker volume ${volume} (exit $?). Rerun the restore; the archive is unchanged."
        unpack_tar "${archive}" "${dir}" \
            || die "Failed to restore Docker volume ${volume} from ${archive} (exit $?). Rerun the restore; the archive is unchanged."
    done <<< "${archives}"
}

# What: true when both stack dirs are in the channel layout
# Why: <state root>, latest and nightly hold one install
# From: Issue #1683 | PR #1858
is_same_channel_install() {
    local a="$1" b="$2"
    { is_prod_stack_path "${a}" && is_prod_stack_path "${b}"; } || return 1
    is_channel_layout_repo "${a%/"${PROD_STACK_REL}"}" && is_channel_layout_repo "${b%/"${PROD_STACK_REL}"}"
}

# What: "id|compose dir" of each container filters select
# Why: compose records the install dir only in this label
# From: Issue #1683 | PR #2017
container_compose_dirs() {
    local filter
    local -a filters=()
    for filter in "$@"; do filters+=(--filter "${filter}"); done
    docker ps -a "${filters[@]}" \
        --format '{{.ID}}|{{.Label "com.docker.compose.project.working_dir"}}' \
        || die "Failed to list the containers with $* (exit $?)."
}

# What: the containers compose made from dir $1; $2.. filter
# Why: no .env is needed to find them
# From: Issue #1683
containers_of_dir() {
    container_compose_dirs "label=com.docker.compose.project.working_dir=$1" "${@:2}"
}

# What: stops and removes the containers of a stack dir
# Why: volumes stay; no .env is needed to name them
# From: Issue #1683 | PR #2020
remove_containers_of_dir() {
    local rows ids
    local -a list=()
    rows=$(containers_of_dir "$1") || exit $?
    ids=$(cut -d'|' -f1 <<< "${rows}") || { print_error "Failed to read the containers of $1 (exit $?)."; return 1; }
    [[ -n "${ids}" ]] || return 0
    mapfile -t list <<< "${ids}" || return $?
    docker stop "${list[@]}" > /dev/null || { print_error "Failed to stop the containers of $1 (exit $?)."; return 1; }
    docker rm "${list[@]}" > /dev/null || { print_error "Failed to remove the containers of $1 (exit $?)."; return 1; }
}

# What: dies if another install runs project $3
# Why: its containers would stop; the name is shared
# From: Issue #456 | PR #2020
guard_project_is_own() {
    local action="$1" install_dir="$2" project="$3" container working_dir containers
    containers=$(container_compose_dirs "label=com.docker.compose.project=${project}") || exit $?
    while IFS='|' read -r container working_dir; do
        [[ -n "${container}" ]] || continue
        [[ -n "${working_dir}" ]] \
            || die "Refusing to ${action}: container ${container} of compose project '${project}' has no working directory label, so its install cannot be attributed. Remove it with 'docker rm ${container}', then ${action} again."
        working_dir=$(realpath -m "${working_dir}") || exit $?
        # What: root, latest and nightly are one install
        # Why: their stack and data are one; a label may lag
        # From: Issue #1683 | PR #1858
        is_same_channel_install "${working_dir}" "${install_dir}" && continue
        if [[ "${working_dir}" != "${install_dir}" ]]; then
            die "Refusing to ${action} ${install_dir}: compose project '${project}' has containers at ${working_dir}. Both installs share the same Docker-managed volumes because the compose project name is not per-install-dir. Use ${working_dir} instead, or remove its containers first (cd \"${working_dir}\" && docker compose down)."
        fi
    done <<< "${containers}"
}

# What: blocks restore if other installs share the volumes
# Why: project name is fixed, so volumes are shared
# From: Issue #456 | PR #1673
guard_restore_shared_project_volumes() {
    local install_dir="$1" archived_install_dir="$2" project="$3" project_volumes
    if ! command_available docker; then
        print_skip "Shared-volume guard: docker is not available, so no containers can share the volumes"
        return 0
    fi
    guard_project_is_own restore "${install_dir}" "${project}"
    project_volumes=$(compose_project_volumes "${project}") || exit $?
    if [[ "${install_dir}" != "${archived_install_dir}" && -n "${project_volumes}" ]]; then
        die "Refusing to restore: compose project '${project}' still has named Docker volumes on this host, but the backup is being restored into a different install directory (${install_dir} instead of ${archived_install_dir}). After docker compose down, Docker keeps the project label on the volumes but no longer retains a reliable install-dir owner marker, so same-host cross-directory restore would be ownership-ambiguous. Restore into ${archived_install_dir} instead, or remove the existing '${project}' volumes first if they are no longer needed."
    fi
}

# What: records image digests as a rollback reference
# Why: informational only; failures warn, never restore
# From: Issue #1683 | PR #1858
record_image_revisions() {
    local install_dir="$1" output="$2" env_file revisions
    compose_stack_available "${install_dir}" "Recording the image revisions" || return 0
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    if revisions=$(stack_compose "${install_dir}" "${env_file}" images --format json); then
        :
    elif revisions=$(stack_compose "${install_dir}" "${env_file}" images); then
        :
    else
        print_warn "Could not record current image revisions (exit $?)"
        return 0
    fi
    printf '%s\n' "${revisions}" > "${output}" || die "Failed to write ${output} (exit $?)."
}

# What: archive_compressors: best ext, cmd of ext, or exts
# Why: not every host has the best compressor installed
# From: Issue #1683 | PR #1912
archive_compressor() {
    local mode="$1" ext="${2:-}" rows
    local -a row
    rows=$(lancache_sot_list archive_compressors runtime) || exit $?
    if [[ "${mode}" = command ]]; then
        row_value "${ext}" ' ' "${rows}" || die "No compressor for .${ext} archives in runtime.archive_compressors."
        return 0
    fi
    while read -r -a row; do
        [[ ${#row[@]} -gt 0 ]] || continue
        case "${mode}" in
            best) command_available "${row[1]}" || continue; printf '%s\n' "${row[0]}"; return 0 ;;
            exts) printf '.tar.%s\n' "${row[0]}" ;;
            *) ;;
        esac
    done <<< "${rows}"
    [[ "${mode}" != best ]] || die "No compressor of runtime.archive_compressors is installed."
}

# What: archive path $1 with the best compressor's ending
# Why: the ending names the compressor that packs it
# From: Issue #1683
archive_path() {
    local ext
    ext=$(archive_compressor best) || exit $?
    printf '%s.tar.%s\n' "$1" "${ext}"
}

# What: tars one entry through the compressor of <ext>
# Why: bash waits for both ends; no half-written archive
# From: Issue #1683 | PR #1858
write_compressed_tar() {
    local archive="$1" parent="$2" entry="$3" command
    local -a compressor=()
    command=$(archive_compressor command "${archive##*.}") || exit $?
    read -r -a compressor <<< "${command}" || exit $?
    # What: the archive is written like any file, mode 600
    # Why: others must not read secrets in the archive
    # From: Issue #1683 | PR #2017
    write_file_atomically "${archive}" 600 -- _tar_through "${parent}" "${entry}" "${compressor[@]}"
}

# What: one entry as tar, piped through the given command
# Why: write_file_atomically takes one command, not a pipe
# From: Issue #1683 | PR #2017
_tar_through() {
    local parent="$1" entry="$2"
    shift 2
    tar -C "${parent}" -cf - "${entry}" | "$@"
}

# What: starts a stack this run stopped, if it ran before
# Why: in a subshell, so an exit in it skips no resume
# From: Issue #1683 | PR #2017
restart_noted_stack() {
    [[ "${stack_stopped}" = 1 && "${stack_was_running}" = 1 ]] || return 0
    ( compose_stack_start "$1" "$2" )
}

# What: restarts a stopped stack, drops partial output
# Why: any exit must leave the stack as it was found
# From: Issue #1683 | PR #2017
backup_cleanup() {
    local status="$1" complete="$2"
    # What: a lone backup waits for the restart
    # Why: in an update, the update's gate follows
    # From: Issue #1683 | PR #2017
    local wait=0 start_rc=0
    [[ "${complete}" != 1 || "${backup_in_update}" = 1 ]] || wait=1
    restart_noted_stack "${install_dir}" "${wait}" || start_rc=$?
    if [[ "${wait}" = 1 && ( "${start_rc}" -eq 1 || "${start_rc}" -eq 2 ) ]]; then
        print_warn "The backup is complete, but the restarted stack is not healthy; see: ${SCRIPT_DIR}/setup.sh debug ${install_dir}"
    fi
    resume_convergence
    rm -rf "${dest}" || print_error "Failed to remove the unfinished backup ${dest} (exit $?)."
    return "${status}"
}

# What: restarts the stack or keeps it stopped
# Why: a failed restore must not start a partial stack
# From: Issue #1683 | PR #2017
restore_cleanup() {
    local status="$1" complete="$2"
    if [[ "${stack_stopped}" = "1" ]]; then
        if [[ "${complete}" = 1 ]]; then
            if ! restart_noted_stack "${install_dir}" 1; then
                print_error "Files restored, but the restarted stack is not healthy; see: ${SCRIPT_DIR}/setup.sh debug ${install_dir}"
                status=1
            fi
        else
            # What: failure keeps the stack stopped
            # Why: no start on a partial restore
            # From: Issue #1683 | PR #1858
            print_warn "Restore failed; leaving the stack stopped at ${install_dir} for manual recovery."
            print_warn "Investigate the error above, then run: ${SCRIPT_DIR}/setup.sh compose \"${install_dir}\" up -d"
            print_recovery_help "${install_dir}"
        fi
    fi
    # What: a failed restore keeps convergence paused
    # Why: a converge run would start the partial stack
    # From: Issue #1683 | PR #2017
    if [[ "${complete}" != 1 && -n "${CONVERGENCE_PAUSED_BY}" ]]; then
        keep_convergence_paused
    fi
    resume_convergence
    return "${status}"
}

# What: config or full backup; the body is a subshell
# Why: its EXIT trap reads the state; nothing leaks out
# From: Issue #1683 | PR #1858
cmd_backup() (
    mode="config"
    backup_root="${BACKUP_ROOT}"
    install_dir="${DEFAULT_INSTALL_DIR}"
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --full) mode="full"; shift ;;
            --config) mode="config"; shift ;;
            --dest) require_value "$1" "${2:-}"; backup_root="$2"; shift 2 ;;
            *) install_dir="$1"; shift ;;
        esac
    done
    hold_operation_lock backup || exit $?
    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?
    backup_root=$(realpath -m "${backup_root}") || exit $?
    # What: stops unless the stack's .env exists
    # Why: a backup without settings restores no stack
    # From: Issue #1683 | PR #2017
    require_stack_env_file "${install_dir}" > /dev/null
    install_missing_tools tar rsync

    stack_stopped=0
    stack_was_running=0
    stamp=$(utc_stamp) || exit $?
    dest="${backup_root}/${stamp}"
    # What: backup packs with the best present compressor
    # Why: zstd -T0 uses all cores; gzip uses only one
    # From: Issue #1683
    archive=$(archive_path "${backup_root}/${BACKUP_NAME}-${mode}-${stamp}") || exit $?
    mkdir -p "${backup_root}" || die "Failed to create ${backup_root} (exit $?)."
    umask 077 || exit $?
    backup_in_update=0
    begin_stack_change backup backup_cleanup
    # What: true when an outer run paused convergence
    # Why: a backup inside an update leaves its steps to it
    # From: Issue #1683 | PR #2017
    [[ -z "${CONVERGENCE_PAUSED_BY}" || "${CONVERGENCE_PAUSED_BY}" = "${EXIT_FRAME_PID}" ]] || backup_in_update=1
    mkdir -p "${dest}/rootfs" || die "Failed to create ${dest}/rootfs (exit $?)."

    print_step "Creating ${mode} backup"
    manifest=$(backup_manifest "${install_dir}" "${mode}") \
        || die "Cannot list the paths to back up from ${install_dir} (exit $?)."
    sort -u <<< "${manifest}" > "${dest}/manifest.txt" \
        || die "Failed to write ${dest}/manifest.txt (exit $?)."
    while IFS= read -r path; do
        [[ -e "${path}" ]] || continue
        if path_is_inside "${backup_root}" "${path}"; then
            die "Backup destination must not be inside included path: ${path}"
        fi
    done < "${dest}/manifest.txt" || exit $?

    record_image_revisions "${install_dir}" "${dest}/image-revisions.txt"
    # What: a lone backup only stops its own install
    # Why: in an update or migration, the update has checked
    # From: Issue #1683 | PR #2020
    if [[ "${backup_in_update}" != 1 ]] && compose_stack_available "${install_dir}"; then
        env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
        project=$(compose_config_value "${install_dir}" "${env_file}" --project) || exit $?
        guard_project_is_own backup "${install_dir}" "${project}"
    fi
    # What: records whether the stack was running
    # Why: cleanup restarts only a stack that was running
    # From: Issue #1683 | PR #1858
    stop_stack_noting_state "${install_dir}"

    # What: copies every listed path that exists here
    # Why: the manifest also lists paths an install may lack
    # From: Issue #1683 | PR #2017
    while IFS= read -r path; do
        [[ -e "${path}" ]] || continue
        rel="${path#/}"
        copy_with_attributes "${path}" "${dest}/rootfs/${rel}" || die "Failed to back up ${path} (exit $?)."
        print_ok "Included: ${path}"
    done < "${dest}/manifest.txt" || exit $?
    backup_compose_volumes "${install_dir}" "${dest}/docker-volumes" "${mode}"

    cat > "${dest}/README.txt" <<EOF || die "Failed to write ${dest}/README.txt."
LanCache-NG backup created at ${stamp} UTC
Mode: ${mode}
${BACKUP_DIR_LINE}: ${install_dir}

Config backups include text/configuration, Docker named volumes, and runtime databases needed for update rollback.
The cache volume is always excluded from config backups, since it can be very large.
Full backups additionally include cache directories and the cache volume, which can be very large.
Restore with: ./setup.sh restore ${archive} ${install_dir}
EOF
    write_compressed_tar "${archive}" "${backup_root}" "${stamp}" \
        || die "Failed to write ${archive} (exit $?)."
    print_ok "Backup written: ${archive}"
    EXIT_COMPLETE=1
)

# What: name for a kept copy of $1, with purpose $2 and time
# Why: a second run must not write over the first copy
# From: Issue #1683
kept_copy_name() {
    local stamp
    stamp=$(utc_stamp) || exit $?
    printf '%s.pre-%s-%s\n' "$1" "$2" "${stamp}"
}

# What: moves $2 to its kept_copy_name; name goes to ref $1
# Why: nothing an operator wrote is deleted or replaced
# From: Issue #1683
move_aside_into() {
    local -n _aside_ref="$1"
    _aside_ref=$(kept_copy_name "$2" "$3") || exit $?
    mv -- "$2" "${_aside_ref}" || die "Failed to move $2 aside (exit $?)."
}

# What: moves operator files aside that the archive lacks
# Why: compose would mix them into the restored settings
# From: Issue #1683 | PR #1858
restore_move_unarchived_files_aside() {
    local archived_install_root="$1" install_dir="$2" archived_install="$3" manifest="$4" f stale_target settings dir="$2" from="$1" recorded="$3" paths
    paths=$(cat -- "${manifest}") || die "Failed to read ${manifest} (exit $?)."
    # What: a backup with own settings moves others away
    # Why: those in <state root>/secondary would win over it
    # From: Issue #1683 | PR #2017
    settings=$(stack_settings_dir "${install_dir}") || exit $?
    if [[ "${settings}" != "${install_dir}" && -f "${archived_install_root}/.env" ]]; then
        move_aside_into stale_target "${settings}" restore
        print_warn "The backup keeps its settings in ${install_dir}; those of ${settings} are now in ${stale_target}."
    elif [[ "${settings}" != "${install_dir}" ]]; then
        # What: settings outside the stack dir on both sides
        # Why: the archive holds them under the state root
        # From: Issue #1683 | PR #2017
        dir="${settings}"
        from=$(stack_settings_dir "${archived_install_root}") || exit $?
        recorded="${from#"${archived_install_root%"${archived_install}"}"}"
    fi
    for f in "${CHANNEL_STACK_FILES[@]}"; do
        [[ "${f}" != .env && -f "${dir}/${f}" && ! -f "${from}/${f}" ]] || continue
        # What: a manifest without an override says nothing
        # Why: such a backup never looked for the file
        # From: Issue #1683 | PR #2017
        if [[ "${f}" != .env.local ]] && ! list_has "${recorded}/${f}" "${paths}"; then
            print_warn "This backup does not record compose overrides; ${dir}/${f} stays in use. Remove it if it does not belong to the restored stack."
            continue
        fi
        move_aside_into stale_target "${dir}/${f}" restore
        print_warn "The backup has no ${f}, so the ${f} that was here is now ${stale_target}; only the restored settings count."
    done
}

# What: migrates and checks a copy of a stack dir
# Why: bad settings must show before the stack is stopped
# From: Issue #1683 | PR #2017
check_stack_copy() {
    migrate_env_for_update "$1" "$2" check || exit $?
    ! compose_stack_available "$1" || validate_compose_config "$1"
}

# What: checks an unpacked backup; changes only $1
# Why: a bad backup must not stop a running stack
# From: Issue #1683 | PR #2017
check_unpacked_backup() {
    local work="$1" backup_dir="$2" archived_dir="$3" env_file="$4" archive archives f messages keep_tag=1
    local rehearsal="${work}/check/${PROD_STACK_REL}" compose="${archived_dir}/docker-compose.yml"
    local unchanged="Nothing was stopped or changed."
    [[ -r "${backup_dir}/manifest.txt" ]] || die "The backup has no manifest.txt. ${unchanged}"
    [[ -f "${env_file}" ]] || die "The backup has no .env of its stack. ${unchanged}"
    archives=$(find "${backup_dir}" -mindepth 2 -maxdepth 2 -path '*/docker-volumes/*.tar' -type f) \
        || die "Failed to list the volume archives of the backup (exit $?). ${unchanged}"
    if [[ -n "${archives}" ]]; then
        command_available docker || die "The backup holds Docker volumes, but Docker is not available here. ${unchanged}"
        while IFS= read -r archive; do
            tar -tf "${archive}" > /dev/null \
                || die "The volume archive ${archive##*/} in the backup is damaged (exit $?). ${unchanged}"
        done <<< "${archives}"
    fi
    # What: a secondary skips the migration, here and later
    # Why: it would turn the secondary into a primary
    # From: Issue #1683 | PR #2017
    ! install_dir_is secondary "${archived_dir}" || return 0
    if install_dir_is quickstart "${archived_dir}"; then
        keep_tag=0
        compose="${PROD_COMPOSE}"
    fi
    # What: the migration runs on a copy of the settings
    # Why: its checks are the ones the restore ends with
    # From: Issue #1683 | PR #2017
    mkdir -p "${rehearsal}" || die "Failed to create ${rehearsal} (exit $?)."
    for f in "${CHANNEL_STACK_FILES[@]}"; do
        [[ ! -f "${archived_dir}/${f}" ]] || copy_with_attributes --content "${archived_dir}/${f}" "${rehearsal}/${f}" \
            || die "Failed to copy ${f} of the backup (exit $?). ${unchanged}"
    done
    [[ ! -f "${compose}" ]] || copy_with_attributes --content "${compose}" "${rehearsal}/docker-compose.yml" \
        || die "Failed to copy ${compose} (exit $?). ${unchanged}"
    # What: the messages appear only when the check fails
    # Why: the restore itself prints the same warnings again
    # From: Issue #1683 | PR #2017
    messages=$(
        exec 2>&1
        check_stack_copy "${rehearsal}" "${keep_tag}"
    ) || die "The settings in the backup do not give a valid stack; these messages name a test copy of its .env:"$'\n'"${messages}"$'\n'"${unchanged}"
}

# What: stops a stack that did not run before the restore
# Why: the migration starts it; $2 is the migration's exit
# From: Issue #1683 | PR #2017
restore_run_state_after_migration() {
    local install_dir="$1" migrated="$2" was_running="$3" env_file running
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    running=$(stack_container_ids "${install_dir}" "${env_file}") || exit $?
    [[ -n "${running}" ]] || return 0
    if [[ "${was_running}" = 1 ]]; then
        [[ "${migrated}" -eq 0 ]] || stack_stopped=0
        return 0
    fi
    print_warn "The stack did not run before the restore, so it is stopped again."
    stop_stack "${install_dir}" "${env_file}"
}

# What: restores a backup archive; the body is a subshell
# Why: its EXIT trap reads the state; nothing leaks out
# From: Issue #1683 | PR #1858
cmd_restore() (
    archive="${1:-}"
    given_dir=$(realpath -m -- "${2:-${DEFAULT_INSTALL_DIR}}") || exit $?
    install_dir=$(resolve_stack_dir "${given_dir}") || exit $?
    if [[ -z "${archive}" ]]; then
        print_command_help restore >&2 || exit $?
        die "Required argument missing: the backup archive"
    fi
    [[ -f "${archive}" ]] || die "Backup archive not found: ${archive}"
    hold_operation_lock restore || exit $?
    # What: tools of the restore and its convergence step
    # Why: fails before restore mutations on minimal hosts
    # From: Issue #1683 | PR #1858
    install_missing_tools tar rsync
    # What: the program that wrote the archive reads it
    # Why: tar calls it by name to unpack
    # From: Issue #1683 | PR #2017
    unpackers=$(archive_compressor exts) || exit $?
    if list_has ".tar.${archive##*.}" "${unpackers}"; then
        unpacker=$(archive_compressor command "${archive##*.}") || exit $?
        unpacker="${unpacker%% *}"
        install_missing_tools "${unpacker}"
    fi
    install_secret_generator_tools

    stack_stopped=0
    stack_was_running=0
    # What: notes if this host has the units already
    # Why: the quickstart migration writes units in between
    # From: Issue #1683
    had_units=0
    ! host_unit_exists "${STACK_UNIT}" || had_units=1
    on_exit restore_cleanup
    work_path tmp -d
    unpack_tar "${archive}" "${tmp}" || die "Failed to unpack ${archive} (exit $?)."
    # What: find stops at the first rootfs match via -quit
    # Why: avoids SIGPIPE from an early pipe close
    # From: Issue #1377
    root=$(find "${tmp}" -mindepth 2 -maxdepth 2 -type d -name rootfs -print -quit) \
        || die "Failed to search ${tmp} for the archived rootfs (exit $?)."
    [[ -n "${root}" && -d "${root}" ]] || die "Backup archive has no rootfs payload."
    backup_dir=$(dirname "${root}") || exit $?
    archived_install=""
    if [[ -e "${backup_dir}/README.txt" ]]; then
        readme=$(cat -- "${backup_dir}/README.txt") || die "Failed to read ${backup_dir}/README.txt (exit $?)."
        archived_install=$(row_value "${BACKUP_DIR_LINE}" ': ' "${readme}") || archived_install=""
    fi
    archived_install="${archived_install:-${DEFAULT_INSTALL_DIR}}"
    # What: the archived path as recorded; links kept
    # Why: rootfs and manifest.txt hold it; current may move
    # From: Issue #1683 | PR #2017
    archived_install=$(realpath -m -s -- "${archived_install}") \
        || die "Cannot resolve the archived path ${archived_install} (exit $?)."
    archived_here=$(realpath -m -- "${archived_install}") \
        || die "Cannot resolve the archived path ${archived_install} (exit $?)."
    rel_install="${archived_install#/}"
    # What: a v0.3 backup on a new host keeps the given dir
    # Why: its stack lay there; the migration moves it on
    # From: Issue #1683
    restored_env=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    if [[ ! -e "${restored_env}" ]] && install_dir_is quickstart "${root}/${rel_install}"; then
        install_dir="${given_dir}"
    fi
    archived_repo_root=""
    new_repo_root=""
    if install_dir_is prod "${archived_install}" && install_dir_is prod "${install_dir}"; then
        archived_repo_root=$(deploy_prod_repo_root "${archived_install}") || exit $?
        new_repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
    fi

    # What: a v0.4.0 archive's lone .env.local becomes .env
    # Why: restore then puts back .env, the settings file
    # From: Issue #1683 | PR #2017
    archived_env=$(writable_env_file "${root}/${rel_install}") || exit $?
    check_unpacked_backup "${tmp}" "${backup_dir}" "${root}/${rel_install}" "${archived_env}"
    # What: the project of the archived compose, by compose
    # Why: the guard checks it; without docker it is skipped
    # From: Issue #1683 | PR #1858
    archived_project=""
    if command_available docker; then
        archived_project=$(compose_config_value "${root}/${rel_install}" "${archived_env}" --project) || exit $?
    fi
    guard_restore_shared_project_volumes "${install_dir}" "${archived_here}" "${archived_project}"
    # What: refuses a dir that would not find its settings
    # Why: a secondary keeps them beside the channel dirs
    # From: Issue #1683
    archived_settings=$(stack_settings_dir "${root}/${rel_install}") || exit $?
    if [[ "${archived_settings}" != "${root}/${rel_install}" ]]; then
        new_settings=$(secondary_settings_dir "${install_dir}") || exit $?
        [[ "${new_settings}" != "${install_dir}" ]] \
            || die "The backup keeps its settings in ${archived_settings#"${root}"}, and a stack in ${install_dir} does not read them. Put the code in ${archived_install%/"${PROD_STACK_REL}"}, then restore into ${archived_install}. Nothing was changed."
    fi
    keep_tracked_env "${root}/${rel_install}" "${install_dir}"

    # What: no converge run while files and volumes return
    # Why: it would start the stack on a half restore
    # From: Issue #1683 | PR #2017
    pause_convergence

    # What: records whether the stack was running
    # Why: restore restarts only a stack that was running
    # From: Issue #1683 | PR #1858
    stop_stack_noting_state "${install_dir}"

    print_step "Restoring backup"
    if [[ -d "${root}/${rel_install}" ]]; then
        copy_with_attributes "${root}/${rel_install}" "${install_dir}" \
            || die "Failed to restore ${install_dir} (exit $?)."
        # What: moves stale operator files aside first
        # Why: the rewrite must not treat one as archived
        # From: Issue #1683 | PR #1858
        restore_move_unarchived_files_aside "${root}/${rel_install}" "${install_dir}" "${archived_install}" "${backup_dir}/manifest.txt"
        if [[ "${archived_install}" != "${install_dir}" ]]; then
            # What: old path becomes new path, literally
            # Why: regex or sed chars must not skip a line
            # From: Issue #1683 | PR #1858
            ! has_line_break "${archived_install}${install_dir}" \
                || die "Cannot rewrite restored config: an install path contains a line break."
            restored_env=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
            [[ "${restored_env%/*}" = "${install_dir}" ]] || restored_env="${install_dir}/.env"
            [[ ! -f "${restored_env}" ]] \
                || with_env_lock "${restored_env}" replace_literal_in_file "${restored_env}" "${archived_install}" "${install_dir}" || exit $?
            # What: a path in .env.local is only reported
            # Why: that file is the operator's
            # From: Issue #1683 | PR #2017
            if [[ -f "${install_dir}/.env.local" && "${restored_env}" != *.local ]] \
                && yes_no_or_die "${install_dir}/.env.local" grep -qF -- "${archived_install}" "${install_dir}/.env.local"; then
                print_warn "${install_dir}/.env.local still names the old path ${archived_install}; change it there, setup.sh never writes that file."
            fi
        fi
    fi
    while IFS= read -r path; do
        rel="${path#/}"
        if [[ "${path}" = "${archived_install}" || "${path}" = "${archived_install}"/* ]]; then
            continue
        fi
        [[ -e "${root}/${rel}" ]] || continue
        target="/${rel}"
        if [[ -n "${archived_repo_root}" && -n "${new_repo_root}" && "${path}" = "${archived_repo_root}"/* ]]; then
            target="${new_repo_root}${path#"${archived_repo_root}"}"
        fi
        copy_with_attributes "${root}/${rel}" "${target}" || die "Failed to restore ${target} (exit $?)."
    done < "${backup_dir}/manifest.txt" || exit $?
    restore_compose_volumes "${install_dir}" "${backup_dir}/docker-volumes"
    # What: creates the cache dir when the host has none
    # Why: a config backup leaves it out; a mount needs it
    # From: Issue #1683
    if ! install_dir_is secondary "${install_dir}"; then
        restored_env=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
        cache_dir=$(prod_state_dir_for_key CACHE_DIR "${restored_env}") || exit $?
        mkdir -p "${cache_dir}" || die "Failed to create ${cache_dir} (exit $?)."
    fi
    print_ok "Files restored from ${archive}"

    # What: restored quickstart archives move to deploy/prod
    # Why: the old bundle no longer matches this checkout
    # From: Issue #1683 | PR #1858
    if install_dir_is quickstart "${install_dir}"; then
        if ! compose_stack_available "${install_dir}"; then
            stack_stopped=0
            die "Restored a quickstart install, but Docker is not available to migrate it. Install Docker, then run: setup.sh update ${install_dir}"
        fi
        migrated=0
        migrate_quickstart_install "${install_dir}" || migrated=$?
        [[ "${migrated}" -ne 0 ]] || install_dir="${PROD_STACK_DIR}"
        restore_run_state_after_migration "${install_dir}" "${migrated}" "${stack_was_running}"
        [[ "${migrated}" -eq 0 ]] || exit "${migrated}"
    fi

    # What: runs migration and config check in a subshell
    # Why: a die must not skip the stack_stopped reset
    # From: Issue #1683 | PR #1858
    if ! (
        # What: each step's failure ends the subshell
        # Why: the config check must not hide a failed step
        # From: Issue #1683 | PR #1858
        if ! install_dir_is secondary "${install_dir}"; then
            migrate_env_for_update "${install_dir}" 1 || exit $?
            env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
            retire_old_settings "${install_dir}" "${env_file}" || exit $?
        fi
        if compose_stack_available "${install_dir}"; then
            validate_compose_config "${install_dir}"
        else
            print_warn "Docker/compose not available for ${install_dir} -- .env was converged, but compose validation and the stack start were skipped. Install Docker, then run: setup.sh update ${install_dir}"
        fi
    ); then
        stack_stopped=0
        die "Restore could not converge or validate the restored .env. The stack was left stopped instead of starting on an unconverged/invalid configuration. Fix the reported problem, then run: setup.sh update ${install_dir}"
    fi

    # What: a host without units gets them, as install does
    # Why: a restored host must start its stack after a boot
    # From: Issue #1683
    if [[ "${had_units}" = 0 && "${stack_was_running}" = 0 ]] && compose_stack_available "${install_dir}"; then
        # What: current names the restored channel dir
        # Why: the documented commands start through current
        # From: Issue #1683
        repo_root="${install_dir%/"${PROD_STACK_REL}"}"
        link=$(channel_active_link) || exit $?
        if [[ ! -e "${link}" && ! -L "${link}" ]] && is_channel_layout_repo "${repo_root}" \
            && ! is_channel_root_dir "${repo_root}"; then
            set_active_channel_dir "${repo_root}"
        fi
        write_lancache_host_services "${install_dir}"
        env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
        auto_update=$(env_flag AUTO_UPDATE_ENABLED "${env_file}") || exit $?
        start_stack_later "${install_dir}" "${auto_update}"
    fi

    EXIT_COMPLETE=1
)

# What: the top-level usage; $1 names the default dir
# Why: per-command detail lives in its own help block
# From: Issue #1683 | PR #1858
print_usage() {
    local default_dir="${1:-${DEFAULT_INSTALL_DIR}}"
    cat <<EOF || exit $?
LanCache-NG setup

Usage:
  ./setup.sh [command] [install-dir]

Commands:
  install              Run the guided first-time setup. Without a command,
                       setup.sh only prints this help; curl | bash passes
                       the command as: bash -s -- install
  install-requirements
                       Install only the prerequisites, the same for primary
                       and secondary; './setup.sh install-requirements
                       --help' lists them. install and secondary run it on
                       their own.
                       Aliases: install-requirements-primary,
                       install-requirements-secondary.
  list-prompts [answers-file]
                       Introspection mode: reports the exact ordered prompt
                       sequence the install wizard would ask for a given set
                       of answers, without touching the filesystem, network,
                       or Docker. See './setup.sh list-prompts --help'.
  update [install-dir] Update an existing stack. Default dir: ${default_dir}
  auto-update [install-dir]
                       Run the scheduled update check now; the update timer
                       calls it. Default dir: ${default_dir}
  update-ip [install-dir]
                       Change the configured HTTP and HTTPS listener IPs.
                       Default dir: ${default_dir}
  configure-upstream-dns [install-dir]
                       Show, set, change or remove the external DNS server
                       for names LanCache-NG does not know.
                       Default dir: ${default_dir}
  debug [install-dir]  Print diagnostic information for an existing stack.
  compose <install-dir> <compose args>
                       Run docker compose with the files and settings of the
                       stack, for example: compose <install-dir> ps
  create-logs-for-issue [install-dir]
                       Bundle redacted logs/config into an archive to attach
                       to a GitHub bug report.
  secondary [options]  Register and launch a secondary DNS node.
  backup [options]     Create a config-only or full rollback backup.
  restore <archive>    Restore a setup-script backup.
  reset-to-last-known-good-config <service> [install-dir] [snapshot-id]
                       CLI fallback for rolling a service back to a known-good
                       config when the Admin UI itself is unreachable.
                       Supported: stack, kea, dns/pdns (dns/pdns also takes
                       a <zone> argument -- run with --help for the full
                       shape).
  reset-sign-in [install-dir] [--yes]
                       Turn the Admin UI sign-in off after a lockout (asks
                       first); then set a new user name and password in
                       the UI.
  help, --help         Show this compact command list.

Compatibility aliases:
  --reconfigure        Same as update-ip, kept for existing documentation and
                       scripts that already use ./setup.sh --reconfigure.

Tip:
  Run './setup.sh <command> --help' for command-specific help. The main help
  intentionally stays short so it does not flood curl | bash users.
EOF
}

# What: prints one subcommand's usage; nothing if none
# Why: the dispatcher must not take a failure for none
# From: Issue #1683 | PR #1912
print_command_help() {
    local command="$1" rel_rows rel_names sec_rule arch_raw arch_exts

    case "${command}" in
        install)
            rel_rows=$(lancache_release_rows channel) || return $?
            rel_names=$(lines_joined ' ' "${rel_rows}") || return $?
            cat <<EOF
Usage: ./setup.sh install [<channel>]

Runs the guided LanCache-NG installer. The optional channel word
(one of: ${rel_names}) skips the channel prompt.
setup.sh does nothing without a command, so the curl | bash one-liner
passes it: ... | sudo bash -s -- install [<channel>]

The code of the chosen channel goes to its own directory,
${DEFAULT_INSTALL_DIR}/<channel>, at the commit its images fit; the
link ${DEFAULT_INSTALL_DIR}/current names the running one. Set
LANCACHE_SETUP_GIT_REF to a branch, tag or commit (e.g.
LANCACHE_SETUP_GIT_REF=vX.Y.Z) to take that code instead, for example to
try a pre-release branch; the images still follow the channel, and that
code must hold the commit they were built from.

Run from a checkout or a release archive, install takes that code as it is:
it is copied to the channel directory, nothing is downloaded instead. It has
to fit the channel or LANCACHE_IMAGE_TAG; setup.sh stops before any change
if it does not. An install that already runs from its checkout stays there.
EOF
            ;;
        install-requirements)
            cat <<EOF
Usage: ./setup.sh install-requirements

Installs only the prerequisites, then stops:
${REQUIREMENTS_TEXT}.
It starts the Docker daemon and enables it for boot. If Docker's
userland-proxy setting differs from the one LanCache-NG needs, it asks
before it changes the setting and restarts Docker; every container on this
host restarts with it. Primary and secondary need the same set.
./setup.sh install and ./setup.sh secondary run this step on their own, so
it is only needed to prepare a host ahead of time. Later steps add what
only they need: git for the code, argon2 for the Admin UI password.
Must be run as root.

Aliases: install-requirements-primary, install-requirements-secondary.
EOF
            ;;
        list-prompts)
            cat <<EOF
Usage: ./setup.sh list-prompts [answers-file]

Introspection mode: walks the install wizard's real,
current branch logic (the exact same code ./setup.sh install runs) and
prints the ordered prompt sequence it would ask, one per line, as
"PROMPT<TAB>text<TAB>default". Never touches the filesystem, network, or
Docker -- no root required.

[answers-file] is optional: a plain text file with one reply per line, in
the order prompts are expected to be asked. A blank line (or running out of
lines) falls back to that prompt's own default, the same as an operator
pressing Enter. Omitting the file entirely walks the all-defaults path.

Intended consumer: docs/combined-release-and-checklist.md reads the real prompt
sequence from this output instead of hand-encoding it, so a new prompt
cannot silently drift out of sync with the validated install.
EOF
            ;;
        update)
            cat <<EOF
Usage: ./setup.sh update [install-dir]

Updates an existing LanCache-NG installation, pulls fresh container images, and
restarts the stack. If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.

Applies the same ordered, health-gated sequence as auto-update below: the
Admin UI is recreated and verified healthy first, because it writes the
configs the other services start from; then every other service is brought
up and verified, and a failed health check rolls back to the pre-update
backup this command takes automatically.
EOF
            ;;
        auto-update)
            cat <<EOF
Usage: ./setup.sh auto-update [install-dir]

Scheduled entry point, normally invoked by the lancache-auto-update
systemd timer or OpenRC service, not run directly by an operator. Does nothing unless
AUTO_UPDATE_ENABLED=1 in .env AND the resolved release channel has actually
moved to a new image set since the last update -- an unchanged channel is a
silent no-op, not a full pull-and-restart. When it does act, it runs the
exact same ordered, health-gated update as ./setup.sh update. If
[install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        reset-sign-in)
            cat <<EOF
Usage: sudo ./setup.sh reset-sign-in [install-dir] [--yes]

Turns the Admin UI sign-in off when you are locked out. It asks first; only
"y" (or --yes) changes anything. It removes the saved password (hash or
plain text) and restarts the ui container. Afterwards open the Admin UI and
set a new user name and password under General, Sign-in. If .env.local sets
the password, its hash or ALLOW_INSECURE_UI, it stops and changes nothing, because
that file wins; remove the line there first. If [install-dir] is
omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        update-ip)
            cat <<EOF
Usage: ./setup.sh update-ip [install-dir]

Interactively changes the HTTP and HTTPS listener IP addresses for an
existing installation. The stack then restarts through the same health-gated
steps as ./setup.sh update; if it does not become healthy, the previous IPs
are restored. If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.

Compatibility: ./setup.sh --reconfigure still works and runs this command.
EOF
            ;;
        configure-upstream-dns)
            cat <<EOF
Usage: ./setup.sh configure-upstream-dns [install-dir]

Shows the external DNS setting of an existing primary installation and lets
you set, change or remove it. It also asks whether LanCache-NG answers
reverse lookups (PTR) of private networks itself; with Kea as DHCP server
this stays on. The answers are checked while you type, and each DNS server
gets one real query; a server that does not answer is only kept when you
confirm it, and the setting is undone if it still does not answer once
active. The stack then restarts through the same health-gated steps as
./setup.sh update; if it does not become healthy, the previous setting is
restored. If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        debug)
            cat <<EOF
Usage: ./setup.sh debug [install-dir]

Prints container status, recent logs, cache usage, LAN addresses, and health
checks for an existing installation. If [install-dir] is omitted,
${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        create-logs-for-issue)
            cat <<EOF
Usage: ./setup.sh create-logs-for-issue [install-dir] [--dest /output/path]

Bundles docker compose logs/ps/config, a secret-redacted copy of .env, host
facts (Docker/Compose versions, disk space), and known-good-snapshot
directory listings into one compressed, timestamped archive, then prints its
path. Attach that one file to a GitHub bug report instead of manually
running and pasting a series of commands. If [install-dir] is omitted,
${DEFAULT_INSTALL_DIR} is used; the archive is written to ${BACKUP_ROOT}
unless --dest overrides it.

Every credential-shaped value (API keys, TSIG keys, passwords, tokens) is
redacted before compression. This command never uploads or attaches
anything automatically -- review the archive yourself before attaching it.
EOF
            ;;
        secondary)
            sec_rule=$(secondary_name_rule) || return $?
            cat <<EOF
Usage: ./setup.sh secondary --primary <url> --token <token> --name <name> [--listen-ip <ip>] [--listen-ip-https <ip>] [--rotate]

Registers and starts a secondary DNS node on a remote host. The command
creates a local compose directory, writes the secondary .env file, and starts
the container after the primary server returns the required secrets.
Use --rotate in an existing secondary directory to refresh credentials after
the primary changes its TSIG key.
Order: check, ask, then act. The name and the host are checked before any
change: a host that holds a LanCache-NG install (settings, host service or dns
container) stops at once. Then missing requirements are installed. In a
terminal, missing values are asked one by one and checked at once: name,
primary URL, token, the channel the primary runs (as on the primary) and the
DNS IP. Then, as on the primary, the channel's code is cloned and its
setup.sh goes on with these answers: it asks whether the primary has HTTPS
(then the primary's HTTPS IP and a second DNS IP), offers a bind IP not yet
on this host for "ip addr add", and the secondary registers and starts.
--rotate offers the values stored in the secondary's .env, and without a
terminal it uses them; only the token is needed again. Other values in that
.env stay. A primary on another channel than the chosen one stops the run
before this host changes.
LANCACHE_IMAGE_CHANNEL sets the channel without a terminal.

Required arguments:
  --primary <url>    Primary LanCache UI/API URL, for example ${PRIMARY_URL_EXAMPLE}
  --token <token>    Secondary registration token from the primary server.
                     Other users of this host can read it in the process
                     list; without a terminal better set it in the
                     environment as LANCACHE_SECONDARY_TOKEN
  --name <name>      Secondary node name: ${sec_rule}

Optional arguments:
  --listen-ip <ip>   Bind IP for the secondary DNS container (default: detected host LAN IP)
  --listen-ip-https <ip>  Second bind IP for HTTPS clients when the primary has HTTPS (differs from --listen-ip)
  --rotate           Reuse an existing secondary directory and refresh credentials
EOF
            ;;
        backup)
            cat <<EOF
Usage: ./setup.sh backup [--config|--full] [install-dir] [--dest /backup/path]

Creates a timestamped backup archive. Config backups include configuration,
certificates, secrets, runtime databases, and Docker named volumes (excluding
the cache volume), plus image revision metadata. Full backups also include
cache directories and the cache volume, and can be very large.
EOF
            ;;
        restore)
            arch_raw=$(archive_compressor exts) || return $?
            arch_exts=$(lines_joined ' ' "${arch_raw}") || return $?
            cat <<EOF
Usage: ./setup.sh restore <backup archive (${arch_exts})> [install-dir]

Restores a setup-script backup. Files from the archived install directory are
remapped to [install-dir] when it differs from the original path. After
restoring, runs the same .env convergence and Compose validation as
setup.sh update, then starts the stack again if it was running and waits
until it is healthy; a stack that does not become healthy ends the restore
with an error. If convergence or validation fails, the stack is left
stopped instead of starting on an unconverged config; fix the reported
problem and run setup.sh update.

Same-host limitation: the Docker Compose project name comes from the
compose file ("lancache-ng" for every primary), not from install-dir, so two
primary installs on the same host share the same named Docker volumes.
Restoring into a different [install-dir] refuses to proceed if a running
stack elsewhere on this host is still using that project name, to avoid
overwriting its live volumes.
EOF
            ;;
        reset-to-last-known-good-config)
            cat <<EOF
Usage: ./setup.sh reset-to-last-known-good-config <service> [install-dir] [snapshot-id] [--yes]
       ./setup.sh reset-to-last-known-good-config dns|pdns [install-dir] <zone> [snapshot-id] [--yes]

CLI fallback for when the Admin UI itself is unreachable but a service's own
control surface still is. Automates the exact by-hand recovery
sequence docs/README.md section 6.5
documents: list this install's known-good config snapshots for <service> and
apply one -- the given [snapshot-id], or the newest after an explicit
confirmation if omitted -- via that service's own real validate/apply/persist
API, the same sequence the Admin UI's own per-service rollback pages already
run when they ARE reachable.

Supported services:
  stack              Rolls the whole stack back to a saved state
                     (settings, Kea and the zones together) via
                     lancache-ng system snapshot in the ui container.
                     Needs the ui process; it may be unreachable from
                     the browser.
  kea, dhcp          Rolls back Kea's DHCP config via its HTTP control API
                     (config-test -> config-set -> config-write), reading
                     snapshots from KEA_CONFIG_SNAPSHOT_DIR in the
                     KEA_DATA_DIR state dir.
  dns, pdns          Rolls back a PowerDNS zone via lancache-ui in the ui
                     container (PowerDNS API restore; NOTIFY and AXFR
                     reach the secondaries).
                     Unlike Kea, PowerDNS tracks snapshots per zone (each
                     LAN domain and the private reverse zones), so a <zone>
                     argument is required -- omit it to list which zones
                     currently have snapshots instead of guessing one.

--yes, -y     Skip the interactive confirmation prompt (e.g. for scripted use).
              Applying a snapshot always takes effect immediately either way.

If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        *) ;;
    esac
}

# What: names the stack the health functions look at
# Why: dir and env file always change together
# From: Issue #1683
set_health_context() {
    _UPDATE_STACK_DIR="$1"
    _UPDATE_ENV_FILE="$2"
}

# What: container-id lookup for the update project
# Why: an exited one-shot service must still be found
# From: Issue #1683 | PR #1858
service_container_id() {
    stack_container_ids "${_UPDATE_STACK_DIR}" "${_UPDATE_ENV_FILE}" --all "$1"
}

# What: healthy, starting or failed for one service
# Why: failed ends a gate at once; starting may still pass
# From: Issue #1683 | PR #1858
service_container_state() {
    local service="$1"
    local container_id row health status restart_policy exit_code

    # What: lookup includes stopped containers
    # Why: an exited one-shot service must still be found
    # From: Issue #1683 | PR #1858
    container_id=$(service_container_id "${service}") || { printf 'starting\n'; return 0; }
    [[ -n "${container_id}" ]] || { printf 'starting\n'; return 0; }

    # What: Docker's own verdict wins when a check exists
    # Why: unhealthy comes after start_period and retries
    # From: Issue #1683
    row=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.State.Status}} {{.State.ExitCode}} {{.HostConfig.RestartPolicy.Name}}' "${container_id}") \
        || { print_error "Failed to read the state of ${service} (${container_id}, exit $?)."; printf 'starting\n'; return 0; }
    read -r health status exit_code restart_policy <<< "${row}" || exit $?
    case "${health}" in
        healthy) printf 'healthy\n'; return 0 ;;
        unhealthy) printf 'failed\n'; return 0 ;;
        -) ;;
        *) printf 'starting\n'; return 0 ;;
    esac

    # What: an on-failure one-shot may restart; not failed
    # Why: it retries until its peer is up, then exits 0
    # From: Issue #1683 | PR #2017
    [[ "${status}" != restarting || "${restart_policy}" != on-failure ]] \
        || { printf 'starting\n'; return 0; }
    case "${status}" in
        running) printf 'healthy\n'; return 0 ;;
        created) printf 'starting\n'; return 0 ;;
        restarting|dead) printf 'failed\n'; return 0 ;;
        *) ;;
    esac

    # What: a one-shot service passes on exit 0
    # Why: running state never holds for one-shot services
    # From: Issue #1683 | PR #1858
    if [[ "${status}" = "exited" && "${restart_policy}" =~ ^(no|on-failure)$ && "${exit_code}" = "0" ]]; then
        printf 'healthy\n'
    else
        printf 'failed\n'
    fi
}

# What: false while a running container awaits a verdict
# Why: after a Docker restart all health checks start anew
# From: Issue #1683
service_container_settled() {
    local state id running
    state=$(service_container_state "$1") || return 2
    [[ "${state}" = starting ]] || return 0
    id=$(service_container_id "$1") || return 2
    running=$(docker inspect --format '{{.State.Running}}' "${id}") || return 2
    [[ "${running}" != true ]]
}

# What: true while service $1 is healthy
# Why: a starting service must not count as healthy
# From: Issue #1683
service_container_is_healthy() {
    local state
    state=$(service_container_state "$1") || return $?
    [[ "${state}" = healthy ]]
}

# What: bare TCP connect to ip:port, no HTTP request sent
# Why: reachability alone, apart from the /healthz answer
# From: Issue #1683 | PR #1858
_tcp_port_reachable() {
    local ip="$1" port="$2" err target rc=0
    err=$(timeout 5 bash -c "exec 3<>\"/dev/tcp/\$1/\$2\"" _ "${ip}" "${port}" 2>&1) || rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        target=$(host_port "${ip}" "${port}") || exit $?
        print_error "Functional check failed: TCP connect to ${target} (exit ${rc}): ${err}"
        return 1
    fi
}

# What: true if docker port lists the given host binding
# Why: the binding must belong to this proxy container
# From: Issue #1683 | PR #1858
_proxy_container_publishes_port() {
    local container_id="$1" ip="$2" port="$3" binding bindings form
    bindings=$(docker port "${container_id}" "${port}/tcp") || return 1
    while IFS= read -r binding; do
        [[ "${binding##*:}" = "${port}" ]] || continue
        bind_address_form form "${binding%:*}"
        ! bind_covers_ip "${form}" "${ip}" || return 0
    done <<< "${bindings}"
    return 1
}

# What: checks port, proxy binding and /healthz of one IP
# Why: an open port may belong to another container
# From: Issue #849
_verify_healthz_endpoint() {
    local proxy_svc="$1" ip="$2" proxy_container_id port target

    port=$(prod_env_default PROXY_HTTP_PORT) || exit $?
    _tcp_port_reachable "${ip}" "${port}" || return 1

    proxy_container_id=$(service_container_id "${proxy_svc}") || return 1
    if [[ -z "${proxy_container_id}" ]]; then
        print_error "Functional check failed: no running '${proxy_svc}' container to probe /healthz through"
        return 1
    fi

    if ! _proxy_container_publishes_port "${proxy_container_id}" "${ip}" "${port}"; then
        target=$(host_port "${ip}" "${port}") || exit $?
        print_error "Functional check failed: the '${proxy_svc}' container's own Docker port binding does not include ${target} -- the published port may be mapped to a different service"
        return 1
    fi

    local health_url health_answer
    health_url=$(prod_env_default PROXY_HEALTH_URL) || exit $?
    if ! health_answer=$(docker exec "${proxy_container_id}" curl "${CURL_LIMITS[@]}" -sSf "${health_url}" 2>&1); then
        print_error "Functional check failed: ${health_url} inside the proxy container: ${health_answer}"
        return 1
    fi
    print_ok "${health_url} inside the proxy container answered: ${health_answer}"
    return 0
}

# What: host IPs where service $3 of stack $1 binds $5/$4
# Why: compose owns the binds of primary and secondary
# From: Issue #1683 | PR #2017
service_published_ips() {
    compose_config_value "$1" "$2" \
        "[.services[\$svc].ports[]? | select(.protocol == \$proto and (.published | tostring) == \$port and (.host_ip // \"\") != \"\") | .host_ip] | unique | .[]" \
        --arg svc "$3" --arg proto "$4" --arg port "$5"
}

# What: $1 = host IPs of port $5 to probe; empty: skipped
# Why: a stopped or absent service must not fail the gate
# From: Issue #1683
_probe_ips_into() {
    local -n _pi_ref="$1"
    local label="$2" svc="$3"
    _pi_ref=""
    if ! list_has "${svc}" "${stack_svcs[@]}"; then
        print_skip "${label} probe: ${svc} is not part of this check"
        return 0
    fi
    if ! list_has "${svc}" "${probe[@]}"; then
        print_skip "${label} probe: ${svc} is in SERVICES_STOPPED"
        return 0
    fi
    _pi_ref=$(service_published_ips "${_UPDATE_STACK_DIR}" "${_UPDATE_ENV_FILE}" "${svc}" "$4" "$5") || return 1
    [[ -n "${_pi_ref}" ]] \
        || { print_error "Functional check failed: ${svc} publishes port $5 on no host IP"; return 1; }
}

# What: functional checks: proxy /healthz and DNS query
# Why: healthy alone does not prove a real answer
# From: Issue #1683 | PR #1858
verify_stack_functional_health() {
    local test_fqdn resolved proxy_svc dns_svc port ips ip
    local -a probe=() stack_svcs=()

    # What: only services that should run are probed
    # Why: a service the user stopped must not fail the gate
    # From: Issue #1683
    proxy_svc=$(prod_env_default PROXY_SERVICE) || exit $?
    dns_svc=$(prod_env_default DNS_SERVICE) || exit $?
    wanted_stack_services probe "${_UPDATE_ENV_FILE}" "${proxy_svc}" "${dns_svc}"
    # What: probes only given services, else the stack's
    # Why: ui step: not the old proxy; secondary: no proxy
    # From: Issue #1683 | PR #2020
    if (( $# > 0 )); then
        stack_svcs=("$@")
    else
        stack_services_into stack_svcs "${_UPDATE_STACK_DIR}" "${_UPDATE_ENV_FILE}" || {
            print_error "Failed to list the services in ${_UPDATE_STACK_DIR} (exit $?)."
            return 1
        }
    fi

    port=$(prod_env_default PROXY_HTTP_PORT) || exit $?
    _probe_ips_into ips Proxy "${proxy_svc}" tcp "${port}" || return 1
    for ip in ${ips}; do
        _verify_healthz_endpoint "${proxy_svc}" "${ip}" || return 1
    done

    # What: dig an exact, non-wildcard cdn-domains.txt host
    # Why: wildcard-only RPZ entries never match their apex
    # From: Issue #1149 | PR #1150
    test_fqdn=$(prod_env_default SETUP_DNS_PROBE_NAME) || exit $?
    port=$(prod_env_default DNS_PORT) || exit $?
    _probe_ips_into ips DNS "${dns_svc}" udp "${port}" || return 1
    if [[ -n "${ips}" ]]; then
        if ! command_available dig; then
            print_error "Functional check failed: the DNS resolution probe requires 'dig', which is not installed"
            return 1
        fi
        for ip in ${ips}; do
            if ! resolved=$(dns_short_answer "${ip}" "" A "${test_fqdn}"); then
                print_error "Functional check failed: DNS did not resolve ${test_fqdn} via ${ip}: ${resolved}"
                return 1
            fi
        done
    fi

    return 0
}

# What: records pre-change health of every stack service
# Why: a service broken before must not block the update
# From: Issue #1683 | PR #1858
capture_stack_health_baseline() {
    local -a services=()
    local svc container_id sample healthy_streak samples interval wait rc
    # What: the tools of the gate that follows the change
    # Why: a v0.3 host has no dig; its move would roll back
    # From: Issue #1683
    install_health_gate_tools
    set_health_context "$1" "$2"
    stack_services_into services "$1" "$2" \
        || die "Cannot list the services of $1 (exit $?); nothing was changed."

    # What: sample count and interval from the SOT defaults
    # Why: one healthy read can hit a crash-loop window
    # From: Issue #1683 | PR #1858
    samples=$(prod_env_default SETUP_HEALTH_BASELINE_SAMPLES) || exit $?
    interval=$(prod_env_default SETUP_HEALTH_BASELINE_INTERVAL_SECONDS) || exit $?
    wait=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    _UPDATE_HEALTH_BASELINE=()
    for svc in "${services[@]}"; do
        container_id=$(service_container_id "${svc}") \
            || die "Cannot capture the health baseline of ${svc} (exit $?); nothing was changed."
        if [[ -z "${container_id}" ]]; then
            # What: no old container; left out of baseline
            # Why: new services must become healthy
            # From: Issue #1683 | PR #1858
            continue
        fi

        # What: past the limit it counts as unhealthy
        # Why: a check that hangs must not stop updates
        # From: Issue #1683
        rc=0
        poll_until "${wait}" "${interval}" service_container_settled "${svc}" || rc=$?
        (( rc < 2 )) || die "Cannot read the state of ${svc}; nothing was changed."

        healthy_streak=1
        for (( sample = 0; sample < samples; sample++ )); do
            if ! service_container_is_healthy "${svc}"; then
                healthy_streak=0
                break
            fi
            if (( sample < samples - 1 )); then
                sleep "${interval}" || exit $?
            fi
        done
        _UPDATE_HEALTH_BASELINE["${svc}"]="${healthy_streak}"
    done
}

# What: the services of $@ that should run
# Why: SERVICES_STOPPED and dhcp in mode off stay down
# From: Issue #1683 | PR #2017
wanted_stack_services() {
    local -n _wait_ref="$1"
    local env_file="$2"
    shift 2
    local dhcp_svc dhcp_mode stopped svc
    local -a stopped_list=()

    dhcp_svc=$(prod_env_default DHCP_SERVICE) || exit $?
    dhcp_mode=$(env_or_sot_default DHCP_MODE "${env_file}") || exit $?
    stopped=$(get_env_var SERVICES_STOPPED "${env_file}") || exit $?
    list_items_into stopped_list "${stopped}"
    _wait_ref=()
    for svc in "$@"; do
        [[ "${dhcp_mode}" = "off" && "${svc}" = "${dhcp_svc}" ]] && continue
        ! list_has "${svc}" "${stopped_list[@]}" || continue
        _wait_ref+=("${svc}")
    done
}

# What: polls health and functional probe until timeout
# Why: pre-update unhealthy services do not block the update
# From: Issue #1683 | PR #1858
wait_for_stack_health() {
    local timeout_seconds="$1"
    shift
    local -a services=()
    local interval_seconds start svc
    local -a regressed_services=() pre_existing_unhealthy_services=() failed_services=()

    interval_seconds=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    wanted_stack_services services "${_UPDATE_ENV_FILE}" "$@"
    # What: the limit counts wall time, as in docker waits
    # Why: each round takes seconds; sleeps alone stretch it
    # From: Issue #1683
    start=${SECONDS}
    poll_until "${timeout_seconds}" "${interval_seconds}" _stack_health_round && return 0

    if (( ${#regressed_services[@]} > 0 )); then
        print_error "Service(s) not healthy after this start: ${regressed_services[*]}"
        # What: dumps each unhealthy service's recent logs
        # Why: the operator needs the cause
        # From: Issue #1683 | PR #1858
        local log_lines
        log_lines=$(prod_env_default SETUP_REGRESSION_LOG_LINES) || exit $?
        for svc in "${regressed_services[@]}"; do
            local container_id
            # What: no container is only a warning here
            # Why: a missing log must not abort the update
            # From: Issue #1683 | PR #1858
            if container_id=$(service_container_id "${svc}") && [[ -n "${container_id}" ]]; then
                print_warn "Last ${log_lines} log lines for unhealthy service '${svc}' (container ${container_id}):"
                docker logs --tail "${log_lines}" "${container_id}" 2>&1 | sed 's/^/    /' || print_warn "Could not retrieve logs for '${svc}' (container may already be gone)."
            else
                print_warn "No container found for unhealthy service '${svc}'; cannot dump its logs."
            fi
        done
    fi
    return 1
}

# What: one round of wait_for_stack_health over its lists
# Why: the error must name every failed service, not one
# From: Issue #1683 | PR #1858
_stack_health_round() {
    local all_healthy=1 state baseline
    regressed_services=()
    pre_existing_unhealthy_services=()
    failed_services=()
    for svc in "${services[@]}"; do
        state=$(service_container_state "${svc}") || state=starting
        [[ "${state}" != healthy ]] || continue
        baseline="${_UPDATE_HEALTH_BASELINE[${svc}]-1}"
        if [[ "${baseline}" = "1" ]]; then
            all_healthy=0
            regressed_services+=("${svc}")
            [[ "${state}" != failed ]] || failed_services+=("${svc}")
        else
            pre_existing_unhealthy_services+=("${svc}")
        fi
    done
    if [[ "${all_healthy}" = "1" ]] && verify_stack_functional_health "${services[@]}"; then
        if (( ${#pre_existing_unhealthy_services[@]} > 0 )); then
            print_warn "Proceeding despite service(s) unhealthy before this update started too (not a regression this update caused, so not blocking it): ${pre_existing_unhealthy_services[*]}"
        fi
        return 0
    fi
    # What: a service Docker marks failed ends the wait
    # Why: waiting on keeps a broken stack running
    # From: Issue #1683
    if (( ${#failed_services[@]} > 0 )); then
        print_error "Docker reports ${failed_services[*]} as unhealthy or stopped after $((SECONDS - start)) s; the gate ends now."
        return 2
    fi
    return 1
}

# What: waits for a stack whose services all started at once
# Why: services and ui limits add up; rc 2 = no service list
# From: Issue #1683 | PR #2017
wait_for_whole_stack() {
    local stack_dir="$1" env_file="$2" wait_services wait_ui
    local -a started_services=()
    set_health_context "${stack_dir}" "${env_file}"
    wait_services=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    wait_ui=$(prod_env_default SETUP_HEALTH_WAIT_UI_SECONDS) || exit $?
    stack_services_into started_services "${stack_dir}" "${env_file}" \
        || { print_error "Failed to list the services in ${stack_dir} (exit $?)."; return 2; }
    wait_for_stack_health "$((wait_services + wait_ui))" "${started_services[@]}"
}

# What: the update's health gate after a first start
# Why: a started container does not answer yet
# From: Issue #1683 | PR #1980
started_stack_health_gate() {
    local rc=0
    print_step "Waiting for healthy containers"
    wait_for_whole_stack "$1" "$2" || rc=$?
    [[ "${rc}" -ne 2 ]] || die "Cannot check the stack in $1 without its service list."
    if [[ "${rc}" -eq 0 ]]; then
        print_ok "All containers are healthy"
        return 0
    fi
    print_warn "See: ${SCRIPT_DIR}/setup.sh debug, or docker logs <container>"
    return 1
}

# What: restores the newest pre-update config backup
# Why: reuses cmd_restore instead of a second rollback path
# From: Issue #1683 | PR #1858
rollback_stack_update() {
    local install_dir="$1"
    local backup_root="${BACKUP_ROOT}"
    local latest_backup="" backups sorted_backups code="${SCRIPT_DIR}"

    if [[ -d "${backup_root}" ]]; then
        # What: skips .partial files of older setup.sh
        # Why: an unfinished archive cannot be restored
        # From: Issue #1683 | PR #2017
        if ! backups=$(find "${backup_root}" -maxdepth 1 -name "${BACKUP_NAME}-config-*.tar.*" ! -name '*.partial' -print); then
            print_error "Failed to list the backups under ${backup_root}; cannot roll back automatically."
            return 1
        fi
        sorted_backups=$(sort <<< "${backups}") \
            || die "Failed to sort the backups under ${backup_root} (exit $?)."
        latest_backup="${sorted_backups##*$'\n'}"
    fi
    if [[ -z "${latest_backup}" ]]; then
        print_error "No pre-update backup archive found under ${backup_root}; cannot roll back automatically."
        return 1
    fi

    # What: a channel switch goes back by the current link
    # Why: the backup belongs to the code in the old dir
    # From: Issue #1683 | PR #1858
    if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]]; then
        local link f
        # What: the new containers go before the restore
        # Why: old code takes them for another install
        # From: Issue #1683 | PR #2020
        remove_containers_of_dir "${install_dir}" || return 1
        if is_channel_root_dir "${LANCACHE_UPDATE_SWITCHED_FROM}"; then
            link=$(channel_active_link) || exit $?
            rm -f -- "${link}" || { print_error "Failed to remove ${link} (exit $?)."; return 1; }
        else
            # What: the setter's die ends only this subshell
            # Why: the caller still prints how to recover
            # From: Issue #1683 | PR #2017
            ( set_active_channel_dir "${LANCACHE_UPDATE_SWITCHED_FROM}" ) || return 1
        fi
        print_warn "Code of the stack is ${LANCACHE_UPDATE_SWITCHED_FROM} again"
        # What: the copied stack files leave the new dir
        # Why: one copy of credentials; a switch recopies
        # From: Issue #1683 | PR #1858
        remove_stack_settings "${LANCACHE_UPDATE_REPO}/${PROD_STACK_REL}" || return 1
        install_dir="${LANCACHE_UPDATE_FROM_INSTALL}"
        code="${LANCACHE_UPDATE_SWITCHED_FROM}"
    # What: the checkout returns to its pre-update revision
    # Why: old config on new compose would be a mixed stack
    # From: Issue #1683 | PR #1858
    elif [[ -n "${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        # What: no branch = a detached fixed-tag checkout
        # Why: -B needs a name; --detach restores it
        # From: Issue #1683 | PR #1858
        local -a back=(-B "${LANCACHE_UPDATE_BRANCH:-}")
        [[ -n "${LANCACHE_UPDATE_BRANCH:-}" ]] || back=(--detach)
        git -C "${LANCACHE_UPDATE_REPO}" checkout -q -f "${back[@]}" "${LANCACHE_UPDATE_OLD_SHA}" \
            || { print_error "Failed to return ${LANCACHE_UPDATE_REPO} to ${LANCACHE_UPDATE_OLD_SHA} (exit $?)."; return 1; }
        print_warn "Returned ${LANCACHE_UPDATE_REPO} to ${LANCACHE_UPDATE_OLD_SHA}"
        code="${LANCACHE_UPDATE_REPO}"
    fi
    print_warn "Rolling back to pre-update backup: ${latest_backup}"
    # What: the restored .env alone names the images
    # Why: values given for the update outrank it in a child
    # From: Issue #1683 | PR #2020
    unset "${STACK_COMPOSE_UNSET_NAMES[@]}" LANCACHE_CHANNEL_PINS
    # What: the old code restores its stack and waits for it
    # Why: its compose needs its own SOT, not this script's
    # From: Issue #1683 | PR #2020
    if env -u LANCACHE_UPDATE_RESUMED bash "${code}/setup.sh" restore "${latest_backup}" "${install_dir}"; then
        # What: the restored .env names the old channel
        # Why: the backup holds the asked one, not the run
        # From: Issue #1683 | PR #1858
        if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]] && ! is_channel_root_dir "${LANCACHE_UPDATE_SWITCHED_FROM}"; then
            local old_channel="${LANCACHE_UPDATE_SWITCHED_FROM##*/}"
            f=$(runtime_env_file_for_install_dir "${install_dir}") \
                || { print_error "Cannot resolve the env file of ${install_dir} (exit $?)."; return 1; }
            [[ ! -f "${f}" ]] || set_env_key LANCACHE_IMAGE_CHANNEL "${old_channel}" "${f}" \
                || { print_error "Failed to set LANCACHE_IMAGE_CHANNEL in ${f} (exit $?)."; return 1; }
            print_warn "LANCACHE_IMAGE_CHANNEL is ${old_channel} again; set it anew and run update to retry the switch"
        fi
        # What: old stack must be healthy before success
        # Why: no success message while containers are down
        # From: Issue #1683 | PR #1991
        local restored_env STACK_SETUP_SH="${code}/setup.sh"
        restored_env=$(runtime_env_file_for_install_dir "${install_dir}") \
            || { print_error "Cannot resolve the env file of ${install_dir} (exit $?)."; return 1; }
        if ! wait_for_whole_stack "${install_dir}" "${restored_env}"; then
            print_error "Rollback restored the files, but the stack is not healthy; start it with: ${code}/setup.sh compose ${install_dir} up -d"
            return 1
        fi
        print_ok "Rollback completed; stack restored to its pre-update state."
        return 0
    fi
    print_error "Rollback itself failed; inspect ${latest_backup} and ${install_dir} directly."
    return 1
}

# What: runs rollback $@ and marks it until it succeeded
# Why: after an abort in it convergence must stay paused
# From: Issue #1683 | PR #2017
run_rollback() {
    ROLLBACK_RUNS=1
    "$@" || return $?
    rollback_is_over
}

# What: no way back runs any more
# Why: the exit handler starts the timer only then
# From: Issue #1683
rollback_is_over() {
    ROLLBACK_RUNS=0
}

# What: starts the Admin UI with the .env as it is now
# Why: it reads the .env at start; up -d alone may keep it
# From: Issue #1683
start_admin_ui() {
    local ui_svc
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    stack_up "$1" "$2" -d --force-recreate "${ui_svc}"
}

# What: UI first, then the rest; gated; rollback on fail
# Why: the ui writes the configs the others wait for
# From: Issue #1683 | PR #2020
apply_stack_update_ordered() {
    local install_dir="$1"
    local -a all_services other_services rollback=("${@:2}")
    [[ "${#rollback[@]}" -gt 0 ]] || rollback=(rollback_stack_update "${install_dir}")
    local svc wait_services wait_ui ui_svc

    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    wait_services=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    wait_ui=$(prod_env_default SETUP_HEALTH_WAIT_UI_SECONDS) || exit $?
    stack_services_into all_services "${install_dir}" "${_UPDATE_ENV_FILE}" \
        || die "Cannot list the services of ${install_dir} (exit $?); nothing was started."
    other_services=()
    for svc in "${all_services[@]}"; do
        [[ "${svc}" = "${ui_svc}" ]] && continue
        other_services+=("${svc}")
    done
    # What: fails closed if no other service exists
    # Why: empty args would make compose start every service
    # From: Issue #1683 | PR #2020
    (( ${#other_services[@]} > 0 )) \
        || die "Only the Admin UI is in this compose configuration; nothing was started."
    # What: from here on a stop rolls back a migration only
    # Why: its old services are down, those of an update run
    # From: Issue #1683 | PR #2017
    [[ "${EXIT_HANDLER}" != rollback_stopped_update || $# -gt 1 ]] || on_exit resume_convergence_at_exit

    # What: old services stop with the second step
    # Why: DNS answers on until the new configs are written
    # From: Issue #1683 | PR #2020
    if stack_update_step "Starting Admin UI (first)" "Failed to start the Admin UI." \
            start_admin_ui "${install_dir}" "${_UPDATE_ENV_FILE}" \
        && stack_update_step "Verifying the Admin UI is healthy" "Admin UI did not become healthy in time." \
            wait_for_stack_health "${wait_ui}" "${ui_svc}" \
        && stack_update_step "Starting the other services" "Failed to start the other services." \
            stack_up "${install_dir}" "${_UPDATE_ENV_FILE}" -d --remove-orphans "${other_services[@]}" \
        && stack_update_step "Verifying the whole stack is healthy" "The stack did not become healthy in time." \
            wait_for_stack_health "${wait_services}" "${all_services[@]}"; then
        print_ok "Health check passed: no service got worse"
        return 0
    fi
    # What: 1 = rolled back, 2 = the rollback failed too
    # Why: callers must not claim a rollback that failed
    # From: Issue #1683 | PR #1858
    run_rollback "${rollback[@]}" || return 2
    return 1
}

# What: one update step: banner, run, message on failure
# Why: the operator must see which step failed
# From: Issue #1683 | PR #1858
stack_update_step() {
    local banner="$1" failure="$2" rc=0
    shift 2
    print_step "${banner}"
    # What: the step runs in a subshell
    # Why: a die inside a step must reach the rollback path
    # From: Issue #1683 | PR #1858
    ( "$@" ) || rc=$?
    [[ "${rc}" -ne 0 ]] || return 0
    print_error "${failure} (exit ${rc})"
    return 1
}

# What: branch of a checkout; empty when detached
# Why: a detached checkout may move, a named one may not
# From: Issue #1683 | PR #1858
checkout_branch_name() {
    local repo_dir="$1" branch="" rc=0
    branch=$(git -C "${repo_dir}" symbolic-ref --quiet --short HEAD) || rc=$?
    [[ "${rc}" -le 1 ]] || die "Failed to read the branch of ${repo_dir} (exit ${rc})."
    printf '%s\n' "${branch}"
}

# What: clones the code into dir $1, from local repo $2
# Why: a local source works without a second download
# From: Issue #1683 | PR #2017
clone_code() {
    local dir="$1" source="${2:-}" url="${LANCACHE_REPO_URL}.git"
    if [[ -z "${source}" ]]; then
        git clone "${url}" "${dir}"
        return
    fi
    # What: own objects; origin names the project again
    # Why: an update follows origin, not the first source
    # From: Issue #1683 | PR #2017
    git clone --no-hardlinks "${source}" "${dir}" \
        && git -C "${dir}" remote remove origin \
        && git -C "${dir}" remote add origin "${url}"
}

# What: branch of checkout $1 if no channel branch
# Why: a branch the operator chose is never moved
# From: Issue #1683 | PR #2017
checkout_own_branch() {
    local branch
    branch=$(checkout_branch_name "$1") || exit $?
    [[ -z "${branch}" ]] || is_channel_branch "${branch}" || printf '%s\n' "${branch}"
}

# What: the commit that name $2 stands for in checkout $1
# Why: a name that git cannot read ends the run
# From: Issue #1683
commit_of_ref() {
    git -C "$1" rev-parse --verify "$2^{commit}" || die "Failed to read $2 of $1 (exit $?)."
}

# What: the commit a checkout stands on
# Why: a move compares the commit before and after it
# From: Issue #1683 | PR #2017
checkout_head() {
    commit_of_ref "$1" HEAD
}

# What: the code ref a checkout moves to; empty = stays
# Why: code the operator changed or chose must not move
# From: Issue #1683 | PR #1858
channel_checkout_target() {
    local repo_dir="$1" channel="$2" tag="$3" branch target changes
    if [[ ! -e "${repo_dir}/.git" ]]; then
        print_ok "${repo_dir} is not a git checkout; its files stay as they are" >&2
        return 0
    fi
    branch=$(checkout_own_branch "${repo_dir}") || exit $?
    # What: a branch outside the channel branches stays
    # Why: the operator chose that revision (AG-OP-009)
    # From: Issue #1683 | PR #1858
    if [[ -n "${branch}" ]]; then
        print_warn "Checkout ${repo_dir} is on ${branch}, no channel branch; repository not updated." >&2
        return 0
    fi
    target=$(lancache_channel_code_ref "${channel}" "${tag}") || exit $?
    # What: config/prod edits do not hold the code back
    # Why: the update moves them before it moves the code
    # From: Issue #1683 | PR #2020
    changes=$(git_tracked_changes "${repo_dir}" ':!config/prod/*.env') || exit $?
    if [[ -n "${changes}" ]]; then
        print_warn "Checkout ${repo_dir} has local changes; repository not updated:"$'\n'"${changes}" >&2
        return 0
    fi
    printf '%s\n' "${target}"
}

# What: <state root>/<pointer>: one code dir per channel
# Why: a rollback needs the old channel's code still there
# From: Issue #1683 | PR #1858
channel_code_dir() {
    local pointer
    pointer=$(lancache_stack_pointer_channel_for "$1") || exit $?
    printf '%s/%s\n' "${DEFAULT_INSTALL_DIR}" "${pointer}"
}

# What: $1 = settings files of dir $2; $3 = its env file
# Why: a .env that is a template is no setting of the stack
# From: Issue #1683 | PR #2020
settings_files_into() {
    local -n _sf_ref="$1"
    local _sf_name
    _sf_ref=()
    for _sf_name in "${CHANNEL_STACK_FILES[@]}"; do
        [[ "${_sf_name}" != .env || "$3" = "$2/.env" ]] || continue
        _sf_ref+=("${_sf_name}")
    done
}

# What: <state root>/current links the running channel dir
# Why: units and default commands follow it on a switch
# From: Issue #1683 | PR #1858
channel_active_link() {
    printf '%s/%s\n' "${DEFAULT_INSTALL_DIR}" "${CHANNEL_LINK_NAME}"
}

# What: the stack dir of the active channel
# Why: units name it, so a channel switch needs no rewrite
# From: Issue #1683 | PR #2017
channel_active_stack() {
    local link
    link=$(channel_active_link) || exit $?
    printf '%s/%s\n' "${link}" "${PROD_STACK_REL}"
}

# What: true when a dir is the state root itself
# Why: an old install has its code right in it
# From: Issue #1683 | PR #1858
is_channel_root_dir() {
    local real_dir real_root
    real_dir=$(realpath -m "$1") || exit $?
    real_root=$(realpath -m "${DEFAULT_INSTALL_DIR}") || exit $?
    [[ "${real_dir}" = "${real_root}" ]]
}

# What: true for the state root or one of its channel dirs
# Why: only that layout moves between channel dirs
# From: Issue #1683 | PR #1858
is_channel_layout_repo() {
    local repo pointers
    ! is_channel_root_dir "$1" || return 0
    repo=$(realpath -m "$1") || exit $?
    is_channel_root_dir "${repo%/*}/" || return 1
    pointers=$(lancache_release_rows channel) || exit $?
    list_has "${repo##*/}" "${pointers}"
}

# What: clones or moves a channel dir to its code ref
# Why: a dir without git could hold someone else's files
# From: Issue #1683 | PR #1858
ensure_channel_checkout() {
    local dir="$1" target="$2" channel="${3:-}"
    if [[ ! -e "${dir}/.git" ]]; then
        [[ ! -e "${dir}" ]] || die "${dir} exists but is no git checkout; move it away, then rerun setup.sh."
        mkdir -p "${dir%/*}" || die "Failed to create ${dir%/*} (exit $?)."
        clone_code "${dir}" || die "Failed to clone into ${dir} (exit $?)."
    fi
    sync_repo_to_code_ref "${dir}" "${target}" "${channel}"
}

# What: points <state root>/current at one channel dir
# Why: one place says which channel's code runs
# From: Issue #1683 | PR #1858
set_active_channel_dir() {
    local dir="$1" link
    link=$(channel_active_link) || exit $?
    ln -sfn "${dir##*/}" "${link}" || die "Failed to point ${link} at ${dir} (exit $?)."
    write_top_setup_sh || exit $?
}

# What: turns current to the new channel before the start
# Why: older setup.sh looks for this name in the new code
# From: Issue #1683 | PR #2017
turn_current_when_ready() {
    [[ -z "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]] || set_active_channel_dir "${LANCACHE_UPDATE_REPO}"
}

# What: <state root>/setup.sh starts current/setup.sh
# Why: older code does not find its SOT through a link
# From: Issue #1683
write_top_setup_sh() {
    local top="${DEFAULT_INSTALL_DIR}/setup.sh" link
    link=$(channel_active_link) || exit $?
    [[ -L "${link}" && ( -L "${top}" || ! -e "${top}" ) ]] || return 0
    write_file_atomically "${top}" 0755 <<EOF || { print_error "Failed to write ${top} (exit $?)."; return 1; }
#!/bin/bash
exec "${link}/setup.sh" "\$@"
EOF
}

# What: dies when channel, image tag and code ref disagree
# Why: code and images come from one choice, not from two
# From: Issue #1683 | PR #2017
require_one_code_choice() {
    local channel="$1" ref="$2" tag="${LANCACHE_IMAGE_TAG:-}" kind wanted branch
    kind=$(lancache_tag_kind "${tag}") || exit $?
    wanted=$(lancache_stack_pointer_channel_for "${channel}") || exit $?
    if [[ "${kind}" = channel ]]; then
        tag=$(lancache_stack_pointer_channel_for "${tag}") || exit $?
        [[ "${tag}" = "${wanted}" ]] \
            || die "LANCACHE_IMAGE_TAG names channel ${tag}, but the chosen channel is ${wanted}. Set only LANCACHE_IMAGE_CHANNEL. Nothing was changed."
    fi
    [[ -n "${ref}" ]] || return 0
    if [[ "${kind}" = fixed ]]; then
        [[ "${ref}" = "${tag#sha-}" ]] \
            || die "LANCACHE_SETUP_GIT_REF=${ref} and LANCACHE_IMAGE_TAG=${tag} name different code. Leave LANCACHE_SETUP_GIT_REF unset: the image tag already picks its code. Nothing was changed."
        return 0
    fi
    branch=$(lancache_channel_code_ref "${channel}" "") || exit $?
    if is_channel_branch "${ref}" "${branch}"; then
        die "LANCACHE_SETUP_GIT_REF=${ref} is the branch of another channel than ${wanted} (${branch}). Choose the channel of that branch. Nothing was changed."
    fi
}

# What: true when install takes the code setup.sh lies in
# Why: a source the operator picked is not replaced
# From: Issue #1683 | PR #2017
has_local_source() {
    local dir="$1" own=""
    [[ -f "${PROD_COMPOSE}" ]] || return 1
    is_channel_layout_repo "${SCRIPT_DIR}" || return 0
    if [[ -e "${SCRIPT_DIR}/.git" ]]; then
        [[ "${LANCACHE_LOCAL_SOURCE:-}" -ef "${SCRIPT_DIR}" ]] && return 0
        own=$(checkout_own_branch "${SCRIPT_DIR}") || exit $?
        [[ -n "${own}" ]]
        return
    fi
    [[ "${SCRIPT_DIR}" -ef "${dir}" ]]
}

# What: names the code of a dir: its commit or its setup.sh
# Why: an archive has no commit; its setup.sh holds the tag
# From: Issue #1683 | PR #2017
code_version() {
    local sum
    [[ ! -e "$1/.git" ]] || { checkout_head "$1"; return; }
    sum=$(sha256sum "$1/setup.sh") || die "Failed to read $1/setup.sh (exit $?)."
    printf 'archive %s\n' "${sum%% *}"
}

# What: dies when the local source does not fit its images
# Why: nothing is swapped for other code behind the operator
# From: Issue #1683 | PR #2017
require_local_source_fits() {
    local channel="$1" tag="${LANCACHE_IMAGE_TAG:-}" kind names head branch wanted changes
    local hint="Choose the matching one, or install without a local source: curl ... | bash. Nothing was changed."
    kind=$(lancache_tag_kind "${tag}") || exit $?
    if [[ ! -e "${SCRIPT_DIR}/.git" ]]; then
        names=$(lancache_release_archive_tag_or_empty) || exit $?
        [[ "${kind}" = fixed && "${tag}" = "${names}" ]] \
            || die "The source archive in ${SCRIPT_DIR} is ${names:-of no release}; it fits only LANCACHE_IMAGE_TAG=${names:-<its release tag>}. ${hint}"
        return 0
    fi
    changes=$(git_tracked_changes "${SCRIPT_DIR}") || exit $?
    [[ -z "${changes}" ]] \
        || die "The checkout ${SCRIPT_DIR} has changes that are not committed; commit them, so the install holds them too. Nothing was changed."$'\n'"${changes}"
    head=$(checkout_head "${SCRIPT_DIR}") || exit $?
    if [[ "${kind}" = fixed ]]; then
        names=$(checkout_head_tags "${SCRIPT_DIR}") || exit $?
        list_has "${tag}" "sha-${head}"$'\n'"${names}" \
            || die "The checkout ${SCRIPT_DIR} is at ${head}, but LANCACHE_IMAGE_TAG is ${tag}. ${hint}"
        return 0
    fi
    branch=$(checkout_branch_name "${SCRIPT_DIR}") || exit $?
    wanted=$(lancache_channel_code_ref "${channel}" "") || exit $?
    if is_channel_branch "${branch}" "${wanted}"; then
        die "The checkout ${SCRIPT_DIR} is on ${branch}, but channel ${channel} is built from ${wanted}. ${hint}"
    fi
    require_images_fit "${SCRIPT_DIR}" "${head}" "${SCRIPT_DIR}" "${channel}"
}

# What: puts the local source into dir $1 of its channel
# Why: every install runs from one layout
# From: Issue #1683 | PR #2017
copy_local_source() {
    local dir="$1" have want
    if [[ -e "${dir}" ]]; then
        [[ -f "${dir}/setup.sh" ]] || die "${dir} exists but holds no setup.sh; move it away, then rerun setup.sh."
        have=$(code_version "${dir}") || exit $?
        want=$(code_version "${SCRIPT_DIR}") || exit $?
        [[ "${have}" = "${want}" ]] \
            || die "${dir} already holds other code (${have}) than ${SCRIPT_DIR} (${want}). To set up that install again, run ${dir}/setup.sh install. Nothing was changed."
        return 0
    fi
    mkdir -p "${dir%/*}" || die "Failed to create ${dir%/*} (exit $?)."
    if [[ -e "${SCRIPT_DIR}/.git" ]]; then
        clone_code "${dir}" "${SCRIPT_DIR}" || die "Failed to copy ${SCRIPT_DIR} to ${dir} (exit $?)."
        return 0
    fi
    # What: the archive is copied beside, then renamed
    # Why: a stopped copy must not look like a full install
    # From: Issue #1683 | PR #2017
    rm -rf -- "${dir}.part" || die "Failed to remove ${dir}.part (exit $?)."
    cp -R -- "${SCRIPT_DIR}" "${dir}.part" || die "Failed to copy ${SCRIPT_DIR} to ${dir}.part (exit $?)."
    mv -- "${dir}.part" "${dir}" || die "Failed to rename ${dir}.part to ${dir} (exit $?)."
}

# What: puts the channel's code in place; sets current
# Why: an install must run the code its images belong to
# From: Issue #1683 | PR #2017
channel_code_checkout() {
    local channel="$1" target dir ref tag="${LANCACHE_IMAGE_TAG:-}"
    CHANNEL_CODE_DIR="" CHANNEL_CODE_OLD="" CHANNEL_CODE_IN_PLACE=0
    [[ ! -f "${PROD_COMPOSE}" ]] || require_usable_checkout "${SCRIPT_DIR}"
    ref="${LANCACHE_SETUP_GIT_REF:-}"
    require_one_code_choice "${channel}" "${ref}"
    dir=$(channel_code_dir "${channel}") || exit $?
    if [[ -z "${ref}" ]] && has_local_source "${dir}"; then
        # What: an install that is there stays where it is
        # Why: a move is a migration, not a side effect
        # From: Issue #1683 | PR #2017
        if [[ ! "${SCRIPT_DIR}" -ef "${dir}" ]] \
            && { is_channel_layout_repo "${SCRIPT_DIR}" || has_settings_file "${PROD_STACK_DIR}"; }; then
            print_warn "This install already runs from ${SCRIPT_DIR} and stays there."
            CHANNEL_CODE_DIR="${SCRIPT_DIR}" CHANNEL_CODE_IN_PLACE=1
            return 0
        fi
        if [[ "${SCRIPT_DIR}" -ef "${dir}" ]]; then
            CHANNEL_CODE_OLD=$(code_version "${dir}") || exit $?
        else
            require_local_source_fits "${channel}"
            print_step "Code of channel ${channel} in ${dir} (from ${SCRIPT_DIR})"
            copy_local_source "${dir}"
        fi
        export LANCACHE_LOCAL_SOURCE="${dir}"
    else
        target="${ref}"
        [[ -n "${target}" ]] || target=$(lancache_channel_code_ref "${channel}" "${tag}") || exit $?
        [[ ! -e "${dir}/.git" ]] || CHANNEL_CODE_OLD=$(checkout_head "${dir}") || exit $?
        print_step "Code of channel ${channel} in ${dir} (${target})"
        # What: only a ref the operator set is checked here
        # Why: channel code follows its images by itself
        # From: Issue #1683 | PR #2017
        if [[ -n "${ref}" && -z "${tag}" ]]; then
            ensure_channel_checkout "${dir}" "${target}" "${channel}"
        else
            ensure_channel_checkout "${dir}" "${target}"
        fi
    fi
    # What: a secondary turns current before its start
    # Why: a tick would start it with unchecked code
    # From: Issue #1683 | PR #2017
    [[ "${2:-}" = secondary ]] || set_active_channel_dir "${dir}"
    CHANNEL_CODE_DIR="${dir}"
}

# What: install runs from the chosen channel's dir
# Why: compose files and images from one ref at once
# From: Issue #1683 | PR #1858
install_repo_follow_channel() {
    local channel="$1" dir link old new
    shift
    channel_code_checkout "${channel}" "${1:-}"
    [[ "${CHANNEL_CODE_IN_PLACE}" = 0 ]] || return 0
    dir="${CHANNEL_CODE_DIR}" old="${CHANNEL_CODE_OLD}"
    link=$(channel_active_link) || exit $?
    [[ "${1:-}" != secondary ]] || link="${dir}"
    new=$(code_version "${dir}") || exit $?
    # What: running from current at its HEAD goes on here
    # Why: units then name current, the link, not a dir
    # From: Issue #1683 | PR #1858
    if [[ "${SCRIPT_DIR}" = "${link}" && "${new}" = "${old}" ]]; then
        print_ok "Code of channel ${channel} is at ${new}"
        return 0
    fi
    print_ok "Continuing with ${link}/setup.sh (${new})"
    # What: the new setup.sh keeps the chosen channel
    # Why: its channel prompt is then skipped, not repeated
    # From: Issue #1683 | PR #1858
    export LANCACHE_IMAGE_CHANNEL="${channel}"
    exec_setup_sh "${link}/setup.sh" "nothing was installed yet." "$@"
}

# What: removes the settings files of the stack dir $1
# Why: an override that the stack dir $2 lacks stays
# From: Issue #1683 | PR #2002
remove_stack_settings() {
    local dir="$1" active="${2:-}" settings="" f
    [[ -z "${active}" ]] || settings=$(stack_settings_dir "${active}") || return $?
    for f in "${CHANNEL_STACK_FILES[@]}" .env.lock; do
        if [[ -n "${active}" && "${f}" != .env* && -f "${dir}/${f}" ]] \
            && ! { [[ -f "${settings}/${f}" ]] && yes_no_or_die "${dir}/${f}" cmp -s -- "${dir}/${f}" "${settings}/${f}"; }; then
            print_warn "${dir}/${f} stays: ${settings} does not have it like this. Copy it there if the stack needs it, or remove it."
            continue
        fi
        rm -f -- "${dir}/${f}" || { print_error "Failed to remove ${dir}/${f} (exit $?)."; return 1; }
    done
}

# What: removes the git files of an old root checkout
# Why: after a move, the old code must not run again
# From: Issue #1683 | PR #1858
remove_root_checkout() {
    local root="$1" changes list psl f d sorted
    local -a dirs=()
    changes=$(git_tracked_changes "${root}") || exit $?
    # What: changed tracked files keep the whole old code
    # Why: such a file may hold data; nothing is guessed
    # From: Issue #1683 | PR #1858
    if [[ -n "${changes}" ]]; then
        print_warn "Old code in ${root} stays; these tracked files differ:"$'\n'"${changes}"
        return 0
    fi
    # What: commits on no remote or a stash keep it too
    # Why: only .git holds them; no backup has them
    # From: Issue #1683 | PR #2017
    unpushed_commit "${root}" HEAD --branches
    if [[ -n "${UNPUSHED_COMMIT}" ]] || git_ref_exists "${root}" refs/stash; then
        print_warn "Old code in ${root} stays: it holds saved work (git commits or a git stash) that exists nowhere else. Push or drop that work; the next update then removes the old code."
        return 0
    fi
    work_path list
    git -C "${root}" ls-files -z > "${list}" || die "Failed to list the files of ${root} (exit $?)."
    # What: the PSL goes too, though git ignores it
    # Why: setup.sh loaded it; the new code has its own
    # From: Issue #1683
    psl=$(psl_repo_path) || exit $?
    printf '%s\0' "${psl}" >> "${list}" || die "Failed to write ${list} (exit $?)."
    while IFS= read -r -d '' f; do
        rm -f -- "${root}/${f}" || die "Failed to remove ${root}/${f} (exit $?)."
        [[ "${f}" != */* ]] || dirs+=("${f%/*}")
    done < "${list}" || exit $?
    remove_stack_settings "${root}/${PROD_STACK_REL}" "$2" || exit $?
    # What: drops emptied code dirs, deepest first
    # Why: a dir with data or other files must stay
    # From: Issue #1683 | PR #1858
    sorted=$(printf '%s\n' "${dirs[@]}" | sort -ru) || die "Failed to sort the code dirs of ${root} (exit $?)."
    while IFS= read -r d; do
        [[ -n "${d}" ]] || continue
        remove_empty_dirs_up "${root}" "${d}"
    done <<< "${sorted}"
    rm -rf -- "${root}/.git" || die "Failed to remove ${root}/.git (exit $?)."
    write_top_setup_sh || exit $?
    print_ok "Old code in ${root} removed; its data stays"
}

# What: copies the settings files of stack $1 to stack $2
# Why: the new code must start with the running settings
# From: Issue #1683 | PR #2017
copy_stack_settings() {
    local from="$1" to="$2" f
    local -a files=()
    # What: a .env that is a template stays behind
    # Why: beside it, .env.local would win forever
    # From: Issue #1683 | PR #2020
    settings_files_into files "${from}" "${_UPDATE_ENV_FILE}"
    for f in "${files[@]}"; do
        [[ -f "${from}/${f}" ]] || continue
        with_env_lock "${_UPDATE_ENV_FILE}" copy_with_attributes --content "${from}/${f}" "${to}/${f}" \
            || die "Failed to copy ${from}/${f} to ${to} (exit $?)."
    done
}

# What: update moves the stack to another channel's dir
# Why: a channel change runs the code of the new channel
# From: Issue #1683 | PR #1858
switch_channel_dir_and_resume() {
    local install_dir="$1" repo_dir="$2" channel="$3" target="$4" dir old=""
    dir=$(channel_code_dir "${channel}") || exit $?
    [[ ! -e "${dir}/.git" ]] || old=$(checkout_head "${dir}") || exit $?
    print_step "Moving the stack to ${dir} (channel ${channel})"
    # What: old copies of the stack files leave first
    # Why: the running stack owns them; a copy is redone
    # From: Issue #1683 | PR #1858
    remove_stack_settings "${dir}/${PROD_STACK_REL}" || exit $?
    ensure_channel_checkout "${dir}" "${target}"
    copy_stack_settings "${install_dir}" "${dir}/${PROD_STACK_REL}"
    # What: the copied .env names the new channel
    # Why: else the next update moves the stack back
    # From: Issue #1683 | PR #1858
    set_env_key LANCACHE_IMAGE_CHANNEL "${channel}" "${dir}/${PROD_STACK_REL}/${_UPDATE_ENV_FILE##*/}" || exit $?
    print_ok "Stack settings copied to ${dir}; continuing with its setup.sh"
    # What: the switch is undone by the link, not by git
    # Why: the old dir keeps its code; rollback starts it
    # From: Issue #1683 | PR #1858
    export_update_resume_state "${dir}" "" ""
    export LANCACHE_UPDATE_SWITCHED_FROM="${repo_dir}" LANCACHE_UPDATE_FROM_INSTALL="${install_dir}"
    [[ -n "${old}" ]] || print_ok "New channel dir ${dir}"
    # What: turns current for code that cannot do it itself
    # Why: v0.4.0 expects its caller to turn the link
    # From: Issue #1683 | PR #2017
    setup_sh_defines "${dir}/setup.sh" turn_current_when_ready || set_active_channel_dir "${dir}"
    exec_setup_sh "${dir}/setup.sh" "the stack was not changed." update "${dir}/${PROD_STACK_REL}"
}

# What: how an update moves the code: switch, move or stay
# Why: the "nothing to do" check and the move share it
# From: Issue #1683
update_code_plan() {
    local -n _plan_action="$1" _plan_repo="$2" _plan_channel="$3" _plan_target="$4"
    local install_dir="$5" tag branch dir commit head
    _plan_action=stay _plan_repo="${install_dir}" _plan_target=""
    if install_dir_is prod "${install_dir}"; then
        _plan_repo=$(deploy_prod_repo_root "${install_dir}") || exit $?
    fi
    _plan_channel=$(resolve_lancache_image_channel "${_UPDATE_ENV_FILE}") || exit $?
    require_one_code_choice "${_plan_channel}" ""
    require_usable_checkout "${_plan_repo}"
    tag=$(stack_image_tag "${_UPDATE_ENV_FILE}") || exit $?
    # What: another channel's dir or the old root moves
    # Why: each channel runs the code of its own dir
    # From: Issue #1683 | PR #1858
    if [[ -e "${_plan_repo}/.git" ]] && is_channel_layout_repo "${_plan_repo}"; then
        branch=$(checkout_own_branch "${_plan_repo}") || exit $?
        dir=$(channel_code_dir "${_plan_channel}") || exit $?
        if [[ -z "${branch}" && ! "${_plan_repo}" -ef "${dir}" ]]; then
            _plan_target=$(lancache_channel_code_ref "${_plan_channel}" "${tag}") || exit $?
            _plan_action=switch
            return 0
        fi
    fi
    _plan_target=$(channel_checkout_target "${_plan_repo}" "${_plan_channel}" "${tag}") || exit $?
    if [[ -z "${_plan_target}" ]]; then
        # What: staying code is updated by its own setup.sh
        # Why: other setup.sh code does not fit its compose
        # From: Issue #1683 | PR #2020
        [[ ! -f "${_plan_repo}/setup.sh" ]] || cmp -s "${SCRIPT_DIR}/setup.sh" "${_plan_repo}/setup.sh" \
            || die "The code in ${_plan_repo} stays as it is, and ${SCRIPT_DIR}/setup.sh is another version. Clear the reason above and rerun, or run ${_plan_repo}/setup.sh update ${install_dir}. The stack was not changed."
        return 0
    fi
    pin_channel_stack "${_plan_repo}" "${_plan_target}" "${_UPDATE_ENV_FILE}"
    commit=$(channel_ref_commit "${_plan_repo}" "${_plan_target}") || exit $?
    head=$(checkout_head "${_plan_repo}") || exit $?
    if [[ "${commit}" = "${head}" ]]; then
        print_ok "Repository already at ${head}"
        return 0
    fi
    _plan_action=move
}

# What: checks a stack copy with this code; pulls images
# Why: older setup.sh looks for this name in the new code
# From: Issue #1683 | PR #2017
cmd_prepare_update() {
    local env_file
    check_stack_copy "$1" 0
    env_file=$(runtime_env_file_for_install_dir "$1") || exit $?
    pull_stack_images "$1" "${env_file}" "nothing was changed."
}

# What: tries the new code beside the running one
# Why: the running ui reads its templates from the checkout
# From: Issue #1683 | PR #2017
prepare_code_move() {
    local install_dir="$1" repo_dir="$2" target="$3" new="$2.new" commit
    commit=$(channel_ref_commit "${repo_dir}" "${target}") || exit $?
    _UPDATE_TESTED_COMMIT="${commit}"
    # What: a dir an aborted run left goes first
    # Why: git adds no worktree over an existing dir
    # From: Issue #1683 | PR #2017
    { rm -rf -- "${new}" && git -C "${repo_dir}" worktree prune; } \
        || die "Failed to remove the leftover ${new} (exit $?)."
    print_step "Preparing the new code in ${new}"
    WORK_PATHS+=("${new}")
    git -C "${repo_dir}" worktree add --quiet --detach "${new}" "${commit}" \
        || die "Failed to check out ${commit} in ${new} (exit $?); the stack was not changed."
    if setup_sh_defines "${new}/setup.sh" cmd_prepare_update; then
        copy_stack_settings "${install_dir}" "${new}/${PROD_STACK_REL}"
        bash "${new}/setup.sh" prepare-update "${new}/${PROD_STACK_REL}" \
            || die "The new code does not fit the settings of ${install_dir}, or its images did not load; the errors above name a test copy in ${new}. The stack was not changed."
    fi
    git -C "${repo_dir}" worktree remove --force "${new}" \
        || die "Failed to remove ${new} (exit $?); the stack was not changed."
}

# What: carries out the code plan and reruns the update
# Why: compose, templates and setup.sh must move together
# From: Issue #1683 | PR #1858
update_repo_and_resume() {
    local install_dir="$1" action="$2" repo_dir="$3" channel="$4" target="$5"
    local branch old new
    case "${action}" in
        stay) return 0 ;;
        switch) switch_channel_dir_and_resume "${install_dir}" "${repo_dir}" "${channel}" "${target}" ;;
        *) ;;
    esac
    branch=$(checkout_branch_name "${repo_dir}") || exit $?
    old=$(checkout_head "${repo_dir}") || exit $?
    print_step "Updating repo to ${target} (channel ${channel})"
    sync_repo_to_code_ref "${repo_dir}" "${target}" "" "${_UPDATE_TESTED_COMMIT}"
    new=$(checkout_head "${repo_dir}") || exit $?
    if [[ "${new}" = "${old}" ]]; then
        print_ok "Repository already at ${new}"
        return 0
    fi
    print_ok "Repository moved ${old} -> ${new}; continuing with its setup.sh"
    export_update_resume_state "${repo_dir}" "${branch}" "${old}"
    exec_setup_sh "${repo_dir}/setup.sh" "the stack was not changed." update "${install_dir}"
}

# What: hands the update state to the next setup.sh
# Why: update_resume_handoff reads exactly these values
# From: Issue #1683 | PR #1858
export_update_resume_state() {
    local repo="$1" branch="$2" old_sha="$3" baseline="" svc
    for svc in "${!_UPDATE_HEALTH_BASELINE[@]}"; do baseline+="${svc}=${_UPDATE_HEALTH_BASELINE[${svc}]} "; done
    # What: SERVICE_WAS_ACTIVE is for an older setup.sh only
    # Why: v0.4.0 stops when its caller does not hand it on
    # From: Issue #1683
    export LANCACHE_UPDATE_RESUMED=1 LANCACHE_UPDATE_REPO="${repo}" LANCACHE_UPDATE_BRANCH="${branch}" \
        LANCACHE_UPDATE_OLD_SHA="${old_sha}" LANCACHE_UPDATE_BASELINE="${baseline}" LANCACHE_BACKUP_ROOT="${BACKUP_ROOT}" \
        CONVERGENCE_TIMER_WAS_ACTIVE CONVERGENCE_TIMER_WAS_ENABLED CONVERGENCE_SERVICE_WAS_ACTIVE=0
}

# What: goes on in another setup.sh; a failed exec dies
# Why: bash ends at a failed exec without execfail
# From: Issue #1683 | PR #1912
exec_setup_sh() {
    local script="$1" failed="$2" rc
    shift 2
    chmod +x "${script}" || die "Failed to make ${script} executable (exit $?)."
    remove_work_paths
    shopt -s execfail
    exec "${script}" "$@"
    rc=$?
    die "Failed to start ${script} (exit ${rc}); ${failed}"
}

# What: takes the paused state and baseline over after exec
# Why: the timer stays paused and gates keep their baseline
# From: Issue #1683 | PR #1858
update_resume_handoff() {
    local pair
    local -a pairs=()
    [[ -n "${CONVERGENCE_TIMER_WAS_ACTIVE:-}" && -n "${CONVERGENCE_TIMER_WAS_ENABLED:-}" \
        && -n "${LANCACHE_UPDATE_REPO:-}" ]] \
        || die "LANCACHE_UPDATE_RESUMED is set without the state of the paused update; rerun setup.sh update without it."
    _UPDATE_HEALTH_BASELINE=()
    # What: read -a splits the pairs without glob expansion
    # Why: an unquoted loop word would expand * or ?
    # From: Issue #1683 | PR #1858
    read -ra pairs <<< "${LANCACHE_UPDATE_BASELINE:-}" || exit $?
    for pair in "${pairs[@]}"; do
        _UPDATE_HEALTH_BASELINE["${pair%%=*}"]="${pair#*=}"
    done
    print_ok "Continuing the update with ${LANCACHE_UPDATE_REPO}/setup.sh"
}

# What: names each container that differs from compose
# Why: a missing, changed or sick container is update work
# From: Issue #1683
stack_container_drift() {
    local install_dir="$1" env_file="$2" hashes svc want have id
    local -a all=() wanted=()
    hashes=$(stack_compose "${install_dir}" "${env_file}" config --hash '*') \
        || { printf 'compose config --hash failed (exit %s)\n' "$?"; return 0; }
    stack_services_into all "${install_dir}" "${env_file}" \
        || { printf 'the service list failed (exit %s)\n' "$?"; return 0; }
    wanted_stack_services wanted "${env_file}" "${all[@]}"
    while read -r svc want; do
        [[ -n "${svc}" ]] || continue
        id=$(service_container_id "${svc}") || { printf '%s: container lookup failed\n' "${svc}"; continue; }
        if [[ -z "${id}" ]]; then
            printf '%s has no container\n' "${svc}"
            continue
        fi
        have=$(docker inspect --format '{{index .Config.Labels "com.docker.compose.config-hash"}}' "${id}") \
            || { printf '%s: docker inspect failed (exit %s)\n' "${svc}" "$?"; continue; }
        [[ "${have}" = "${want}" ]] || printf '%s runs an older config\n' "${svc}"
        ! list_has "${svc}" "${wanted[@]}" || service_container_is_healthy "${svc}" \
            || printf '%s is not running healthy\n' "${svc}"
    done <<< "${hashes}"
}

# What: why an update has work; nothing when it has none
# Why: a converged stack must not stop for a backup
# From: Issue #1683
update_pending_reasons() {
    local install_dir="$1" code_action="$2" edited tag want have repo_root plain
    [[ "${code_action}" = stay ]] || printf 'the code moves (%s)\n' "${code_action}"
    if install_dir_is prod "${install_dir}"; then
        repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
        edited=$(config_prod_edited_files "${repo_root}") || exit $?
        [[ -z "${edited}" ]] || printf 'config/prod has local edits\n'
    fi
    image_pin_fingerprints want have "${_UPDATE_ENV_FILE}" tag
    [[ "${want}" = "${have}" ]] || printf 'the image pins change (%s)\n' "${tag}"
    # What: a plain-text password in the .env is work
    # Why: only an update turns it into a hash
    # From: Issue #1683
    plain=$(env_raw_assignments UI_AUTH_PASSWORD "${_UPDATE_ENV_FILE}" nonempty only) || exit $?
    if [[ -n "${plain}" ]]; then
        printf 'the Admin UI password is not hashed yet\n'
    elif ui_password_missing "${_UPDATE_ENV_FILE}"; then
        printf 'the Admin UI user has no password hash\n'
    fi
    stack_container_drift "${install_dir}" "${_UPDATE_ENV_FILE}"
}

# What: runs update steps in fixed order, with rollback
# Why: reordering can leave a half-migrated stack running
# From: Issue #1683 | PR #1858
perform_stack_update_flow() {
    local install_dir="$1" env_file migrated=0 joined repo_root unit_dir
    # What: refuses an unsupported arch before any change
    # Why: the quickstart migration below already mutates
    # From: Issue #1683 | PR #1858
    assert_prebuilt_image_platform_supported
    # What: secret tools before the migration and .env step
    # Why: both may make a secret; nothing changed yet
    # From: Issue #1683 | PR #2017
    install_secret_generator_tools
    if install_dir_is quickstart "${install_dir}"; then
        migrate_quickstart_install "${install_dir}" || exit $?
        install_dir="${PROD_STACK_DIR}"
        migrated=1
    fi
    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?
    # What: installs curl, dig and jq before any mutation
    # Why: the functional health gate must not silently skip
    # From: Issue #1683 | PR #1858
    install_health_gate_tools
    ensure_docker_userland_proxy
    cd "${install_dir}" || exit $?
    env_file=$(writable_env_file "${install_dir}") || exit $?
    set_health_context "${install_dir}" "${env_file}"
    # What: new key names join before the first compose call
    # Why: after git pull the new compose needs them at once
    # From: Issue #1683 | PR #1912
    env_key_or_old_name "${_UPDATE_ENV_FILE}" add || exit $?
    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" = 1 ]]; then
        update_resume_handoff
        on_exit resume_convergence_at_exit
        CONVERGENCE_PAUSED_BY="${EXIT_FRAME_PID}"
    else
        # What: an update without work keeps the stack up
        # Why: the backup would stop it for nothing
        # From: Issue #1683
        local plan_action plan_repo plan_channel plan_target pending project
        # What: the dir must be the one the project uses
        # Why: the backup would stop another install's stack
        # From: Issue #1683 | PR #2020
        if [[ "${migrated}" = 0 ]]; then
            project=$(compose_config_value "${install_dir}" "${_UPDATE_ENV_FILE}" --project) || exit $?
            guard_project_is_own update "${install_dir}" "${project}"
        fi
        update_code_plan plan_action plan_repo plan_channel plan_target "${install_dir}"
        if [[ "${migrated}" = 0 ]]; then
            pending=$(update_pending_reasons "${install_dir}" "${plan_action}") || exit $?
            if [[ -z "${pending}" ]]; then
                # What: old key names leave on a no-op
                # Why: no code move or rollback needs them
                # From: Issue #1683 | PR #1912
                env_key_or_old_name "${_UPDATE_ENV_FILE}" move || exit $?
                print_ok "Nothing to update: code, image pins and containers are current; the stack keeps running."
                return 0
            fi
            joined=$(lines_joined '; ' "${pending}") || exit $?
            print_ok "Update needed: ${joined}"
        fi
        # What: health baseline before sync, backup, restart
        # Why: a later restart bakes regressions into it
        # From: Issue #1391
        print_step "Capturing pre-update health baseline"
        capture_stack_health_baseline "${install_dir}" "${_UPDATE_ENV_FILE}"
        begin_stack_change update
    fi

    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]]; then
        [[ "${plan_action}" != move ]] || ! install_dir_is prod "${install_dir}" \
            || prepare_code_move "${install_dir}" "${plan_repo}" "${plan_target}"
        print_step "Creating pre-update rollback backup"
        if ! ( cmd_backup --config "${install_dir}" ); then
            die "Pre-update rollback backup failed; no update step ran. The convergence timer runs again as before."
        fi
    fi

    # What: template edits move out after the backup
    # Why: a rollback needs them where the old code reads
    # From: Issue #1683 | PR #2020
    if install_dir_is prod "${install_dir}"; then
        repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
        adopt_config_prod_edits "${repo_root}"
    fi
    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]]; then
        update_repo_and_resume "${install_dir}" "${plan_action}" "${plan_repo}" "${plan_channel}" "${plan_target}"
    fi

    # What: until the new start a failure rolls back
    # Why: a tick would start new code, old stack
    # From: Issue #1683 | PR #2017
    if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        roll_back_if_stopped "${install_dir}" rollback_stack_update "${install_dir}"
    fi
    if install_dir_is prod "${install_dir}"; then
        repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
        ensure_public_suffix_list "${repo_root}"
    fi
    migrate_env_for_update "${install_dir}" || exit $?
    roll_back_if_stopped "${install_dir}" rollback_stack_update "${install_dir}"
    validate_compose_config "${install_dir}"

    pull_stack_images "${install_dir}" "${_UPDATE_ENV_FILE}" "then rerun setup.sh update."

    ensure_ui_password_hash "${_UPDATE_ENV_FILE}"
    validate_compose_config "${install_dir}"

    turn_current_when_ready
    local apply_rc=0
    apply_stack_update_ordered "${install_dir}" || apply_rc=$?
    finish_gated_change "${apply_rc}" \
        "Update failed its post-update health gate and was rolled back to the pre-update backup. Investigate before retrying." \
        "The update failed its health gate, and the rollback to the pre-update backup failed too." "${install_dir}"
    retire_old_settings "${install_dir}" "${_UPDATE_ENV_FILE}" || exit $?

    local legacy_ca_root
    legacy_ca_root=$(legacy_repo_root "${install_dir}") || exit $?
    migrate_legacy_ca "${legacy_ca_root}/certs" "${_UPDATE_ENV_FILE}" 1
    # What: the root keeps no code once a channel dir runs
    # Why: switch and quickstart migration both leave it
    # From: Issue #1683 | PR #2002
    if [[ -e "${DEFAULT_INSTALL_DIR}/.git" && ! "${install_dir}" -ef "${DEFAULT_INSTALL_DIR}/${PROD_STACK_REL}" ]]; then
        migrate_legacy_ca "${DEFAULT_INSTALL_DIR}/certs" "${_UPDATE_ENV_FILE}" 1
        unit_dir=$(channel_active_stack) || exit $?
        write_lancache_host_services "${unit_dir}"
        remove_root_checkout "${DEFAULT_INSTALL_DIR}" "${install_dir}"
    fi
    write_top_setup_sh || print_warn "The stack is updated; use ${SCRIPT_DIR}/setup.sh for now."
    refresh_host_services "${install_dir}"
    resume_convergence
    print_ok "Stack updated"
}

# What: manual update with backup and health gate
# Why: a failed health check rolls back to the backup
# From: Issue #1683 | PR #1858
cmd_update() {
    local install_dir="${1:-${DEFAULT_INSTALL_DIR}}"
    install_dir=$(resolve_stack_dir "${install_dir}") || exit $?
    # What: update refuses a secondary dir, before the lock
    # Why: it would migrate the secondary into a primary
    # From: Issue #1683 | PR #2017
    require_primary_dir update "${install_dir}"
    hold_operation_lock update || exit $?
    # What: a lone setup.sh first fetches its channel code
    # Why: without it a v0.3 quickstart is not migrated
    # From: Issue #1683
    if [[ ! -f "${PROD_COMPOSE}" ]]; then
        local env_file channel tag
        env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
        require_env_file "${install_dir}" "${env_file}"
        channel=$(resolve_lancache_image_channel "${env_file}") || exit $?
        tag=$(stack_image_tag "${env_file}") || exit $?
        if is_fixed_image_tag "${tag}"; then
            export LANCACHE_IMAGE_TAG="${tag}"
        fi
        install_missing_tools git
        install_repo_follow_channel "${channel}" update "${install_dir}"
        die "setup.sh did not continue from the code of channel ${channel}; the stack in ${install_dir} was not changed."
    fi
    perform_stack_update_flow "${install_dir}"
}

# What: docker compose args for an install, with its files
# Why: units and operators start the stack exactly as setup
# From: Issue #1683 | PR #1858
cmd_compose() {
    local install_dir env_file
    [[ $# -ge 1 ]] || die "Usage: setup.sh compose <install-dir> <compose args>"
    install_dir=$(resolve_stack_dir_checked "$1") || exit $?
    shift
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    local -a up_args=()
    # What: a bare "up" goes through stack_up
    # Why: a service the operator names is started as asked
    # From: Issue #1683
    if [[ "${1:-}" = "up" ]]; then
        shift
        while [[ $# -gt 0 ]]; do
            case "$1" in
                # What: up options take their value by "="
                # Why: "30" in "--timeout 30" is no service
                # From: Issue #1683
                -t|-[!-]*t|--timeout|--wait-timeout|--pull|--scale|--attach|--no-attach|--exit-code-from)
                    up_args+=("$1${2+=$2}")
                    [[ $# -lt 2 ]] || shift
                    ;;
                -*) up_args+=("$1") ;;
                *)
                    stack_compose "${install_dir}" "${env_file}" up "${up_args[@]}" "$@"
                    return
                    ;;
            esac
            shift
        done
        # What: without root the start goes on with no lock
        # Why: only root can change what the lock protects
        # From: Issue #1683 | PR #2017
        (( EUID != 0 )) || hold_operation_lock compose 1 || exit $?
        stack_up "${install_dir}" "${env_file}" "${up_args[@]}"
        return
    fi
    stack_compose "${install_dir}" "${env_file}" "$@" || exit $?
}

# What: starts stack $1 again and waits until it is healthy
# Why: a start that did not come up is a failed way back
# From: Issue #1683 | PR #2017
restart_stack_healthy() {
    local rc=0
    stack_up "$1" "$2" -d --wait-healthy || rc=$?
    case "${rc}" in
        0) return 0 ;;
        3) print_error "Failed to restart the $3." ;;
        *) print_error "The $3 did not become healthy." ;;
    esac
    return 1
}

# What: pulls the images of stack $1; $3 ends the message
# Why: a missing image shows before a stack is touched
# From: Issue #1683
pull_stack_images() {
    print_step "Pulling images"
    stack_compose "$1" "$2" pull \
        || die "Failed to pull the images (exit $?). Check network access and GHCR authentication; $3"
}

# What: compose up; unwanted services are only created
# Why: no start undoes a stop by the user or by DHCP off
# From: Issue #1683
stack_up() {
    local install_dir="$1" env_file="$2" svc wait=0 rc=0
    local -a flags=() services=() wanted=() idle=()
    shift 2
    while [[ $# -gt 0 && "$1" = -* ]]; do
        # What: --wait-healthy: 0 ok, 1/2 gate, 3 up failed
        # Why: callers tell a failed start from a sick stack
        # From: Issue #1683 | PR #1858
        if [[ "$1" = --wait-healthy ]]; then
            wait=1
        else
            flags+=("$1")
        fi
        shift
    done
    if [[ "${wait}" = 1 ]]; then
        stack_up "${install_dir}" "${env_file}" "${flags[@]}" "$@" || return 3
        wait_for_whole_stack "${install_dir}" "${env_file}" || rc=$?
        return "${rc}"
    fi
    services=("$@")
    if (( ${#services[@]} == 0 )); then
        stack_services_into services "${install_dir}" "${env_file}" || {
            print_error "Cannot list the services of ${install_dir} (exit $?); nothing was started."
            return 1
        }
    fi
    wanted_stack_services wanted "${env_file}" "${services[@]}"
    for svc in "${services[@]}"; do
        list_has "${svc}" "${wanted[@]}" || idle+=("${svc}")
    done
    # What: created with the current config, not started
    # Why: the ui can only start a container that exists
    # From: Issue #1683
    if (( ${#idle[@]} > 0 )); then
        stack_compose "${install_dir}" "${env_file}" up --no-start "${idle[@]}" || return $?
    fi
    (( ${#wanted[@]} > 0 )) || return 0
    stack_compose "${install_dir}" "${env_file}" up "${flags[@]}" "${wanted[@]}"
}

# What: seconds of a systemd span like 90s, 5min or 1h
# Why: OpenRC loops read the SOT values of the timers
# From: Issue #1683 | PR #1858
timespan_seconds() {
    local span="$1"
    case "${span}" in
        *min) uint_in_range "${span%min}" 0 && printf '%s\n' "$(( 10#${span%min} * 60 ))" && return 0 ;;
        *h) uint_in_range "${span%h}" 0 && printf '%s\n' "$(( 10#${span%h} * 3600 ))" && return 0 ;;
        *s) uint_in_range "${span%s}" 0 && printf '%s\n' "$(( 10#${span%s} ))" && return 0 ;;
        *) ;;
    esac
    die "Unsupported time span '${span}'; use <n>s, <n>min or <n>h."
}

# What: sleeps; a TERM ends the sleep and sets the stop flag
# Why: a stopped OpenRC loop must not wait out its sleep
# From: Issue #1683 | PR #1858
openrc_loop_sleep() {
    local seconds="$1" pid rc=0 jobs_left
    (( seconds > 0 )) || return 0
    sleep "${seconds}" &
    pid=$!
    wait "${pid}" || rc=$?
    if [[ "${rc}" -gt 128 ]]; then
        jobs_left=$(jobs -pr) || exit $?
        if [[ -n "${jobs_left}" ]]; then
            kill "${pid}" || print_warn "Failed to end sleep ${pid} (exit $?)."
        fi
    fi
}

# What: the file whose time is the last daily run
# Why: beside the log of the loop; it survives a reboot
# From: Issue #1683 | PR #2017
daily_run_file() {
    local log_dir
    log_dir=$(prod_env_default OPENRC_LOG_DIR) || exit $?
    printf '%s/%s.stamp\n' "${log_dir}" "${OPENRC_AUTO_UPDATE_SERVICE}"
}

# What: notes the daily run as of now
# Why: daily_run_delay compares it with the last midnight
# From: Issue #1683 | PR #2017
daily_run_mark() {
    local file
    file=$(daily_run_file) || exit $?
    : > "${file}" || die "Failed to write ${file} (exit $?)."
}

# What: seconds to the next midnight; 0 after a missed one
# Why: like OnCalendar=daily with Persistent=true on systemd
# From: Issue #1683 | PR #2017
daily_run_delay() {
    local file last now next today day
    file=$(daily_run_file) || exit $?
    [[ -e "${file}" ]] || daily_run_mark
    last=$(stat -c %Y -- "${file}") || die "Failed to read ${file} (exit $?)."
    now=$(date +%s) || exit $?
    today=$(date -d "@${now}" +%Y%m%d) || die "Cannot compute the date (exit $?)."
    day=$(date -d "@${last}" +%Y%m%d) || die "Cannot compute the date of ${file} (exit $?)."
    if (( day < today )); then
        printf '0\n'
        return
    fi
    # What: steps of 15 minutes to the first with a new date
    # Why: a clock change may skip 00:00; zones shift by 15
    # From: Issue #1683 | PR #2017
    next=$(( now - now % 900 ))
    day="${today}"
    while [[ "${day}" = "${today}" ]]; do
        next=$(( next + 900 ))
        day=$(date -d "@${next}" +%Y%m%d) || die "Cannot compute the next day (exit $?)."
    done
    printf '%s\n' "$(( next - now ))"
}

# What: runs converge or auto-update forever, as a timer
# Why: OpenRC has no timers; supervise-daemon runs this
# From: Issue #1683 | PR #1858
cmd_openrc_loop() {
    local job="${1:-}" stack_dir="${2:-}" defaults first interval spread=0 calendar rc next
    [[ -n "${job}" && -n "${stack_dir}" ]] \
        || die "Usage: setup.sh openrc-loop <converge|auto-update> <install-dir>"
    defaults=$(runtime_defaults_list) || exit $?
    case "${job}" in
        converge)
            first=$(runtime_default_in "${defaults}" CONVERGE_TIMER_BOOT_DELAY_MINUTES) || exit $?
            interval=$(runtime_default_in "${defaults}" CONVERGE_TIMER_INTERVAL_MINUTES) || exit $?
            first=$(timespan_seconds "${first}min") || exit $?
            interval=$(timespan_seconds "${interval}min") || exit $?
            ;;
        auto-update)
            calendar=$(runtime_default_in "${defaults}" AUTO_UPDATE_TIMER_CALENDAR) || exit $?
            [[ "${calendar}" = daily ]] \
                || die "OpenRC runs AUTO_UPDATE_TIMER_CALENDAR=daily only, not '${calendar}'."
            spread=$(runtime_default_in "${defaults}" AUTO_UPDATE_TIMER_SPREAD) || exit $?
            spread=$(timespan_seconds "${spread}") || exit $?
            first=$(daily_run_delay) || exit $?
            interval=""
            ;;
        *) die "Unknown openrc-loop job '${job}'; use converge or auto-update." ;;
    esac
    # What: TERM ends the loop after the running job
    # Why: a killed job could leave compose half applied
    # From: Issue #1683 | PR #1858
    OPENRC_LOOP_STOP=0
    trap 'OPENRC_LOOP_STOP=1' TERM
    openrc_loop_sleep "${first}"
    while [[ "${OPENRC_LOOP_STOP}" = 0 ]]; do
        # What: a random delay below spread, of two RANDOMs
        # Why: one RANDOM ends at 32767; spread may be more
        # From: Issue #1683 | PR #1858
        (( spread == 0 )) || openrc_loop_sleep "$(( (RANDOM * 32768 + RANDOM) % spread ))"
        [[ "${OPENRC_LOOP_STOP}" = 0 ]] || break
        # What: marks the daily run right before it starts
        # Why: a stop during the delay must not skip the day
        # From: Issue #1683 | PR #2017
        [[ "${job}" != auto-update ]] || daily_run_mark
        rc=0
        if [[ "${job}" = converge ]]; then
            "${SCRIPT_DIR}/setup.sh" converge-tick "${stack_dir}" || rc=$?
        else
            "${SCRIPT_DIR}/setup.sh" auto-update "${stack_dir}" || rc=$?
        fi
        next="${interval}"
        [[ "${job}" != auto-update ]] || next=$(daily_run_delay) || exit $?
        [[ "${rc}" -eq 0 ]] || print_error "openrc-loop ${job} failed (exit ${rc}); next run in ${next} s."
        [[ "${OPENRC_LOOP_STOP}" = 0 ]] || break
        openrc_loop_sleep "${next}"
    done
    print_ok "openrc-loop ${job} stopped"
}

# What: proceed/skip for one auto-update tick, no I/O
# Why: kept pure so the decision is testable without docker
# From: Issue #819
lancache_auto_update_should_proceed() {
    local auto_update_enabled="$1" channel="$2" current_tag="$3" deployed_tag="$4" fixed_tag="${5:-}"

    if [[ "${auto_update_enabled}" != "1" ]]; then
        printf 'skip: AUTO_UPDATE_ENABLED is not 1\n'
        return 1
    fi
    if [[ -n "${fixed_tag}" ]]; then
        printf 'skip: LANCACHE_IMAGE_TAG=%s is one fixed tag, not a moving channel; nothing to detect\n' "${fixed_tag}"
        return 1
    fi
    if [[ "${current_tag}" = "${deployed_tag}" ]]; then
        printf 'skip: channel %s is already at %s\n' "${channel}" "${current_tag}"
        return 1
    fi
    printf 'proceed: channel %s moved %s -> %s\n' "${channel}" "${deployed_tag}" "${current_tag}"
    return 0
}

# What: scheduled update tick; detects a channel move first
# Why: an unchanged channel must not restart the stack
# From: Issue #1683 | PR #1858
cmd_auto_update() {
    local install_dir="${1:-${DEFAULT_INSTALL_DIR}}"
    local env_file auto_update_enabled current_channel current_tag="" deployed_tag="" decision
    local fixed_tag kind

    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?
    require_primary_dir auto-update "${install_dir}"
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?

    # What: re-checks AUTO_UPDATE_ENABLED before acting
    # Why: a timer may stay enabled after .env is edited
    # From: Issue #1683 | PR #1858
    auto_update_enabled=$(env_flag AUTO_UPDATE_ENABLED "${env_file}") || exit $?
    current_channel=$(resolve_lancache_image_channel "${env_file}") || exit $?
    fixed_tag=$(stack_image_tag "${env_file}") || exit $?
    kind=$(lancache_tag_kind "${fixed_tag}") || exit $?
    [[ "${kind}" = fixed ]] || fixed_tag=""
    # What: pin fingerprints, only if enabled and not fixed
    # Why: digests move under one word; else no registry
    # From: Issue #1683 | PR #2020
    if [[ "${auto_update_enabled}" = "1" && -z "${fixed_tag}" ]]; then
        image_pin_fingerprints current_tag deployed_tag "${env_file}"
    fi

    if decision=$(lancache_auto_update_should_proceed "${auto_update_enabled}" "${current_channel}" "${current_tag}" "${deployed_tag}" "${fixed_tag}"); then
        hold_operation_lock auto-update || exit $?
        print_step "Scheduled automatic update: ${decision#proceed: }"
        perform_stack_update_flow "${install_dir}"
    else
        print_ok "${decision#skip: }"
        return 0
    fi
}

# What: the SOT channels besides the release channel
# Why: the SOT order decides which one is for testing
# From: Issue #1683 | PR #2017
lancache_other_channels() {
    local channels release
    channels=$(lancache_release_rows channel) || exit $?
    release=$(lancache_release_rows release) || exit $?
    awk -v r="${release}" '$0 != r' <<< "${channels}"
}

# What: the first SOT channel besides the release channel
# Why: the hint of a missing image names it
# From: Issue #1683 | PR #2017
lancache_testing_channel() {
    local others
    others=$(lancache_other_channels) || exit $?
    printf '%s\n' "${others%%$'\n'*}"
}

# What: channels the wizard offers, release channel last
# Why: only SOT channel names; former names never show
# From: Issue #1683 | PR #1858
lancache_selectable_channels() {
    lancache_other_channels || exit $?
    lancache_release_rows release || exit $?
}

# What: merges ui values the .env does not have yet
# Why: one file; the old ui file stays for a rollback
# From: Issue #1683 | PR #2017
merge_retired_ui_settings() {
    local install_dir="$1" env_file="$2" mode="$3" volume name raw seen line key value count=0
    if ! command_available docker; then
        print_skip "Reading the old Admin UI settings: docker is not available"
        return 0
    fi
    volume=$(compose_config_value "${install_dir}" "${env_file}" --volume ui-data) || exit $?
    # What: an absent ui-data volume has nothing to merge
    # Why: a missing volume is no error
    # From: Issue #1683 | PR #2017
    docker_volume_exists "${volume}" "the old Admin UI settings were not read." || return 0
    name=$(prod_env_default UI_SETTINGS_FILE_RETIRED) || exit $?
    name="${name##*/}"
    # What: the file and its copy from the last merge
    # Why: only lines the old ui changed since are new
    # From: Issue #1683 | PR #2017
    raw=$(volume_file "${volume}" "${name}") \
        || die "Failed to read the old Admin UI settings from Docker volume ${volume} (exit $?)."
    [[ -n "${raw}" ]] || return 0
    seen=$(volume_file "${volume}" "${name}.merged") \
        || die "Failed to read the last merged Admin UI settings from Docker volume ${volume} (exit $?)."
    # What: install keeps its answers; update merges
    # Why: "Overwrite? y" means the wizard answers count
    # From: Issue #1683 | PR #2017
    if [[ "${mode}" = merge ]]; then
        while IFS= read -r line; do
            [[ "${line}" == *=* ]] || continue
            list_has "${line}" "${seen}" && continue
            key="${line%%=*}"
            value="${line#*=}"
            # What: old ui key names and the raw PHC hash
            # Why: the .env holds UI_AUTH_* and bars "$"
            # From: Issue #1683 | PR #2017
            case "${key}" in
                UI_USER) key=UI_AUTH_USER ;;
                UI_PASSWORD_HASH)
                    key=UI_AUTH_PASSWORD_HASH
                    if [[ "${value}" == '$'* ]]; then
                        value=$(phc_env_form "${value}") \
                            || die "Failed to encode the Admin UI password hash (exit $?)."
                    fi
                    ;;
                *) ;;
            esac
            adopt_old_env_value "${key}" "${value}" "${env_file}" "the old Admin UI settings ${name}" \
                "Change it in the Admin UI of the running version" || exit $?
            count=$((count + 1))
        done <<< "${raw}"
        [[ "${count}" -eq 0 ]] || print_ok "Merged ${count} Admin UI setting(s) from ${name} into ${env_file}"
        return 0
    fi
    # What: "retire": the copy marks this state as merged
    # Why: a run that failed later must be able to repeat it
    # From: Issue #1683 | PR #2017
    local dir
    dir=$(volume_dir "${volume}") || exit $?
    cmp -s "${dir}/${name}" "${dir}/${name}.merged" || copy_with_attributes --content "${dir}/${name}" "${dir}/${name}.merged" \
        || die "Failed to mark the old Admin UI settings as merged in ${volume} (exit $?)."
}

# What: sets key $1 to $2 from old file $4 in env file $3
# Why: old files allow characters that the .env bars
# From: Issue #1683 | PR #2017
adopt_old_env_value() {
    env_value_is_safe "$2" \
        || die "$1 in $4 holds a character the .env cannot keep (${ENV_UNSAFE_CHARS_TEXT}). $5, then rerun setup.sh update."
    set_env_key "$1" "$2" "$3"
}

# What: syncs auto-update timer with AUTO_UPDATE_ENABLED
# Why: the .env value is the source of truth
# From: Issue #1683 | PR #1858
reconcile_auto_update_timer_state() {
    local env_file="$1" desired unit="${AUTO_UPDATE_TIMER_UNIT}" unit_name
    if ! host_unit_exists "${unit}"; then
        unit_name=$(host_unit_name "${unit}") || exit $?
        print_skip "Syncing the auto-update timer: ${unit_name} is not installed"
        return 0
    fi
    desired=$(env_flag AUTO_UPDATE_ENABLED "${env_file}") || exit $?
    if [[ "${desired}" = "1" ]]; then
        host_unit_enabled "${unit}" || host_unit_action "${unit}" enable
        host_unit_active "${unit}" || host_unit_action "${unit}" start
    else
        if host_unit_enabled "${unit}"; then host_unit_action "${unit}" disable; fi
        if host_unit_active "${unit}"; then host_unit_action "${unit}" stop; fi
    fi
}

# What: true when somebody stopped the stack by hand
# Why: a tick restarts only what Docker or a failure stopped
# From: Issue #1683 | PR #2017
stack_stopped_by_hand() {
    local install_dir="$1" env_file="$2" state rc=0 ids
    host_unit_exists "${STACK_UNIT}" || return 1
    case "$(host_service_manager)" in
        systemd)
            state=$(systemctl show -p ActiveState --value "${STACK_UNIT}") \
                || die "Failed to read the state of ${STACK_UNIT} (exit $?)."
            [[ "${state}" = inactive ]] || return 1
            ;;
        openrc)
            openrc_unit_status "${STACK_UNIT}" || rc=$?
            (( rc == 3 )) || return 1
            ;;
        *) return 1 ;;
    esac
    ids=$(stack_container_ids "${install_dir}" "${env_file}" --all) || return 1
    [[ -z "${ids}" ]]
}

# What: one convergence run: reconcile, then compose up
# Why: a failed reconcile must not stop the drift repair
# From: Issue #819
cmd_converge_tick() {
    local stack_dir="${1:-${DEFAULT_INSTALL_DIR}}" rc=0 unit_name unit_cmd
    # What: a tick beside a running setup.sh does nothing
    # Why: the next tick repairs what is left
    # From: Issue #1683 | PR #2017
    if ! try_operation_lock converge-tick; then
        print_skip "Converge tick: ${OPERATION_LOCK_HOLDER:-another setup.sh run} is in progress"
        return 0
    fi
    local install_dir env_file
    install_dir=$(resolve_stack_dir "${stack_dir}") || exit $?
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    # What: a stack that stopped with Docker starts too
    # Why: OpenRC does not start it by itself
    # From: Issue #1683 | PR #2017
    if [[ -e "${STACK_STOPPED_BY_DOCKER}" ]]; then
        if ! host_unit_active "${DOCKER_UNIT}"; then
            print_skip "Converge tick: Docker is stopped"
            return 0
        fi
        host_unit_action "${STACK_UNIT}" start
    fi
    if [[ -f "${env_file}" ]] && stack_stopped_by_hand "${install_dir}" "${env_file}"; then
        unit_name=$(host_unit_name "${STACK_UNIT}") || exit $?
        unit_cmd=$(host_unit_command "${STACK_UNIT}" start) || exit $?
        print_skip "Converge tick: ${unit_name} was stopped; start it with: ${unit_cmd}"
        return 0
    fi
    ( cmd_converge_reconcile "${stack_dir}" ) || rc=$?
    [[ "${rc}" -eq 0 ]] || print_error "converge-reconcile failed (exit ${rc}); compose up runs anyway."
    cmd_compose "${stack_dir}" up -d --remove-orphans || exit $?
    return "${rc}"
}

# What: syncs the auto-update timer with the .env per tick
# Why: the ui writes the .env; the next compose up reads it
# From: Issue #1683 | PR #2017
cmd_converge_reconcile() {
    local install_dir="${1:-${DEFAULT_INSTALL_DIR}}" env_file

    install_dir=$(resolve_stack_dir "${install_dir}") || exit $?
    # What: a tick before the first install does nothing
    # Why: no compose file or .env exists to converge
    # From: Issue #1683 | PR #1858
    if [[ ! -f "${install_dir}/docker-compose.yml" ]]; then
        print_skip "Converge tick: ${install_dir}/docker-compose.yml does not exist yet"
        return 0
    fi
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    if [[ ! -f "${env_file}" ]]; then
        print_skip "Converge tick: ${env_file} does not exist yet"
        return 0
    fi
    reconcile_auto_update_timer_state "${env_file}"
}

# What: read-only diagnostics that never repair
# Why: they run when the stack state is unknown
# From: Issue #1683 | PR #1858
cmd_debug() {
    local install_dir="${1:-${DEFAULT_INSTALL_DIR}}"
    local env_file
    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?

    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    local cache_dir
    cache_dir=$(prod_state_dir_for_key CACHE_DIR "${env_file}") || exit $?

    print_step "Container status"
    stack_compose "${install_dir}" "${env_file}" ps || print_error "docker compose ps failed (exit $?)."

    local log_lines
    log_lines=$(prod_env_default SETUP_STATUS_LOG_LINES) || exit $?
    print_step "Logs (last ${log_lines} lines per service)"
    # What: logs of every service the compose files define
    # Why: a fixed list misses profile services
    # From: Issue #1683 | PR #1858
    local svc
    local -a services=()
    if stack_services_into services "${install_dir}" "${env_file}"; then
        for svc in "${services[@]}"; do
            [[ -n "${svc}" ]] || continue
            printf '\n%s--- %s ---%s\n' "${BOLD}" "${svc}" "${RESET}"
            stack_compose "${install_dir}" "${env_file}" logs --tail="${log_lines}" "${svc}" 2>&1 \
                || print_error "Logs of ${svc} failed (exit $?)."
        done
    else
        print_error "Cannot list the compose services of ${install_dir} (exit $?)."
    fi

    print_step "Cache usage"
    if [[ -d "${cache_dir}" ]]; then
        du -sh "${cache_dir}" || print_error "Failed to measure ${cache_dir} (exit $?)."
    elif [[ -n "${cache_dir}" ]]; then
        print_warn "Directory not found: ${cache_dir}"
    fi

    print_step "Network (LAN IPs)"
    local addrs
    if addrs=$(host_ipv4_addresses lan); then
        print_host_addresses "${addrs}"
    else
        print_host_addresses_failed "$?"
    fi

    # What: the gate's functional probe, in a subshell
    # Why: debug shows the cause the update would stop on
    # From: Issue #1683 | PR #1858
    print_step "Health checks"
    set_health_context "${install_dir}" "${env_file}"
    if ( verify_stack_functional_health ); then
        print_ok "The functional probe of the health gate passes"
    else
        print_warn "The functional probe of the health gate fails; see above."
    fi
}

# What: path of the SOT dir $1 below the SOT dir $2
# Why: the host has the same tree under another root
# From: Issue #1683
sot_dir_below() {
    local dir base
    dir=$(prod_env_default "$1") || exit $?
    base=$(prod_env_default "$2") || exit $?
    [[ "${dir}" == "${base}"/* ]] || die "$1 (${dir}) is not below $2 (${base})."
    printf '%s\n' "${dir#"${base}"/}"
}

# What: every secret env key setup.sh makes and redacts
# Why: one list; generation refuses a key not on it
# From: Issue #762 | PR #1858
managed_secret_env_keys() {
    sot_list_keys managed_secrets
}

# What: "KEY generator" rows of one owner, or a key's kind
# Why: only the SOT says which generator a secret needs
# From: Issue #1683 | PR #1912
managed_secret_rows() {
    local owner="$1" key="${2:-}" rows
    rows=$(lancache_sot_list managed_secrets runtime) || exit $?
    awk -v o="${owner}" -v k="${key}" '$3 == o && (k == "" || $1 == k) { print $1, $2 }' <<< "${rows}"
}

# What: one managed secret, made by its SOT generator
# Why: no generator name beside runtime.managed_secrets
# From: Issue #1683 | PR #1912
generate_managed_secret() {
    local key="$1" owner="$2" row
    row=$(managed_secret_rows "${owner}" "${key}") || exit $?
    [[ "${row}" == "${key} "?* && "${row}" != *$'\n'* ]] \
        || die "SOT runtime.managed_secrets needs one ${owner} row for ${key}."
    generate_secret_value "${key}" "${row#"${key} "}"
}

# What: true for a managed secret or a secret-shaped key
# Why: no secret may show in a bundle or an error text
# From: Issue #762 | PR #2017
env_key_is_secret() {
    local key="$1" managed
    managed=$(managed_secret_env_keys) || exit $?
    list_has "${key}" "${managed}" && return 0
    # What: a key naming a property of a secret is plain
    # Why: redacting a value like "none" garbles the bundle
    # From: Issue #1683 | PR #1912
    [[ "${key}" =~ _(PERSISTENCE|MODE|POLICY|ENABLED|TTL|SECONDS)$ ]] && return 1
    [[ "${key}" =~ (PASSWORD|SECRET|TOKEN|TSIG|CREDENTIAL|_KEY) ]]
}

# What: each set secret value, one per line, longest first
# Why: values also leak in compose config and logs
# From: Issue #782
logbundle_collect_secret_values() {
    local -a env_files=("$@") forms=()
    local -A key_set=()
    local key env_file value keys i line _ENV_P_FILE_ONLY=1

    keys=$(managed_secret_env_keys) || die "Cannot list the secret env keys (exit $?)."
    while IFS= read -r key; do
        [[ -n "${key}" ]] && key_set["${key}"]=1
    done <<< "${keys}"
    # What: every form a secret can take in the bundle
    # Why: value and raw text of each statement differ
    # From: Issue #1683
    for env_file in "${env_files[@]}"; do
        [[ -f "${env_file}" ]] || continue
        if ! env_file_parse "${env_file}"; then
            print_warn "${env_file} is withheld from the bundle: compose cannot read it (${_ENV_P_ERROR})." >&2
            # What: its secrets are collected by line
            # Why: container logs may hold them
            # From: Issue #1683
            while IFS= read -r line || [[ -n "${line}" ]]; do
                key="${line%%[=:]*}"
                [[ "${key}" != "${line}" ]] || continue
                env_key_is_secret "${key}" || continue
                value="${line:${#key}+1}"
                trim_blanks value
                forms+=("${value}" "${value%% \#*}")
                value="${value#[\"\']}"
                forms+=("${value%%[\"\']*}")
            done < "${env_file}" || die "Failed to read ${env_file} (exit $?); no log bundle was written."
            continue
        fi
        for i in "${!_ENV_P_KEY[@]}"; do
            key="${_ENV_P_KEY[i]}"
            env_key_is_secret "${key}" || continue
            key_set["${key}"]=1
            value="${_ENV_P_RAW[i]}"
            [[ "${value}" != [\"\']* ]] || value="${value:1:${#value}-2}"
            forms+=("${_ENV_P_VALUE[i]}" "${value}")
        done
    done
    for key in "${!key_set[@]}"; do
        _ENV_P_FILE_ONLY=""
        ! _env_process_value "${key}" || forms+=("${_ENV_P_PROC}")
    done

    # What: a value also shows with $ written as $$
    # Why: compose config escapes $ that way
    # From: Issue #1683
    for value in "${forms[@]}"; do
        [[ -n "${value}" ]] || continue
        # What: skips default placeholder secrets
        # Why: redacting placeholders clutters logs
        # From: Issue #782
        secret_value_is_placeholder "${value}" && continue
        printf '%s\n' "${value}" "${value//\$/\$\$}"
    # What: sorts secrets longest first
    # Why: a shorter value would corrupt a longer one
    # From: Issue #782
    done | sort -u | awk '{ print length, $0 }' | sort -k1,1nr | awk '{ sub(/^[^ ]+ /, ""); print }'
}

# What: replaces every secret value with [REDACTED]
# Why: a regex would misread + and / of base64 values
# From: Issue #1683 | PR #1858
logbundle_redact_stream() {
    local secrets_file="$1"
    local content="" secret
    # What: reads all input; the dot keeps trailing newlines
    # Why: a failed read must stop the bundle, not cut it
    # From: Issue #1683 | PR #1912
    content=$(cat && printf .) || die "Cannot read the log bundle input for redaction (exit $?)."
    content="${content%.}"
    if [[ -f "${secrets_file}" ]]; then
        while IFS= read -r secret; do
            [[ -n "${secret}" ]] || continue
            content="${content//"${secret}"/[REDACTED]}"
        done < "${secrets_file}" || exit $?
    fi
    printf '%s' "${content}"
}

# What: runs a command; a failed one adds "(exit N)"
# Why: an empty output would hide a failed command
# From: Issue #1683
output_with_exit() {
    local text rc=0
    text=$("$@" 2>&1) || rc=$?
    [[ "${rc}" -eq 0 ]] || text+="${text:+$'\n'}(exit ${rc})"
    printf '%s\n' "${text}"
}

# What: writes a command's redacted output and exit status
# Why: a failed check is evidence, not a silent abort
# From: Issue #1683 | PR #1858
logbundle_capture() {
    local secrets_file="$1" out="$2"
    shift 2
    output_with_exit "$@" | logbundle_redact_stream "${secrets_file}" > "${out}" \
        || die "Failed to write ${out} (exit $?)."
}

# What: prints env file $1; secret keys show [REDACTED]
# Why: the bundle may be posted in a public issue
# From: Issue #1683 | PR #1858
logbundle_redact_env_file() {
    local src="$1" line i j n=0 _ENV_P_FILE_ONLY=1
    local -A drop=() head=()
    if [[ ! -f "${src}" ]]; then
        print_skip "Redacting ${src}: the file does not exist; its copy stays empty"
        return 0
    fi
    # What: an unreadable file is left out of the bundle
    # Why: no line of it can be known to hold no secret
    # From: Issue #1683
    if ! env_file_parse "${src}"; then
        printf '# %s withheld: compose cannot read it (%s)\n' "${src##*/}" "${_ENV_P_ERROR}"
        return 0
    fi
    # What: all lines of a secret statement become one
    # Why: export, spaces and quoted lines hide it too
    # From: Issue #1683
    for i in "${!_ENV_P_KEY[@]}"; do
        env_key_is_secret "${_ENV_P_KEY[i]}" || continue
        head[${_ENV_P_FIRST[i]}]+="${_ENV_P_KEY[i]}=[REDACTED]"$'\n'
        for (( j = _ENV_P_FIRST[i]; j <= _ENV_P_LAST[i]; j++ )); do
            drop[${j}]=1
        done
    done
    while IFS= read -r line || [[ -n "${line}" ]]; do
        n=$((n + 1))
        if [[ -n "${drop[${n}]:-}" ]]; then
            printf '%s' "${head[${n}]:-}"
            continue
        fi
        printf '%s\n' "${line}"
    done < "${src}"
}

# What: lists known-good snapshot volumes with ls only
# Why: the log bundle shows names and sizes, no content
# From: Issue #1683 | PR #1858
logbundle_named_volume_listing() {
    local secrets_file="$1" install_dir="$2" env_file="$3" base_name="$4" subpath="$5" out="$6"
    if ! command_available docker; then
        printf 'docker not available; skipped\n' > "${out}" || exit $?
        return 0
    fi
    local volume project prc=0
    project=$(compose_config_value "${install_dir}" "${env_file}" --project) || prc=$?
    [[ "${prc}" -ne 0 ]] || volume=$(compose_project_volumes "${project}" "${base_name}") || prc=$?
    if [[ "${prc}" -ne 0 ]]; then
        printf 'volume lookup failed (exit %s); see the setup.sh output\n' "${prc}" > "${out}" || exit $?
        return 0
    fi
    if [[ -z "${volume}" ]]; then
        printf 'no volume labeled %s in project %s (not created yet or unlabeled)\n' \
            "${base_name}" "${project}" > "${out}" || exit $?
        return 0
    fi
    if [[ "${volume}" == *$'\n'* ]]; then
        printf 'several volumes labeled %s in project %s; none listed:\n%s\n' \
            "${base_name}" "${project}" "${volume}" > "${out}" || exit $?
        return 0
    fi
    local dir
    if ! dir=$(volume_dir "${volume}" 2>&1); then
        printf '%s\n' "${dir}" > "${out}" || exit $?
        return 0
    fi
    if [[ -e "${dir}/${subpath}" ]]; then
        logbundle_host_path_listing "${secrets_file}" "${dir}/${subpath}" "${out}"
    else
        printf '(no snapshots yet)\n' > "${out}"
    fi
}

# What: lists a known-good snapshot host path directly
# Why: Kea's snapshot path is a plain bind mount
# From: Issue #1683 | PR #1858
logbundle_host_path_listing() {
    local secrets_file="$1" dir="$2" out="$3"
    if [[ -d "${dir}" ]]; then
        logbundle_capture "${secrets_file}" "${out}" ls -laR "${dir}"
    else
        printf 'directory %s not found\n' "${dir}" > "${out}"
    fi
}

# What: redacted issue log bundle; the body is a subshell
# Why: its EXIT trap reads the state; nothing leaks out
# From: Issue #1683 | PR #1858
cmd_create_logs_for_issue() (
    local install_dir="${DEFAULT_INSTALL_DIR}"
    local dest_root="${BACKUP_ROOT}"
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --dest) require_value "$1" "${2:-}"; dest_root="$2"; shift 2 ;;
            *) install_dir="$1"; shift ;;
        esac
    done
    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?
    dest_root=$(realpath -m "${dest_root}") || exit $?
    install_missing_tools tar

    local env_file="" state_dir=""
    stack_env_context "${install_dir}" env_file state_dir

    local -a env_files=("${env_file}")
    [[ ! -f "${env_file}.local" ]] || env_files+=("${env_file}.local")

    local stamp archive dock_ver comp_ver kern_ver upt_ver os_name os_ver_id os_ver_num
    stamp=$(utc_stamp) || exit $?
    dest="${dest_root}/.create-logs-for-issue-${stamp}"
    umask 077 || exit $?

    # What: the exit frame removes the workspace as well
    # Why: it holds secrets and must not outlive this run
    # From: Issue #1683 | PR #2017
    on_exit ""
    WORK_PATHS+=("${dest}")
    mkdir -p "${dest_root}" "${dest}/logs" "${dest}/env" "${dest}/known-good-snapshots" \
        || die "Failed to create the bundle directories under ${dest_root} (exit $?)."
    work_path secrets_file
    chmod 600 "${secrets_file}" || die "Failed to restrict ${secrets_file} (exit $?)."

    print_step "Collecting diagnostic bundle for issue report"

    logbundle_collect_secret_values "${env_files[@]}" > "${secrets_file}" \
        || die "Cannot collect the secret values to redact (exit $?); no log bundle was written."

    # What: writes Docker, Compose, disk and distro facts
    # Why: the fuller version strings help triage
    # From: Issue #1683 | PR #1858
    {
        printf 'Generated: %s UTC\n' "${stamp}"
        printf 'Install directory: %s\n' "${install_dir}"
        dock_ver=$(output_with_exit docker --version) || exit $?
        printf 'Docker: %s\n' "${dock_ver}"
        comp_ver=$(output_with_exit compose_v2_version) || exit $?
        printf 'Docker Compose: %s\n' "${comp_ver}"
        kern_ver=$(output_with_exit uname -srm) || exit $?
        printf 'Kernel: %s\n' "${kern_ver}"
        os_name=$(os_release_field PRETTY_NAME) || exit $?
        if [[ -z "${os_name}" ]]; then
            os_ver_id=$(os_release_field ID) || exit $?
            os_ver_num=$(os_release_field VERSION_ID) || exit $?
            os_name="${os_ver_id} ${os_ver_num}"
        fi
        trim_blanks os_name
        printf 'OS: %s\n' "${os_name:-unknown}"
        printf '\nDisk usage:\n'
        output_with_exit df -h
        # What: uptime, memory and processes of the host
        # Why: load and memory help to triage a report
        # From: Issue #1683 | PR #1980
        upt_ver=$(output_with_exit uptime) || exit $?
        printf '\nUptime: %s\n' "${upt_ver}"
        printf '\nMemory:\n'
        output_with_exit free -m
        printf '\nProcesses (by memory):\n'
        output_with_exit ps aux --sort=-rss
    } | logbundle_redact_stream "${secrets_file}" > "${dest}/host-facts.txt" || exit $?

    print_step "Container status and configuration"
    logbundle_capture "${secrets_file}" "${dest}/compose-ps.txt" stack_compose "${install_dir}" "${env_file}" ps
    # What: config output is redacted like logs
    # Why: config re-interpolates ${VAR} secret values
    # From: Issue #1683 | PR #1858
    logbundle_capture "${secrets_file}" "${dest}/compose-config.txt" stack_compose "${install_dir}" "${env_file}" config

    print_step "Collecting service logs"
    local -a services=()
    local slrc=0 list_err="${dest}/logs/_service-list-error.raw"
    # What: compose's error text goes to a file, redacted
    # Why: it can name values of the .env; the raw file goes
    # From: Issue #1683 | PR #2017
    stack_services_into services "${install_dir}" "${env_file}" 2> "${list_err}" || slrc=$?
    if [[ "${slrc}" -ne 0 ]]; then
        { printf 'service list failed (exit %s): ' "${slrc}"; cat "${list_err}"; } \
            | logbundle_redact_stream "${secrets_file}" > "${dest}/logs/_service-list-error.log" || exit $?
        print_warn "Could not list the compose services; see logs/_service-list-error.log in the bundle."
        services=()
    fi
    rm -f -- "${list_err}" || die "Failed to remove ${list_err} (exit $?); no log bundle was written."
    local svc log_lines
    log_lines=$(prod_env_default SETUP_LOGBUNDLE_LOG_LINES) || exit $?
    for svc in "${services[@]}"; do
        [[ -n "${svc}" ]] || continue
        print_ok "Logs: ${svc}"
        logbundle_capture "${secrets_file}" "${dest}/logs/${svc}.log" \
            stack_compose "${install_dir}" "${env_file}" logs --no-color --timestamps --tail="${log_lines}" "${svc}"
    done

    print_step "Redacting configuration"
    local env_copy one_env
    for one_env in "${env_files[@]}"; do
        env_copy="${dest}/env/${one_env##*/}"
        logbundle_redact_env_file "${one_env}" | logbundle_redact_stream "${secrets_file}" > "${env_copy}" \
            || die "Failed to finish ${env_copy} (exit $?)."
    done

    print_step "Known-good-snapshot directory listings"
    # What: zone and stack states in the ui data volume
    # Why: the ui keeps them below UI_DATA_DIR (SOT)
    # From: Issue #1683 | PR #2020
    local snap_key snap_dir
    for snap_key in DNS_SNAPSHOT_DIR STACK_SNAPSHOT_DIR; do
        snap_dir=$(sot_dir_below "${snap_key}" UI_DATA_DIR) || exit $?
        logbundle_named_volume_listing "${secrets_file}" "${install_dir}" "${env_file}" ui-data "${snap_dir}" \
            "${dest}/known-good-snapshots/${snap_key,,}.txt"
    done
    # What: Kea snapshots: host path, then named volume
    # Why: pre-v0.3.0 dev stacks use a named volume
    # From: Issue #1683 | PR #1858
    local kea_dir
    kea_dir=$(prod_state_dir_for_key KEA_DATA_DIR "${env_file}" "${state_dir}") \
        || die "Cannot resolve KEA_DATA_DIR of ${install_dir} (exit $?)."
    snap_dir=$(sot_dir_below KEA_CONFIG_SNAPSHOT_DIR KEA_DATA_DIR) || exit $?
    if [[ -d "${kea_dir}" ]]; then
        logbundle_host_path_listing "${secrets_file}" "${kea_dir}/${snap_dir}" "${dest}/known-good-snapshots/kea.txt"
    else
        logbundle_named_volume_listing "${secrets_file}" "${install_dir}" "${env_file}" kea-data "${snap_dir}" \
            "${dest}/known-good-snapshots/kea.txt"
    fi

    cat > "${dest}/README.txt" <<EOF || die "Failed to write ${dest}/README.txt."
LanCache-NG diagnostic bundle created at ${stamp} UTC
Install directory: ${install_dir}

Contents:
  host-facts.txt              Docker/Compose versions, kernel, disk, uptime, memory, processes
  compose-ps.txt               docker compose ps
  compose-config.txt           docker compose config (resolved)
  logs/<service>.log           docker compose logs --tail=${log_lines} per service
  env/.env, env/.env.local      configuration, with secrets redacted
  known-good-snapshots/        directory listings only (no file content)

Every credential-shaped value (API keys, TSIG keys, passwords, tokens) has
been replaced with [REDACTED] everywhere it could appear in this bundle.
Review the contents before attaching this archive to a GitHub issue --
automatic upload is intentionally not part of this tool.
EOF

    archive=$(archive_path "${dest_root}/lancache-ng-issue-logs-${stamp}") || exit $?
    write_compressed_tar "${archive}" "${dest_root}" "${dest##*/}" \
        || die "Failed to write ${archive} (exit $?)."

    print_ok "Diagnostic bundle written: ${archive}"
    printf '\n%sAttach this file to your GitHub issue:%s %s\n\n' "${BOLD}" "${RESET}" "${archive}"
)

# What: takes --yes or -y out of the arguments
# Why: the option may stand at any place
# From: Issue #1683
split_yes_option() {
    local -n _yes_ref="$1" _rest_ref="$2"
    local arg
    shift 2
    _yes_ref=0 _rest_ref=()
    for arg in "$@"; do
        case "${arg}" in
            --yes|-y) _yes_ref=1 ;;
            *) _rest_ref+=("${arg}") ;;
        esac
    done
}

# What: rolls the stack, Kea or a zone back to a state
# Why: works when the Admin UI is unreachable
# From: Issue #1683 | PR #1858
cmd_reset_to_last_known_good_config() {
    local service="" install_dir="${DEFAULT_INSTALL_DIR}" snapshot_id="" zone="" assume_yes=0
    local -a positional=()
    split_yes_option assume_yes positional "$@"
    # What: users name a service either way
    # Why: one name from here on; pdns is dns, dhcp is kea
    # From: Issue #1683 | PR #1912
    case "${positional[0]:-}" in
        pdns) service=dns ;;
        dhcp) service=kea ;;
        *) service="${positional[0]:-}" ;;
    esac
    local -a rest=("${positional[@]:1}")
    # What: the next word is install-dir if it is a path
    # Why: install-dir is optional; zones and ids hold no /
    # From: Issue #1683 | PR #2017
    if [[ "${rest[0]:-}" == */* || ( -n "${rest[0]:-}" && -d "${rest[0]}" ) ]]; then
        install_dir="${rest[0]}"
        rest=("${rest[@]:1}")
    fi
    # What: normalizes install-dir to an absolute path
    # Why: a relative path would double env_file's path
    # From: Issue #1683 | PR #1858
    install_dir=$(resolve_stack_dir "${install_dir}") || exit $?
    require_primary_dir reset-to-last-known-good-config "${install_dir}"

    # What: then zone and snapshot (DNS) or snapshot (Kea)
    # Why: DNS snapshots are per zone; Kea has one file
    # From: Issue #1683 | PR #2017
    if [[ "${service}" = dns ]]; then
        zone="${rest[0]:-}" snapshot_id="${rest[1]:-}"
    else
        snapshot_id="${rest[0]:-}"
    fi

    case "${service}" in
        stack)
            reset_stack_to_last_known_good_config "${install_dir}" "${snapshot_id}" "${assume_yes}"
            ;;
        kea)
            reset_kea_to_last_known_good_config "${install_dir}" "${snapshot_id}" "${assume_yes}"
            ;;
        dns)
            reset_dns_to_last_known_good_config "dns" "${install_dir}" "${zone}" "${snapshot_id}" "${assume_yes}"
            ;;
        "")
            print_command_help reset-to-last-known-good-config >&2 || exit $?
            die "reset-to-last-known-good-config needs a service."
            ;;
        *)
            print_command_help reset-to-last-known-good-config >&2 || exit $?
            die "Unknown service '${service}' for reset-to-last-known-good-config."
            ;;
    esac
}

# What: lists finalized Kea snapshot ids, oldest first
# Why: staging dirs are skipped; ids are fixed-width digits
# From: Issue #1683 | PR #1858
list_kea_snapshot_ids() {
    local snapshot_root="$1" file="$2" entry id
    local -a ids=()
    for entry in "${snapshot_root}"/*/; do
        [[ -e "${entry}" ]] || continue
        id=$(basename "${entry}") || exit $?
        [[ "${id}" =~ ^[0-9]+$ ]] || continue
        [[ -f "${entry}${file}" ]] || continue
        ids+=("${id}")
    done
    [[ ${#ids[@]} -eq 0 ]] && return 0
    printf '%s\n' "${ids[@]}" | sort
}

# What: POSTs JSON; sets the reply body and HTTP code
# Why: a caller must tell no link from a refused request
# From: Issue #1683 | PR #1858
http_post_json() {
    local -n _post_body_ref="$1" _post_code_ref="$2"
    local url="$3" body="$4" user="${5:-}" token="${6:-}" out cfg
    # What: body on stdin, login via a -K config pipe
    # Why: argv caps one arg at 128 KiB and shows secrets
    # From: Issue #1304 | PR #1550
    cfg=$(curl_user_config "${user}" "${token}") || return 1
    # What: 600 s for a reply
    # Why: a save in the Admin UI may take that long
    # From: Issue #1683 | PR #2044
    out=$(printf '%s' "${body}" | curl "${CURL_LIMITS[@]}" --speed-time 600 -sS -w '\n%{http_code}' \
        -H "Content-Type: application/json" --data-binary @- \
        -K <(printf '%s\n' "${cfg}") "${url}") || return 1
    _post_code_ref="${out##*$'\n'}"
    _post_body_ref="${out%$'\n'*}"
    [[ "${_post_code_ref}" =~ ^[0-9]{3}$ ]] || return 2
    [[ "${_post_code_ref}" == 2* ]] || return 3
}

# What: posts $4 to $2 at URL $3; every failure ends the run
# Why: the text must say if the link or the request failed
# From: Issue #1683
http_post_or_die() {
    local -n _post_out="$1"
    local who="$2" url="$3" code
    http_post_json _post_out code "${url}" "$4" "${7:-}" "${8:-}" || case $? in
        1) die "Failed to connect to ${who} at ${url}. $5" ;;
        2) die "Unrecognized response from ${who} at ${url}." ;;
        *) die "${who^} rejected the request with HTTP ${code}. ${6:+$6 }Response: ${_post_out}" ;;
    esac
}

# What: curl config line for Basic auth; none if no user
# Why: quotes and backslashes in the token stay literal
# From: Issue #1304 | PR #1550
curl_user_config() {
    local cred
    [[ -n "$1" ]] || return 0
    cred=$(printf '%s:%s' "$1" "$2" | sed 's/\\/\\\\/g; s/"/\\"/g') || exit $?
    printf 'user = "%s"\n' "${cred}"
}

# What: values of a jq filter on JSON; null prints ""
# Why: grep cannot read escapes, nesting or absent fields
# From: Issue #1683 | PR #1858
json_value() {
    local filter="$1" json="$2"
    shift 2
    jq -r "$@" "(${filter}) | if . == null then \"\" elif type == \"string\" then . else tojson end" <<< "${json}"
}

# What: one jq value of the rendered compose config
# Why: compose owns ports and mounts; setup keeps no copy
# From: Issue #1683 | PR #1858
compose_config_value() {
    local install_dir="$1" env_file="$2" mode="$3" filter cfg value cache_dir
    local -a args=()
    shift 3
    # What: modes: --project, --volume <key>, --cache, or jq
    # Why: callers ask a name, not compose's JSON layout
    # From: Issue #1683 | PR #1858
    case "${mode}" in
        --project) filter='.name | strings' ;;
        --volume) filter=".volumes[\$k].name | strings" args=(--arg k "$1") ;;
        --cache)
            cache_dir=$(prod_state_dir_for_key CACHE_DIR "${env_file}") || exit $?
            # What: one cache volume, or only bind mounts
            # Why: v0.3 binds CACHE_DIR; mix or none = error
            # From: Issue #1683 | PR #1858
            filter="[.volumes[]? | select(.driver_opts.device == \$dir) | .name] as \$n
                | [.services[]?.volumes[]? | select(.type == \"bind\" and .source == \$dir)] as \$b
                | if (\$n | length) == 1 and (\$b | length) == 0 then \$n[0]
                  elif (\$n | length) == 0 and (\$b | length) > 0 then \"\"
                  else error(\"CACHE_DIR \\(\$dir): \\(\$n | length) volume(s), \\(\$b | length) bind mount(s)\") end"
            args=(--arg dir "${cache_dir}") ;;
        *) filter="${mode}" args=("$@") ;;
    esac
    cfg=$(stack_compose "${install_dir}" "${env_file}" config --format json) \
        || die "Cannot render the compose config of ${install_dir} (exit $?)."
    value=$(json_value "${filter}" "${cfg}" "${args[@]}") \
        || die "Cannot read ${mode} from the compose config of ${install_dir} (exit $?)."
    [[ "${mode}" != --project && "${mode}" != --volume || -n "${value}" ]] \
        || die "The compose config of ${install_dir} has no name for ${mode} ${1:-}."
    printf '%s\n' "${value}"
}

# What: one Kea HTTP control command, as the UI sends it
# Why: the ui may be unreachable when this is needed
# From: Issue #1683 | PR #1858
kea_ctrl_send() {
    local response
    http_post_or_die response "Kea's control API" "$1" "$4" "Is the dhcp container running?" "" "$2" "$3"
    printf '%s\n' "${response}"
}

# What: one Kea command that must carry result 0
# Why: Kea answers per service; result 0 means success
# From: Issue #1683 | PR #1912
kea_ctrl_post() {
    local response
    response=$(kea_ctrl_send "$@") || exit $?
    kea_reply_check "${response}"
    printf '%s\n' "${response}"
}

# What: stops unless a Kea reply carries result 0
# Why: Kea answers HTTP 200 even when a command failed
# From: Issue #1683 | PR #1912
kea_reply_check() {
    local response="$1" result_code result_text
    result_code=$(json_value 'if type == "array" then .[0] else . end | .result' "${response}") \
        || die "Unrecognized response from Kea's control API: ${response}"
    result_text=$(json_value 'if type == "array" then .[0] else . end | .text' "${response}") \
        || die "Unrecognized response from Kea's control API: ${response}"
    [[ "${result_code}" =~ ^-?[0-9]+$ ]] || die "Unrecognized response from Kea's control API: ${response}"
    if [[ "${result_code}" != "0" ]]; then
        die "Kea's control API rejected the command (result=${result_code}): ${result_text:-<no message>}"
    fi
}

# What: one dhcp4 command; the config is its arguments
# Why: the control agent forwards only to a named service
# From: Issue #1683 | PR #1858
kea_dhcp4_command() {
    local body="{\"command\":\"$4\",\"service\":[\"dhcp4\"]"
    [[ $# -lt 5 ]] || body+=",\"arguments\":$5"
    kea_ctrl_post "$1" "$2" "$3" "${body}}"
}

# What: lists snapshots "id seconds" of $2, newest first
# Why: the operator must see what a rollback can go to
# From: Issue #1683
choose_snapshot() {
    local -n _snapshot_ref="$1"
    local heading="$3" none="$4" unknown="$5" idx id when
    local -a entries=()
    [[ -n "$2" ]] || die "${none}"
    mapfile -t entries <<< "$2" || exit $?
    print_step "${heading}"
    for (( idx = ${#entries[@]} - 1; idx >= 0; idx-- )); do
        id="${entries[${idx}]%% *}"
        when=$(output_with_exit date -u -d "@${entries[${idx}]#* }" '+%Y-%m-%d %H:%M:%S') || exit $?
        when=$(lines_joined ' ' "${when}") || exit $?
        printf '  %s  (%s UTC)\n' "${id}" "${when}"
    done
    if [[ -z "${_snapshot_ref}" ]]; then
        _snapshot_ref="${entries[0]%% *}"
        print_warn "No snapshot id given; defaulting to the newest: ${_snapshot_ref}"
        return 0
    fi
    list_has "${_snapshot_ref}" "${entries[@]%% *}" || die "${unknown}"
}

# What: rolls Kea back to a snapshot over HTTP control
# Why: a bad snapshot must fail before Kea takes it
# From: Issue #1683 | PR #1858
reset_kea_to_last_known_good_config() {
    local install_dir="$1" snapshot_id="$2" assume_yes="${3:-0}"
    local env_file kea_dir snapshot_root snapshot_file
    local kea_ctrl_host kea_ctrl_user kea_ctrl_token kea_ctrl_url kea_ctrl_port loopback_ip any_ip
    local -a snapshot_ids=()
    local sid config_json entry_list=""

    env_file=$(require_stack_env_file "${install_dir}") || exit $?
    install_missing_tools curl jq

    require_env_value KEA_CTRL_TOKEN "${env_file}" "Kea's control API needs it."
    kea_ctrl_token=$(get_env_var KEA_CTRL_TOKEN "${env_file}") || exit $?

    # What: the address and port Kea's agent really uses
    # Why: .env may change both; else the SOT default holds
    # From: Issue #1683 | PR #1858
    kea_ctrl_host=$(env_or_sot_default KEA_CTRL_ADDRESS "${env_file}") || exit $?
    kea_ctrl_port=$(env_or_sot_default KEA_CTRL_PORT "${env_file}") || exit $?
    uint_in_range "${kea_ctrl_port}" 1 65535 || die "KEA_CTRL_PORT is not a port number: ${kea_ctrl_port}"
    loopback_ip=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
    any_ip=$(prod_env_default ANY_BIND_IP) || exit $?
    # What: an any-address agent is called on loopback
    # Why: dhcp uses host networking; 0.0.0.0 is no target
    # From: Issue #1683 | PR #1858
    [[ "${kea_ctrl_host}" != "${any_ip}" ]] || kea_ctrl_host="${loopback_ip}"
    kea_ctrl_user=$(prod_env_default KEA_CTRL_USER) || exit $?
    kea_ctrl_url="http://$(host_port "${kea_ctrl_host}" "${kea_ctrl_port}")/" || exit $?

    kea_dir=$(prod_state_dir_for_key KEA_DATA_DIR "${env_file}") \
        || die "Cannot resolve KEA_DATA_DIR of ${install_dir} (exit $?)."
    snapshot_root=$(sot_dir_below KEA_CONFIG_SNAPSHOT_DIR KEA_DATA_DIR) || exit $?
    snapshot_root="${kea_dir}/${snapshot_root}"
    snapshot_file=$(prod_env_default KEA_CONFIG_SNAPSHOT_FILE) || exit $?
    [[ -d "${snapshot_root}" ]] \
        || die "No known-good Kea config snapshots found at ${snapshot_root}."

    sid=$(list_kea_snapshot_ids "${snapshot_root}" "${snapshot_file}") || die "Cannot list the snapshots under ${snapshot_root} (exit $?)."
    [[ -z "${sid}" ]] || mapfile -t snapshot_ids <<< "${sid}" || exit $?
    for sid in "${snapshot_ids[@]}"; do
        # What: the newest entry goes to the top of the list
        # Why: 10#, as zero-padded ids would parse as octal
        # From: Issue #1683 | PR #1858
        entry_list="${sid} $(( 10#${sid} / 1000000000 ))${entry_list:+$'\n'}${entry_list}"
    done
    choose_snapshot snapshot_id "${entry_list}" "Known-good Kea config snapshots (oldest first)" \
        "No valid known-good Kea config snapshots found under ${snapshot_root}." \
        "Snapshot '${snapshot_id}' not found under ${snapshot_root}."
    confirm_snapshot_rollback "Kea" "${snapshot_id}" "${assume_yes}"

    config_json=$(cat "${snapshot_root}/${snapshot_id}/${snapshot_file}") || exit $?

    print_step "Validating snapshot ${snapshot_id} (config-test)"
    kea_dhcp4_command "${kea_ctrl_url}" "${kea_ctrl_user}" "${kea_ctrl_token}" config-test "${config_json}"
    print_ok "Snapshot validated."

    print_step "Applying snapshot ${snapshot_id} (config-set)"
    kea_dhcp4_command "${kea_ctrl_url}" "${kea_ctrl_user}" "${kea_ctrl_token}" config-set "${config_json}"
    print_ok "Snapshot applied to the running Kea server."

    print_step "Persisting snapshot ${snapshot_id} (config-write)"
    kea_dhcp4_command "${kea_ctrl_url}" "${kea_ctrl_user}" "${kea_ctrl_token}" config-write
    print_ok "Snapshot persisted to kea-dhcp4.conf."

    print_ok "Kea rolled back to known-good snapshot ${snapshot_id} (validated, applied, and persisted)."
    print_warn "This CLI fallback records no new known-good snapshot of the restored state; the next change of the DHCP settings in the Admin UI records one."
}

# What: zone as the ui lists it: lower case, final dot
# Why: dns_name_normalized owns case; the dot is the ui's
# From: Issue #1683 | PR #1858
canonical_dns_zone() {
    local normalized_zone
    normalized_zone=$(dns_name_normalized "$1") || exit $?
    printf '%s.\n' "${normalized_zone}"
}

# What: asks $2 unless --yes was given ($1); no ends the run
# Why: nothing changes without an explicit yes
# From: Issue #1683 | PR #1985
confirm_unless_yes() {
    [[ "$1" != 1 ]] || return 0
    confirm "$2" "N" || die "Cancelled; nothing was changed."
}

# What: asks before rolling $1 back to snapshot $2
# Why: a rollback takes effect at once
# From: Issue #1683 | PR #1858
confirm_snapshot_rollback() {
    confirm_unless_yes "$3" "Roll $1 back to snapshot $2 now? This applies immediately."
}

# What: runs one lancache-ng command in the ui container
# Why: zone and stack rollback are commands of the ui
# From: Issue #1683 | PR #1858
ui_container_exec() (
    local install_dir="$1" env_file="$2" out rc=0 ui_svc
    shift 2
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    out=$(stack_compose "${install_dir}" "${env_file}" exec -T "${ui_svc}" "$@" 2>&1) || rc=$?
    [[ ${rc} -eq 0 ]] || die "$* in the ui container failed (exit ${rc}): ${out}"
    printf "%s\n" "${out}" | tail -n 1
)

# What: rolls the whole stack back to a saved state
# Why: parts of different times would not fit together
# From: Issue #1683 | PR #2020
reset_stack_to_last_known_good_config() {
    local install_dir="$1" snapshot_id="$2" assume_yes="${3:-0}"
    local env_file body entry_list resp json_ok

    env_file=$(require_stack_env_file "${install_dir}") || exit $?
    install_missing_tools jq

    body=$(ui_container_exec "${install_dir}" "${env_file}" lancache-ng system snapshot list) || exit $?
    entry_list=$(json_value '.answer.snapshots[] | "\(.id) \(.created_unix)"' "${body}") \
        || die "Unrecognized snapshot list from the ui: ${body}"
    choose_snapshot snapshot_id "${entry_list}" "Saved stack states (oldest first)" \
        "No saved stack state found." "Stack state '${snapshot_id}' not found."
    confirm_snapshot_rollback "the whole stack" "${snapshot_id}" "${assume_yes}"

    print_step "Restoring stack state ${snapshot_id} (settings, Kea, zones)"
    resp=$(ui_container_exec "${install_dir}" "${env_file}" \
        lancache-ng system snapshot restore "${snapshot_id}") || exit $?
    json_value '.answer.report[]?' "${resp}" | sed 's/^/  /' || exit $?
    json_ok=$(json_value .answer.ok "${resp}") || die "Unrecognized restore answer: ${resp}"
    [[ "${json_ok}" == "true" ]] \
        || die "Stack state ${snapshot_id} restored only in part; run it again: ${resp}"
    print_ok "Stack rolled back to saved state ${snapshot_id}."
}

# What: rolls a DNS zone back to a chosen snapshot
# Why: a zone is required; PDNS snapshots are per zone
# From: Issue #1683 | PR #1858
reset_dns_to_last_known_good_config() {
    local container="$1" install_dir="$2" zone="$3" snapshot_id="$4" assume_yes="${5:-0}"
    local env_file snapshots_body zone_canon resp zone_list entry_list json_restored
    local -a zone_names=()
    local zn

    env_file=$(require_stack_env_file "${install_dir}") || exit $?
    install_missing_tools jq

    snapshots_body=$(ui_container_exec "${install_dir}" "${env_file}" lancache-ui zone-snapshots) || exit $?

    if [[ -z "${zone}" ]]; then
        zone_list=$(json_value '.zones | to_entries[] | select(.value | length > 0) | .key' "${snapshots_body}") \
            || die "Unrecognized snapshot list from ${container}: ${snapshots_body}"
        zone_names=()
        [[ -z "${zone_list}" ]] || mapfile -t zone_names <<< "${zone_list}" || exit $?
        print_step "Zones with known-good snapshots on ${container}"
        if [[ ${#zone_names[@]} -eq 0 ]]; then
            print_warn "No zone currently has any known-good snapshot on ${container}."
        else
            for zn in "${zone_names[@]}"; do
                printf '  %s\n' "${zn}"
            done
        fi
        die "A zone is required for the dns/pdns target (PowerDNS tracks snapshots per zone, unlike Kea's single config file). See: ./setup.sh reset-to-last-known-good-config --help"
    fi

    zone_canon=$(canonical_dns_zone "${zone}") || exit $?

    entry_list=$(json_value ".zones[\$zone][]? | \"\(.id) \(.created_unix)\"" "${snapshots_body}" --arg zone "${zone_canon}") \
        || die "Unrecognized snapshot list from ${container}: ${snapshots_body}"
    choose_snapshot snapshot_id "${entry_list}" "Known-good ${zone_canon} zone snapshots on ${container} (oldest first)" \
        "No known-good snapshots found for zone ${zone_canon} on ${container}." \
        "Snapshot '${snapshot_id}' not found for zone ${zone_canon} on ${container}."

    confirm_snapshot_rollback "${container}'s zone ${zone_canon}" "${snapshot_id}" "${assume_yes}"

    print_step "Applying snapshot ${snapshot_id} for zone ${zone_canon} (PowerDNS API restore)"
    resp=$(ui_container_exec "${install_dir}" "${env_file}" lancache-ui zone-rollback "${zone_canon}" "${snapshot_id}") || exit $?
    json_restored=$(json_value .restored "${resp}") || die "Unrecognized rollback answer: ${resp}"
    [[ -n "${json_restored}" ]] \
        || die "Unrecognized rollback answer: ${resp}"

    print_ok "Zone ${zone_canon} on ${container} rolled back to known-good snapshot ${snapshot_id}."
    print_ok "PowerDNS sends NOTIFY; secondaries pull the zone by AXFR."
}

# What: fills array $1: "KEY=raw", or "KEY" if absent
# Why: the way back needs the .env's own text, no .local
# From: Issue #1683 | PR #2017
env_keys_snapshot_into() {
    local -n _snapshot_ref="$1"
    local env_file="$2" snapshot_key
    shift 2
    _snapshot_ref=()
    for snapshot_key in "$@"; do
        env_key_statements "${snapshot_key}" "${env_file}" only
        if (( ${#_ENV_S_RAW[@]} > 0 )); then
            _snapshot_ref+=("${snapshot_key}=${_ENV_S_RAW[-1]}")
        else
            _snapshot_ref+=("${snapshot_key}")
        fi
    done
}

# What: writes rows "KEY=raw" (set) or "KEY" (remove)
# Why: the way back must drop a key that the change added
# From: Issue #1683 | PR #2017
env_keys_write_locked() {
    local env_file="$1" row
    shift
    for row in "$@"; do
        if [[ "${row}" == *=* ]]; then
            set_env_assignment "${row%%=*}" "${row#*=}" "${env_file}" || return $?
        else
            remove_env_key "${row}" "${env_file}" || return $?
        fi
    done
}

# What: snapshot keys back, then the stack up and healthy
# Why: a change that fails a check must not stay active
# From: Issue #1683 | PR #2017
rollback_env_keys() {
    local install_dir="$1" env_file="$2" what="$3" rc=0
    shift 3
    with_env_lock "${env_file}" env_keys_write_locked "${env_file}" "$@" || rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        print_error "Failed to write the previous ${what} back into ${env_file} (exit ${rc})."
        return 1
    fi
    restart_stack_healthy "${install_dir}" "${env_file}" "stack with the previous ${what}" || return 1
    print_warn "Back to the previous ${what}"
}

# What: asks before a changed setting is applied
# Why: a no ends the run without an error
# From: Issue #1683
confirm_apply_changes() {
    confirm "Apply changes?" "N" || { printf "\n  Cancelled.\n\n"; exit 0; }
}

# What: dies unless each KEY=value of $2.. takes effect
# Why: a .env.local value would make the change void
# From: Issue #1683 | PR #2020
require_env_changes_apply() {
    local env_file="$1" pair
    shift
    for pair in "$@"; do
        validate_env_value "${pair%%=*}" "${pair#*=}"
        die_if_env_local_sets "${pair%%=*}" "${env_file}" "${pair#*=}"
    done
}

# What: KEY=VALUE pairs written behind the update gate
# Why: a setting that breaks the stack must not stay active
# From: Issue #1683 | PR #2017
apply_env_change_gated() {
    local -n _change_snapshot_ref="$1"
    local install_dir="$2" env_file="$3" what="$4" hint="$5" pair rc=0
    local -a keys=()
    shift 5
    for pair in "$@"; do
        keys+=("${pair%%=*}")
    done
    require_env_changes_apply "${env_file}" "$@"
    # What: no converge run while the change is applied
    # Why: both recreate the same containers and collide
    # From: Issue #1683 | PR #2017
    begin_stack_change "${setup_command}" env_change_exit
    print_step "Capturing health baseline"
    capture_stack_health_baseline "${install_dir}" "${env_file}"
    env_keys_snapshot_into _change_snapshot_ref "${env_file}" "${keys[@]}"
    print_step "Saving configuration"
    # What: one lock around all keys of the change
    # Why: the Admin UI must not write between two of them
    # From: Issue #1683
    ENV_CHANGE_ROWS=("${_change_snapshot_ref[@]}") ENV_CHANGE_FILE="${env_file}"
    with_env_lock "${env_file}" env_keys_write_locked "${env_file}" "$@" || exit $?
    print_ok "Updated: ${env_file} (${keys[*]})"
    apply_stack_update_ordered "${install_dir}" rollback_env_keys "${install_dir}" "${env_file}" "${what}" \
        "${_change_snapshot_ref[@]}" || rc=$?
    ENV_CHANGE_FILE=""
    finish_gated_change "${rc}" \
        "The new ${what} failed the health gate; the stack is back to the previous ${what}.${hint:+ ${hint}}" \
        "The new ${what} failed the health gate, and going back to the previous ${what} failed too." "${install_dir}"
}

# What: turns the Admin UI sign-in off after a lockout
# Why: a locked-out user needs a way back in
# From: Issue #1683 | PR #1985
cmd_reset_sign_in() {
    local install_dir="${DEFAULT_INSTALL_DIR}" assume_yes=0 env_file key
    local -a positional=()
    split_yes_option assume_yes positional "$@"
    (( ${#positional[@]} == 0 )) || install_dir="${positional[-1]}"
    install_dir=$(resolve_stack_dir "${install_dir}") || exit $?
    require_primary_dir reset-sign-in "${install_dir}"
    env_file=$(require_stack_env_file "${install_dir}" write) || exit $?
    # What: stops when .env.local sets a sign-in key
    # Why: its value wins, and setup.sh never writes it
    # From: Issue #1683 | PR #2020
    for key in UI_AUTH_PASSWORD UI_AUTH_PASSWORD_HASH ALLOW_INSECURE_UI; do
        die_if_env_local_sets "${key}" "${env_file}"
    done
    print_warn "This removes the Admin UI password. Until you set a new one, anyone in the LAN can open the Admin UI."
    confirm_unless_yes "${assume_yes}" "Turn the Admin UI sign-in off now?"
    # What: no converge run while the ui is recreated
    # Why: both recreate the ui and collide on its name
    # From: Issue #1683 | PR #2017
    begin_stack_change reset-sign-in
    # What: hash and password out, open UI on in the .env
    # Why: no hash and no opt-out stop the ui (fail closed)
    # From: Issue #1683 | PR #2020
    remove_env_key UI_AUTH_PASSWORD "${env_file}" || exit $?
    set_env_key UI_AUTH_PASSWORD_HASH "" "${env_file}" || exit $?
    set_env_key ALLOW_INSECURE_UI true "${env_file}" || exit $?
    start_admin_ui "${install_dir}" "${env_file}" \
        || die "The ui container did not start again (exit $?); sign-in turns off on its next start."
    print_ok "Admin UI sign-in is off. Set a new user name and password under General, Sign-in."
}

# What: the HTTP and HTTPS IP as a block, under title $1
# Why: the operator compares the old and the new values
# From: Issue #1683
print_ip_block() {
    print_heading "$1"
    printf "    HTTP IP:     %s\n" "$2"
    printf "    HTTPS IP:    %s\n\n" "$3"
}

# What: reconfigures IPs of an existing install
# Why: a new LAN address must not need a new install
# From: Issue #1683 | PR #1858
cmd_update_ip() {
    local install_dir="${1:-${DEFAULT_INSTALL_DIR}}"

    print_title_box "Reconfigure IPs"

    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?
    require_primary_dir update-ip "${install_dir}"
    assert_prebuilt_image_platform_supported

    print_step "Reading current configuration"

    # What: only the runtime .env holds IPs; compose derives
    # Why: dns gets its IPs from IP_HTTP and IP_HTTPS
    # From: Issue #1683 | PR #1858
    local deploy_env
    deploy_env=$(require_stack_env_file "${install_dir}" write) || exit $?

    local current_ip_http current_ip_https
    local new_ip_http new_ip_https
    current_ip_http=$(get_env_var IP_HTTP "${deploy_env}") || exit $?
    current_ip_https=$(get_env_var IP_HTTPS "${deploy_env}") || exit $?

    # What: defaults for UI_BIND_IP and DHCP DNS follow IP_*
    # Why: only install-time default values may be rewritten
    # From: Issue #1683 | PR #1858
    local current_ui_bind_ip current_dhcp_mode
    local current_dhcp_dns_primary current_dhcp_dns_secondary
    current_ui_bind_ip=$(get_env_var UI_BIND_IP "${deploy_env}") || exit $?
    current_dhcp_mode=$(get_env_var DHCP_MODE "${deploy_env}") || exit $?
    current_dhcp_dns_primary=$(get_env_var DHCP_DNS_PRIMARY "${deploy_env}") || exit $?
    current_dhcp_dns_secondary=$(get_env_var DHCP_DNS_SECONDARY "${deploy_env}") || exit $?

    printf "\n"
    print_ip_block "Current configuration" "${current_ip_http}" "${current_ip_https}"

    print_step "Prompt for new IPs"

    ask_checked new_ip_http "New HTTP mode IP" "${current_ip_http}" is_valid_ipv4 "Invalid IPv4 address"

    # What: the HTTPS IP only while HTTPS mode is on
    # Why: HTTPS is optional; HTTP mode keeps it empty
    # From: Issue #1683 | PR #1858
    local https_on
    https_on=$(env_flag HTTPS_ENABLED "${deploy_env}") || exit $?
    new_ip_https=""
    if [[ "${https_on}" = 1 ]]; then
        printf "\n"
        ask_checked new_ip_https "New HTTPS mode IP" "${current_ip_https}" is_valid_ipv4 "Invalid IPv4 address"
        require_separate_lan_ips "${new_ip_http}" "${new_ip_https}"
    fi
    # What: every port free on the new IPs; own ones kept
    # Why: a busy one fails only at container start
    # From: Issue #1683 | PR #2017
    local own_binds="" new_ui_bind_ip="${current_ui_bind_ip}"
    local -a binds=()
    if [[ -n "${current_ip_http}" ]]; then
        own_binds_into own_binds "${install_dir}" "${deploy_env}"
    fi
    [[ "${current_ui_bind_ip}" != "${current_ip_http}" ]] || new_ui_bind_ip="${new_ip_http}"
    stack_binds_into binds "${install_dir}" "${deploy_env}" "IP_HTTP=${new_ip_http}" \
        "IP_HTTPS=${new_ip_https}" "UI_BIND_IP=${new_ui_bind_ip}" || exit $?
    choose_lan_binds new_ip_http new_ip_https binds "${own_binds}"

    printf "\n"
    print_ip_block "New configuration" "${new_ip_http}" "${new_ip_https}"

    confirm_apply_changes

    local -a snapshot=()
    local -a changes=("IP_HTTP=${new_ip_http}" "IP_HTTPS=${new_ip_https}")
    # What: empties UI_BIND_IP while it equals the old IP
    # Why: compose then derives it; another address stays
    # From: Issue #666 | PR #745
    if [[ -n "${current_ui_bind_ip}" && "${current_ui_bind_ip}" = "${current_ip_http}" ]]; then
        changes+=("UI_BIND_IP=")
    fi
    # What: rewrites DHCP DNS while it equals old IP
    # Why: dnsmasq-proxy reads these; Kea derives its own
    # From: Issue #1683 | PR #1858
    if [[ "${current_dhcp_mode}" = "dnsmasq-proxy" ]]; then
        if [[ -n "${current_dhcp_dns_primary}" && "${current_dhcp_dns_primary}" = "${current_ip_http}" ]]; then
            changes+=("DHCP_DNS_PRIMARY=${new_ip_http}")
        fi
        if [[ -n "${current_dhcp_dns_secondary}" && "${current_dhcp_dns_secondary}" = "${current_ip_https}" ]]; then
            changes+=("DHCP_DNS_SECONDARY=${new_ip_https}")
        fi
    fi
    # What: refusals come before the host gets a new IP
    # Why: they say that nothing was changed
    # From: Issue #1683 | PR #2017
    require_env_changes_apply "${deploy_env}" "${changes[@]}"
    hold_operation_lock "${setup_command}" || exit $?
    # What: a new IP not on this host is offered for add
    # Why: compose binds it; a missing one fails the start
    # From: Issue #1683 | PR #2017
    ensure_host_ipv4 "${current_ip_http}" "${new_ip_http}" "${new_ip_https}"
    apply_env_change_gated snapshot "${install_dir}" "${deploy_env}" IPs \
        "Check that the new IPs are assigned to this host." "${changes[@]}"

    print_result_banner '0;32' "Reconfiguration complete!"
    printf "  Done. Update your clients to use the new DNS IP.\n\n"
}

# What: true if the live recursor config matches the setting
# Why: a bad value keeps the old recursor file in place
# From: Issue #1918 | PR #1858
dns_upstream_is_live() {
    local install_dir="$1" env_file="$2" servers="$3" cid rc conf dns_svc
    local wait poll
    local -a wanted=()
    # What: the recursor file the ui renders
    # Why: the wait below reads it; /run holds no copy
    # From: Issue #1918
    conf=$(prod_env_default RECURSOR_CONF_FILE) || exit $?
    wait=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    poll=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    list_items_into wanted "${servers}"
    dns_svc=$(prod_env_default DNS_SERVICE) || exit $?
    cid=$(stack_container_ids "${install_dir}" "${env_file}" "${dns_svc}") || exit $?
    if [[ -z "${cid}" ]]; then
        print_error "No dns container is running in ${install_dir}."
        return 1
    fi
    # What: poll; the ui renders the file after the change.
    # Why: the file lands a moment after the .env write.
    # From: Issue #1918
    poll_until "${wait}" "${poll}" _dns_upstream_conf_round && return 0
    print_error "The recursor config in the dns container does not match the setting after ${wait}s (last read exit ${rc})."
    return 1
}

# What: one read of the recursor file, live check
# Why: a failed read must not pass for a missing setting
# From: Issue #1918
_dns_upstream_conf_round() {
    local ok=1 server
    rc=0
    docker exec "${cid}" grep -q -e 'forward_zones_recurse:' "${conf}" || rc=$?
    case "${rc}" in
        0) (( ${#wanted[@]} > 0 )) || ok=0 ;;
        1) (( ${#wanted[@]} == 0 )) || ok=0 ;;
        *) ok=0 ;;
    esac
    for server in "${wanted[@]}"; do
        docker exec "${cid}" grep -q -F -e "\"${server}\"" "${conf}" || ok=0
    done
    (( ok == 1 ))
}

# What: the external DNS setting as a block, under title $1
# Why: the operator compares the old and the new values
# From: Issue #1683
print_upstream_block() {
    local reverse=off
    [[ "$5" != 1 ]] || reverse=on
    print_heading "$1"
    printf "    DNS servers:        %s\n" "${2:-none (LanCache-NG resolves names itself)}"
    printf "    Forwarded domains:  %s\n" "${3:-all}"
    printf "    No DNSSEC:          %s\n" "${4:-none}"
    printf "    Local PTR zones:    %s\n\n" "${reverse}"
}

# What: shows and changes the upstream DNS of an install
# Why: set, change or remove it without a reinstall
# From: Issue #1918 | PR #1858
cmd_configure_upstream_dns() {
    local install_dir="${1:-${DEFAULT_INSTALL_DIR}}"

    print_title_box "External DNS server"

    install_dir=$(resolve_stack_dir_checked "${install_dir}") || exit $?
    require_primary_dir configure-upstream-dns "${install_dir}"

    print_step "Reading current configuration"

    local env_file ip_http ip_https lan extra_lan apply_rc=0
    local -a lan_zones
    local old_servers old_zones old_unsigned old_reverse dhcp_mode reverse="" key
    local DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES DNS_LOCAL_REVERSE_ZONES
    local -a changes=() snapshot=()
    env_file=$(require_stack_env_file "${install_dir}" write) || exit $?
    old_servers=$(get_env_var DNS_UPSTREAM_SERVERS "${env_file}") || exit $?
    old_zones=$(get_env_var DNS_UPSTREAM_ZONES "${env_file}") || exit $?
    old_zones=$(dns_forward_zones_form "${old_zones}") || exit $?
    old_unsigned=$(get_env_var DNS_UPSTREAM_UNSIGNED_ZONES "${env_file}") || exit $?
    old_reverse=$(env_flag DNS_LOCAL_REVERSE_ZONES "${env_file}") || exit $?
    dhcp_mode=$(env_or_sot_default DHCP_MODE "${env_file}") || exit $?
    ip_http=$(get_env_var IP_HTTP "${env_file}") || exit $?
    ip_https=$(get_env_var IP_HTTPS "${env_file}") || exit $?
    lan=$(env_or_sot_default DHCP_DOMAIN "${env_file}") || exit $?
    # What: extra LAN domains join the local zone list
    # Why: none of them may be forwarded upstream
    # From: Issue #1683
    extra_lan=$(get_env_var DNS_EXTRA_LAN_DOMAINS "${env_file}") || exit $?
    list_items_into lan_zones "${lan} ${extra_lan}"

    printf "\n"
    print_upstream_block "Current configuration" "${old_servers}" "${old_zones}" "${old_unsigned}" "${old_reverse}"

    print_step "Prompt for the new setting"

    # What: reverse zones first; those here are local
    # Why: a zone of this stack is never forwarded
    # From: Issue #1683 | PR #2020
    prompt_dns_local_reverse_zones "${old_reverse}" "${dhcp_mode}"
    [[ "${DNS_LOCAL_REVERSE_ZONES}" != 1 ]] || reverse=$(env_or_sot_default DNS_PRIVATE_REVERSE_ZONES "${env_file}") || exit $?
    prompt_dns_upstream "${old_servers}" "${old_zones}" "${old_unsigned}" "${ip_http},${ip_https}" "${lan_zones[*]}" "${reverse}" || exit $?
    if [[ "${DNS_UPSTREAM_SERVERS}" = "${old_servers}" && "${DNS_UPSTREAM_ZONES}" = "${old_zones}" \
        && "${DNS_UPSTREAM_UNSIGNED_ZONES}" = "${old_unsigned}" \
        && "${DNS_LOCAL_REVERSE_ZONES}" = "${old_reverse}" ]]; then
        print_ok "No change. Nothing was written and no container was restarted."
        exit 0
    fi

    printf "\n"
    print_upstream_block "New configuration" "${DNS_UPSTREAM_SERVERS}" "${DNS_UPSTREAM_ZONES}" \
        "${DNS_UPSTREAM_UNSIGNED_ZONES}" "${DNS_LOCAL_REVERSE_ZONES}"

    confirm_apply_changes
    for key in "${DNS_UPSTREAM_KEYS[@]}" DNS_LOCAL_REVERSE_ZONES; do
        changes+=("${key}=${!key}")
    done
    apply_env_change_gated snapshot "${install_dir}" "${env_file}" "external DNS setting" "" "${changes[@]}"
    check_dns_upstream_or_restore "${install_dir}" "${env_file}" "${snapshot[@]}" || apply_rc=$?
    finish_gated_change "${apply_rc}" \
        "The new external DNS setting did not work after the start; the previous setting is active again." \
        "The new external DNS setting did not work, and restoring the previous one failed too." "${install_dir}"
    print_ok "External DNS setting applied and active in the dns container"
}

# What: new upstream setting live and answering, else undo
# Why: a dead DNS server would leave the LAN without names
# From: Issue #1918 | PR #1858
check_dns_upstream_or_restore() {
    local install_dir="$1" env_file="$2"
    shift 2
    local -a new_entries
    # What: the dns container took the setting, then answers
    # Why: a dead resolver must not stay active
    # From: Issue #1683
    list_items_into new_entries "${DNS_UPSTREAM_SERVERS}"
    if dns_upstream_is_live "${install_dir}" "${env_file}" "${DNS_UPSTREAM_SERVERS}" \
        && { (( ${#new_entries[@]} == 0 )) || dns_upstream_answers "${new_entries[@]}"; }; then
        return 0
    fi
    run_rollback rollback_env_keys "${install_dir}" "${env_file}" "external DNS setting" "$@" || return 2
    return 1
}

# What: a repo file's text: checkout or the same ref
# Why: a curl|bash secondary has no checkout
# From: Issue #1683 | PR #1858
lancache_repo_file_text() {
    local path="$1" local_file="${SCRIPT_DIR}/$1" ref
    if [[ -f "${local_file}" ]]; then
        cat -- "${local_file}" || die "Failed to read ${local_file} (exit $?)."
        return 0
    fi
    ref="${LANCACHE_SETUP_GIT_REF:-}"
    lancache_ref_file_download "${path}" "${ref}"
}

# What: downloads repo file $1 at ref $2 (empty: HEAD)
# Why: only commands of the root table may install curl
# From: Issue #1683
lancache_ref_file_download() {
    local path="$1" raw
    raw="https://raw.githubusercontent.com/${LANCACHE_REPO_SLUG}/${2:-HEAD}/${path}"
    if [[ "${COMMAND_CHANGES_HOST}" = 1 ]]; then
        install_missing_tools curl
    fi
    command_available curl \
        || die "setup.sh needs curl to download ${path}. Install curl first. Nothing was changed."
    curl "${CURL_LIMITS[@]}" -fsSL "${raw}" || die "Failed to download ${path} from ${raw} (exit $?)."
}

# What: runs the setup.sh that LANCACHE_SETUP_GIT_REF names
# Why: without local files script and SOT need one ref
# From: Issue #1683
run_setup_of_ref() {
    local ref text
    [[ ! -f "${SCRIPT_DIR}/${LANCACHE_SOT}" ]] || return 0
    ref="${LANCACHE_SETUP_GIT_REF:-}"
    [[ -n "${ref}" && "${LANCACHE_SETUP_REF_RUNS:-}" != "${ref}" ]] || return 0
    text=$(lancache_ref_file_download setup.sh "${ref}") || exit $?
    [[ "${text}" = '#!'*bash* ]] || die "setup.sh of ${ref} is no bash script. Nothing was changed."
    print_step "Running setup.sh of ${ref}" >&2
    export LANCACHE_SETUP_REF_RUNS="${ref}"
    # What: the unread rest of a piped setup.sh is dropped
    # Why: a program it starts must not read it as input
    # From: Issue #1683
    [[ $- != *s* ]] || exec < /dev/null || exit $?
    exec bash <(printf '%s\n' "${text}") "$@"
}

# What: dies naming each NAME=VALUE pair with empty value
# Why: one message must name every missing value
# From: Issue #1683 | PR #1858
die_if_any_empty() {
    local message="$1" pair
    local -a missing=()
    shift
    for pair in "$@"; do
        [[ -n "${pair#*=}" ]] || missing+=("${pair%%=*}")
    done
    [[ ${#missing[@]} -eq 0 ]] || die "${message}: ${missing[*]}"
}

# What: the rule for the name of a secondary, as one text
# Why: the operator must know the form before typing a name
# From: Issue #1683 | PR #2017
secondary_name_rule() {
    local max
    max=$(prod_env_default DNS_SECONDARY_NAME_MAX) || exit $?
    printf 'letters, digits and inner dashes, at most %s characters\n' "${max}"
}

# What: 0 for an http or https URL without spaces
# Why: a typo would fail only at the register request
# From: Issue #1683
is_http_url() {
    [[ "$1" =~ ^https?://[^[:space:]]+$ ]]
}

# What: 0 for a non-empty answer
# Why: an empty token would fail only at the primary
# From: Issue #1683
is_nonempty_value() {
    [[ -n "$1" ]]
}

# What: 0 for a secondary name: one DNS label, no dot
# Why: the name is a DNS label and the directory name
# From: Issue #1683 | PR #2017
is_secondary_name() {
    local max
    max=$(prod_env_default DNS_SECONDARY_NAME_MAX) || exit $?
    [[ "$1" != *.* && "${#1}" -le "${max}" ]] && is_valid_dns_name "$1"
}

# What: true if both dirs are a secondary of one name
# Why: an aborted move leaves it in its old and new dir
# From: Issue #1683 | PR #2020
same_secondary() {
    local name_one name_two
    [[ -n "$1" && -n "$2" ]] || return 1
    install_dir_is secondary "$1" && install_dir_is secondary "$2" || return 1
    name_one=$(secondary_name_of "$1") || return 1
    name_two=$(secondary_name_of "$2") || return 1
    [[ "${name_one}" = "${name_two}" ]]
}

# What: the dirs of a stack: root, current, channels
# Why: a stack may lie in the dir of another channel
# From: Issue #1683 | PR #2017
host_stack_dirs() {
    local channels channel dir
    printf '%s\n' "${DEFAULT_INSTALL_DIR}/${PROD_STACK_REL}"
    channel_active_stack || exit $?
    channels=$(lancache_release_rows channel) || exit $?
    while IFS= read -r channel; do
        dir=$(channel_code_dir "${channel}") || exit $?
        printf '%s/%s\n' "${dir}" "${PROD_STACK_REL}"
    done <<< "${channels}"
}

# What: fills $1 with "id|compose dir" of the dns container
# Why: before the requirements Docker may not answer yet
# From: Issue #1683 | PR #2017
dns_container_into() {
    local -n _dc_ref="$1"
    local info="" name
    _dc_ref=""
    if ! command_available docker || ! _docker_info_round; then
        print_skip "Container check: Docker does not answer yet${info:+ (${info##*$'\n'})}; it runs again after the requirements"
        return 1
    fi
    name=$(prod_env_default CONTAINER_NAME_DNS) || exit $?
    _dc_ref=$(container_compose_dirs "name=^/${name}\$") || exit $?
}

# What: dies when a secondary lives on this host
# Why: both roles share one compose project
# From: Issue #1683 | PR #2017
assert_primary_host_free() {
    local dirs dir rows blocking_settings
    dirs=$(host_stack_dirs) || exit $?
    dir=$(stack_unit_install_dir) || exit $?
    dirs+=$'\n'"${dir}"
    ! dns_container_into rows || dirs+=$'\n'"${rows#*|}"
    while IFS= read -r dir; do
        if [[ -n "${dir}" ]] && install_dir_is secondary "${dir}"; then
            blocking_settings=$(stack_settings_dir "${dir}") || exit $?
            die "This host runs a secondary DNS node (settings in ${blocking_settings}). A primary needs its own host; nothing was changed."
        fi
    done <<< "${dirs}"
}

# What: dies when this host holds another lancache system
# Why: runs before any change; a secondary needs its host
# From: Issue #1683 | PR #2017
assert_secondary_host_free() {
    local own dir dirs cname rows owner unit_dir blocking_unit_name
    # What: the physical path of the secondary dir, by cd
    # Why: BusyBox lacks realpath -m before the requirements
    # From: Issue #1683 | PR #2017
    if [[ -d "$1" ]]; then
        own=$(physical_dir "$1") || exit $?
    else
        own="$(pwd -P)/$1" || exit $?
    fi
    # What: settings of an install below the state root
    # Why: a stopped primary has no container to find
    # From: Issue #1683 | PR #2017
    dirs=$(host_stack_dirs) || exit $?
    while IFS= read -r dir; do
        # What: the own secondary is no other install
        # Why: rotate and update run where it already lives
        # From: Issue #1683 | PR #2020
        [[ -z "$1" || ! "${dir}" -ef "$1" ]] || continue
        same_secondary "${dir}" "$1" && continue
        dir=$(stack_settings_dir "${dir}") || exit $?
        ! has_settings_file "${dir}" \
            || die "This host holds a LanCache-NG install (settings in ${dir}). A secondary needs its own host; nothing was changed."
    done <<< "${dirs}"
    [[ ! -f "${DEFAULT_INSTALL_DIR}/docker-compose.yml" || "${DEFAULT_INSTALL_DIR}" -ef "${own}" ]] \
        || die "This host holds a LanCache-NG install (${DEFAULT_INSTALL_DIR}/docker-compose.yml). A secondary needs its own host; nothing was changed."
    # What: the stack unit of an install in any directory
    # Why: an in-place install keeps no settings in the root
    # From: Issue #1683 | PR #2017
    unit_dir=$(stack_unit_install_dir) || exit $?
    if host_unit_exists "${STACK_UNIT}" && ! same_secondary "${unit_dir}" "$1"; then
        blocking_unit_name=$(host_unit_name "${STACK_UNIT}") || exit $?
        die "This host holds a LanCache-NG install (host service ${blocking_unit_name}). A secondary needs its own host; nothing was changed."
    fi
    dns_container_into rows || return 0
    [[ -n "${rows}" ]] || return 0
    owner=${rows#*|}
    same_secondary "${owner}" "$1" && return 0
    # What: --rotate may find its own container
    # Why: same compose dir = this secondary, not another
    # From: Issue #1683
    [[ "${owner}" = "${own}" ]] && return 0
    cname=$(prod_env_default CONTAINER_NAME_DNS) || exit $?
    die "This host already runs a lancache system: container ${cname} (compose dir: ${owner:-unknown}). Install the secondary on another host, or remove that container first."
}

# What: POST to the register route; preview only reads
# Why: a stopped install must not leave an entry behind
# From: Issue #1683 | PR #2020
secondary_register_post() {
    local -n _kit_out="$1"
    local primary="$2" token="$3" name="$4" address="$5" preview="$6" request route
    # What: jq builds the body; the token comes on stdin
    # Why: escapes stay valid JSON; no secret in any argv
    # From: Issue #1683 | PR #1858
    request=$(printf '%s' "${token}" | jq -Rsc --arg name "${name}" --arg address "${address}" \
        --argjson preview "${preview}" '{token: ., name: $name, address: $address, preview: $preview}') \
        || die "Failed to build the registration request (exit $?)."
    route=$(prod_env_default UI_ROUTE_SECONDARY_REGISTER) || exit $?
    http_post_or_die _kit_out "the primary server" "${primary}${route}" "${request}" \
        "Check the URL, network connectivity, and that the primary service is running." \
        "Verify the registration token, secondary name, and primary server logs."
    [[ -n "${_kit_out}" ]] || die "Empty response from primary server at ${primary}."
}

# What: this host's secondary of name $1, new or old dir
# Why: the operator gives only the name, not the dir
# From: Issue #1683 | PR #2020
own_secondary_dir() {
    local name="$1" info="" dir known rows dir_settings dir_name env_name
    local -a found=()
    # What: this script's own checkout is a place too
    # Why: an install from its own branch stays in it
    # From: Issue #1683 | PR #2020
    local -a dirs=("${PROD_STACK_DIR}")
    known=$(host_stack_dirs) || exit $?
    mapfile -t -O 1 dirs <<< "${known}" || exit $?
    # What: <state root>/secondary names one stack
    # Why: every channel dir reads them; current runs
    # From: Issue #1683 | PR #2017
    dir=$(channel_active_stack) || exit $?
    dir_name=""
    if [[ -d "${dir}" ]]; then
        dir_settings=$(stack_settings_dir "${dir}") || exit $?
        [[ "${dir_settings}" = "${dir}" ]] || dir_name=$(secondary_name_of "${dir}") || dir_name=""
    fi
    if [[ "${dir_name}" = "${name}" ]]; then
        dir=$(physical_dir "${dir}") || exit $?
        printf '%s\n' "${dir}"
        return 0
    fi
    for dir in "${dirs[@]}"; do
        install_dir_is secondary "${dir}" || continue
        dir_name=$(secondary_name_of "${dir}") || continue
        [[ "${dir_name}" != "${name}" ]] || found+=("${dir}")
    done
    # What: the old layout: ./<name> with its own compose
    # Why: a secondary of 0.3.x has no shared prod file
    # From: Issue #1683 | PR #2020
    for dir in "${name}" .; do
        [[ -f "${dir}/docker-compose.yml" ]] || continue
        install_dir_is secondary "${dir}" || continue
        dir=$(physical_dir "${dir}") || exit $?
        env_name=$(get_env_var DNS_SECONDARY_NAME "${dir}/.env") || exit $?
        if [[ "${env_name}" = "${name}" || "${dir##*/}" = "${name}" ]]; then
            found+=("${dir}")
        fi
    done
    [[ "${#found[@]}" -gt 0 ]] || return 0
    # What: of several, the one whose container runs
    # Why: an aborted move leaves settings in both dirs
    # From: Issue #1683 | PR #2020
    if [[ "${#found[@]}" -gt 1 ]] && command_available docker; then
        # What: without Docker only one real dir is clear
        # Why: current is a link; its dir is found twice
        # From: Issue #1683
        if ! _docker_info_round; then
            for dir in "${found[@]}"; do
                [[ "${dir}" -ef "${found[0]}" ]] \
                    || die "Secondary '${name}' has settings in ${found[0]} and ${dir}, and Docker does not say which one runs (${info##*$'\n'}). Start Docker, then rerun. Nothing was changed."
            done
            printf '%s\n' "${found[0]}"
            return 0
        fi
        for dir in "${found[@]}"; do
            rows=$(containers_of_dir "${dir}" status=running) || exit $?
            [[ -n "${rows}" ]] || continue
            printf '%s\n' "${dir}"
            return 0
        done
    fi
    printf '%s\n' "${found[0]}"
}

# What: the values of kit $1 into cmd_secondary's variables
# Why: a missing field must stop before a file is written
# From: Issue #1683
read_secondary_kit() {
    pdns_api_key=$(json_value .pdns_api_key "$1") || die "${bad_response}"
    tsig_name=$(json_value .tsig_name "$1") || die "${bad_response}"
    # What: zones the secondary pulls from the primary
    # Why: without a zone list no AXFR runs
    # From: Issue #1683
    secondary_zones=$(json_value '.zones | join(" ")' "$1") || die "${bad_response}"
    validate_env_value DNS_SECONDARY_ZONES "${secondary_zones}"
    ddns_tsig_key=$(json_value .tsig_secret "$1") || die "${bad_response}"
    ip_http=$(json_value .primary "$1") || die "${bad_response}"
    # What: the secondary takes the primary's PTR switch
    # Why: both must serve the same private reverse zones
    # From: Issue #1918 | PR #1858
    local_reverse=$(json_value .dns_local_reverse_zones "$1") || die "${bad_response}"
    validate_env_value DNS_LOCAL_REVERSE_ZONES "${local_reverse}"

    die_if_any_empty "Invalid response from primary server; missing field(s)" \
        "pdns_api_key=${pdns_api_key}" "tsig_name=${tsig_name}" \
        "secondary_zones=${secondary_zones}" \
        "ddns_tsig_key=${ddns_tsig_key}" "primary=${ip_http}"
    require_lan_ip "${ip_http}" "IP_HTTP of the primary"
}

# What: secondary setup consumes primary credentials
# Why: it must not modify the primary host
# From: Issue #1683 | PR #1858
cmd_secondary() {
    local primary="" token="" name="" ip_http="" stored_ip_http="" listen_ip="" ip_https="" listen_ip_https="" rotate=0
    local response ddns_tsig_key tag_input secondary_rule_text
    local pdns_api_key tsig_name
    local response_image_registry response_image_prefix response_image_channel response_image_tag
    local existing_env_file="" lancache_image_registry lancache_image_prefix lancache_image_channel lancache_image_tag
    local secondary_env_file bad_response found install_dir move_from="" unit_dir found_settings="" settings_dir
    local response_tag_kind primary_channel primary_tag_hint https_kept="" move_ran=0
    local secondary_zones local_reverse

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --primary)
                require_value "$1" "${2:-}"
                primary="$2"
                shift 2
                ;;
            --token)
                require_value "$1" "${2:-}"
                token="$2"
                shift 2
                ;;
            --name)
                require_value "$1" "${2:-}"
                name="$2"
                shift 2
                ;;
            --listen-ip)
                require_value "$1" "${2:-}"
                listen_ip="$2"
                shift 2
                ;;
            --listen-ip-https)
                require_value "$1" "${2:-}"
                listen_ip_https="$2"
                shift 2
                ;;
            --rotate)
                rotate=1
                shift
                ;;
            *)
                print_command_help secondary >&2 || exit $?
                die "Unknown argument: $1"
                ;;
        esac
    done

    # What: the token from the environment, then unset
    # Why: argv shows it to every user; no child needs it
    # From: Issue #1683
    [[ -n "${token}" ]] || token="${LANCACHE_SECONDARY_TOKEN:-}"
    unset LANCACHE_SECONDARY_TOKEN

    # What: the name first; inside a secondary it is the dir
    # Why: the name selects the stored .env of --rotate
    # From: Issue #1683
    local tty=0 stored_listen="" stored_listen_https="" stored_channel="" loopback
    local primary_arg="${primary}" stored_primary=""
    terminal_available && tty=1
    if [[ "${tty}" = 1 && -z "${name}" ]]; then
        local name_default="" cwd_phys=""
        # What: the real path of this dir, not a dot
        # Why: the settings dir is found by the full path
        # From: Issue #1683
        cwd_phys=$(physical_dir .) || exit $?
        if [[ "${rotate}" -eq 1 ]] && install_dir_is secondary "${cwd_phys}"; then
            name_default=$(secondary_name_of "${cwd_phys}") || exit $?
        fi
        secondary_rule_text=$(secondary_name_rule) || exit $?
        ask_checked name "Name of this secondary (${secondary_rule_text})" "${name_default}" is_secondary_name "Not a valid name (${secondary_rule_text})" || exit $?
    fi
    die_if_any_empty "Required argument(s) missing (see ./setup.sh secondary --help)" "--name=${name}"
    if ! is_secondary_name "${name}"; then
        secondary_rule_text=$(secondary_name_rule) || exit $?
        die "--name allows ${secondary_rule_text}"
    fi

    # What: this host's own secondary of that name, if any
    # Why: before any question; a failed run blocks nothing
    # From: Issue #1683 | PR #2020
    found=$(own_secondary_dir "${name}") || exit $?
    if [[ "${rotate}" -eq 1 ]]; then
        [[ -n "${found}" ]] \
            || die "No existing secondary '${name}' on this host. Run without --rotate to install it, or run --rotate from the parent of an old '${name}' directory."
    elif [[ -n "${found}" ]]; then
        die "Secondary '${name}' already exists in ${found}; rerun with --rotate to update it. Nothing was changed."
    fi
    # What: host check, then what asking the primary needs
    # Why: no install, no Docker restart on a host in use
    # From: Issue #1683 | PR #2017
    assert_secondary_host_free "${found}"
    install_missing_tools curl jq ip
    # What: the .env of the secondary dir; empty if none
    # Why: one file answers the wizard and keeps its values
    # From: Issue #1683 | PR #2017
    if [[ -n "${found}" ]]; then
        found_settings=$(stack_settings_dir "${found}") || exit $?
        existing_env_file="${found_settings}/.env"
    fi
    # What: an existing secondary's .env answers the wizard
    # Why: --rotate asks again only for the token
    # From: Issue #1683
    if [[ -n "${existing_env_file}" ]]; then
        stored_primary=$(get_env_var PRIMARY_URL "${existing_env_file}") \
            || die "Cannot read PRIMARY_URL from ${existing_env_file} (exit $?)."
        stored_listen=$(get_env_var LISTEN_IP "${existing_env_file}") \
            || die "Cannot read LISTEN_IP from ${existing_env_file} (exit $?)."
        stored_listen_https=$(get_env_var LISTEN_IP_HTTPS "${existing_env_file}") \
            || die "Cannot read LISTEN_IP_HTTPS from ${existing_env_file} (exit $?)."
        stored_ip_http=$(get_env_var IP_HTTP "${existing_env_file}") \
            || die "Cannot read IP_HTTP from ${existing_env_file} (exit $?)."
        stored_channel=$(get_env_var LANCACHE_IMAGE_CHANNEL "${existing_env_file}") \
            || die "Cannot read LANCACHE_IMAGE_CHANNEL from ${existing_env_file} (exit $?)."
        # What: a stored loopback bind means HTTPS is off
        # Why: a .env may hold it in place of an empty value
        # From: Issue #1683 | PR #2020
        loopback=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
        [[ "${stored_listen_https}" != "${loopback}" ]] || stored_listen_https=""
    fi
    # What: release channel: default without a stored one
    # Why: a new secondary most likely follows a release
    # From: Issue #1683
    local release_channel channel_default channel_problem
    release_channel=$(lancache_release_rows release) || exit $?
    # What: ask each missing value; check it at once
    # Why: an empty or bad answer is asked again, not later
    # From: Issue #1683 | PR #1980
    if [[ "${tty}" = 1 ]]; then
        local listen_default="${stored_listen}"
        [[ -n "${primary_arg}" ]] || ask_checked primary "Primary Admin-UI URL (${PRIMARY_URL_EXAMPLE})" "${stored_primary}" is_http_url "Not an http(s) URL"
        [[ -n "${token}" ]] || ask_checked token "Registration token (Admin-UI: DNS, Secondary DNS)" "" is_nonempty_value "The token is required"
        # What: the primary's channel, chosen as there
        # Why: the secondary clones and runs that channel
        # From: Issue #1683
        if [[ -z "${LANCACHE_IMAGE_CHANNEL:-}" ]]; then
            channel_default="${release_channel}"
            if [[ -n "${stored_channel}" ]]; then
                stored_channel=$(lancache_stack_pointer_channel_for "${stored_channel}") || exit $?
                if channel_problem=$(is_offered_channel "${stored_channel}"); then
                    channel_default="${stored_channel}"
                else
                    print_warn "Not a channel${channel_problem:+: ${channel_problem}}"
                fi
            fi
            printf '\n  %sChannel%s: choose the channel the primary runs.\n' "${BOLD}" "${RESET}"
            choose_lancache_channel "${channel_default}" secondary
        fi
        if [[ -z "${listen_ip}" ]]; then
            if [[ -z "${listen_default}" ]]; then
                listen_default=$(detect_lan_ip) \
                    || print_warn "No LAN IP detected (exit $?); enter the DNS IP of this secondary."
            fi
            printf '\n  %sDNS IP of this secondary%s: clients enter it as their DNS server.\n\n' "${BOLD}" "${RESET}"
            ask_checked listen_ip "DNS IP of this secondary" "${listen_default}" is_valid_ipv4 "Invalid IPv4 address"
        fi
    else
        # What: stored values hold without a terminal too
        # Why: a rotate must not move the IP or drop HTTPS
        # From: Issue #1683
        primary="${primary:-${stored_primary}}"
        listen_ip="${listen_ip:-${stored_listen}}"
        https_kept="${listen_ip_https:-${stored_listen_https}}"
    fi
    # What: no terminal: env, stored, else release channel
    # Why: the clone needs one channel before any change
    # From: Issue #1683
    [[ -n "${LANCACHE_IMAGE_CHANNEL:-}" ]] || LANCACHE_IMAGE_CHANNEL="${stored_channel:-${release_channel}}"
    validate_lancache_image_channel "${LANCACHE_IMAGE_CHANNEL}"
    die_if_any_empty "Required argument(s) missing (see ./setup.sh secondary --help)" \
        "--primary=${primary}" "--token (or LANCACHE_SECONDARY_TOKEN)=${token}"

    is_http_url "${primary}" \
        || die "--primary must be an http(s) URL: ${PRIMARY_URL_EXAMPLE}"
    # What: the primary answers before this host changes
    # Why: a wrong token costs no restart and no new code
    # From: Issue #1683
    local kit
    secondary_register_post kit "${primary}" "${token}" "${name}" "" true
    bad_response="Unrecognized response from primary server at ${primary}."
    # What: image values come from the preview answer
    # Why: wrong images must stop before registering
    # From: Issue #1683 | PR #2020
    response_image_registry=$(json_value .image_registry "${kit}") || die "${bad_response}"
    response_image_prefix=$(json_value .image_prefix "${kit}") || die "${bad_response}"
    response_image_channel=$(json_value .image_channel "${kit}") || die "${bad_response}"
    response_image_tag=$(json_value .image_tag "${kit}") || die "${bad_response}"
    # What: every field of the kit, checked on the preview
    # Why: later only write, pull and start may fail
    # From: Issue #1683
    read_secondary_kit "${kit}"
    # What: the chosen channel, checked against the primary
    # Why: the primary names its channel after the clone
    # From: Issue #1683 | PR #2017
    lancache_image_channel=$(lancache_stack_pointer_channel_for "${LANCACHE_IMAGE_CHANNEL}") || exit $?
    primary_channel=$(lancache_channel_of "${response_image_channel}" "${response_image_tag}") || exit $?
    if [[ -n "${primary_channel}" ]]; then
        primary_channel=$(lancache_stack_pointer_channel_for "${primary_channel}") || exit $?
        primary_tag_hint=""
        response_tag_kind=$(lancache_tag_kind "${response_image_tag}") || exit $?
        [[ "${response_tag_kind}" != fixed ]] || primary_tag_hint=" LANCACHE_IMAGE_TAG=${response_image_tag}"
        [[ "${primary_channel}" = "${lancache_image_channel}" ]] \
            || die "The primary runs the ${primary_channel} channel, this secondary chose ${lancache_image_channel}; nothing was registered. Rerun: LANCACHE_IMAGE_CHANNEL=${primary_channel}${primary_tag_hint} ./setup.sh secondary ..."
    fi

    ensure_stack_requirements_installed
    assert_secondary_host_free "${found}"
    # What: git for the channel clone, as on the primary
    # Why: the secondary runs from its channel's checkout
    # From: Issue #1683
    install_missing_tools git
    # What: the channel's code runs from here, as on install
    # Why: compose, SOT and this script come from one ref
    # From: Issue #1683 | PR #2017
    local -a again=(secondary --primary "${primary}" --name "${name}")
    [[ -z "${listen_ip}" ]] || again+=(--listen-ip "${listen_ip}")
    [[ -z "${listen_ip_https}" ]] || again+=(--listen-ip-https "${listen_ip_https}")
    [[ "${rotate}" -ne 1 ]] || again+=(--rotate)
    # What: the token goes to that setup.sh by environment
    # Why: argv shows it to every user of the host
    # From: Issue #1683
    export LANCACHE_SECONDARY_TOKEN="${token}"
    install_repo_follow_channel "${LANCACHE_IMAGE_CHANNEL}" "${again[@]}"
    unset LANCACHE_SECONDARY_TOKEN
    SCRIPT_DIR="${CHANNEL_CODE_DIR}"
    load_script_dir_sot
    # What: the secondary runs from deploy/prod of the clone
    # Why: one compose file; the stored role picks dns only
    # From: Issue #1683 | PR #2020
    install_dir="${PROD_STACK_DIR}"
    # What: the settings go to <state root>/secondary
    # Why: a channel switch swaps code, never settings
    # From: Issue #1683 | PR #2017
    settings_dir=$(secondary_settings_dir "${install_dir}") || exit $?
    secondary_env_file="${settings_dir}/.env"
    if [[ -n "${found}" && ! "${found}" -ef "${install_dir}" ]]; then
        move_from="${found}"
        # What: the real dir behind the link current
        # Why: current is elsewhere on the way back
        # From: Issue #1683 | PR #2017
        if is_prod_stack_path "${found}"; then
            move_from=$(physical_dir "${found}") || exit $?
        fi
    fi
    local host_addrs=""
    if [[ -n "${listen_ip}" ]]; then
        require_lan_ip "${listen_ip}" --listen-ip
    else
        listen_ip=$(detect_lan_ip) \
            || die "Could not auto-detect a secondary bind IP. Re-run with --listen-ip <ip>."
    fi
    # What: --rotate keeps its stored binds unchecked
    # Why: its own running container holds them
    # From: Issue #1683
    local own_binds="" bind_role
    local -a binds=()
    bind_role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    if [[ "${rotate}" -eq 1 && -n "${stored_listen}" ]]; then
        own_binds_into own_binds "${install_dir}" "${existing_env_file}" \
            "DNS_REPLICATION_ROLE=${bind_role}" "DNS_SECONDARY_NAME=${name}" "IP_HTTP=${stored_listen}"
    fi
    stack_binds_into binds "${install_dir}" "" "DNS_REPLICATION_ROLE=${bind_role}" \
        "DNS_SECONDARY_NAME=${name}" "IP_HTTP=${listen_ip}" "LISTEN_IP=${listen_ip}" || exit $?
    choose_bind_ip listen_ip binds "${own_binds}" "re-run with --listen-ip <ip> or free the ports." 1
    print_ok "Secondary DNS bind IP: ${listen_ip}"
    ip_https=$(json_value .primary_https "${kit}") || die "${bad_response}"
    if [[ -z "${ip_https}" ]]; then
        [[ -z "${https_kept}" ]] || print_warn "The primary has no HTTPS any more; the second DNS IP ${https_kept} is not used."
        [[ -z "${listen_ip_https}" ]] \
            || die "--listen-ip-https needs HTTPS on the primary, and the primary has none."
    elif listen_ip_https="${listen_ip_https:-${https_kept}}"; [[ -n "${listen_ip_https}" ]]; then
        require_lan_ip "${listen_ip_https}" --listen-ip-https
        secondary_https_bind listen_ip_https "${listen_ip}" binds "${own_binds}" "${name}"
    elif [[ "${tty}" = 1 ]]; then
        # What: https asked with the other questions
        # Why: no change before all answers are known
        # From: Issue #1683
        local https_default="Y" https_listen_default
        [[ -z "${existing_env_file}" || -n "${stored_listen_https}" ]] || https_default="N"
        if confirm "The primary serves HTTPS on ${ip_https}. Enable HTTPS secondary support?" "${https_default}"; then
            https_listen_default="${stored_listen_https:-$(next_ipv4 "${listen_ip}")}" || exit $?
            printf '\n  %sSecond DNS IP of this secondary%s: HTTPS clients enter it as their DNS server;\n' "${BOLD}" "${RESET}"
            printf '  it must differ from %s.\n\n' "${listen_ip}"
            ask_checked listen_ip_https "Second DNS IP of this secondary (HTTPS clients)" "${https_listen_default}" is_valid_ipv4 "Invalid IPv4 address"
            secondary_https_bind listen_ip_https "${listen_ip}" binds "${own_binds}" "${name}"
        fi
    fi
    # What: no second DNS IP means no HTTPS here
    # Why: HTTPS stays optional; IP_HTTPS only with its bind
    # From: Issue #1683 | PR #2020
    [[ -n "${listen_ip_https}" ]] || ip_https=""
    require_free_binds "${own_binds}" "${binds[@]}"
    # What: missing bind IPs are added after all answers
    # Why: no change before all answers; asks as the primary
    # From: Issue #1683
    local host_ref=""
    hold_operation_lock secondary || exit $?
    host_ref=$(detect_lan_ip) || print_warn "No LAN IP detected (exit $?); cannot offer to add a bind IP."
    ensure_host_ipv4 "${host_ref}" "${listen_ip}" "${listen_ip_https}"
    assert_prebuilt_image_platform_supported

    lancache_image_registry=$(shell_or_env_value LANCACHE_IMAGE_REGISTRY "${existing_env_file}") || exit $?
    lancache_image_registry=$(LANCACHE_IMAGE_REGISTRY="${lancache_image_registry:-${response_image_registry}}" \
        resolve_lancache_image_registry) || die "Cannot resolve the image registry (exit $?)."

    lancache_image_prefix=$(shell_or_env_value LANCACHE_IMAGE_PREFIX "${existing_env_file}") || exit $?
    lancache_image_prefix=$(LANCACHE_IMAGE_PREFIX="${lancache_image_prefix:-${response_image_prefix}}" \
        resolve_lancache_image_prefix) || die "Cannot resolve the image prefix (exit $?)."

    # What: a set tag wins, else the primary's fixed tag
    # Why: the secondary runs the images of its primary
    # From: Issue #1683 | PR #2020
    tag_input="${LANCACHE_IMAGE_TAG:-}"
    response_tag_kind=$(lancache_tag_kind "${response_image_tag}") || exit $?
    if [[ -z "${tag_input}" && "${response_tag_kind}" = fixed ]]; then
        tag_input="${response_image_tag}"
    fi
    # What: every image pin, by the owner the install uses
    # Why: the images must match those of the primary
    # From: Issue #1683 | PR #2020
    local secondary_refs="" resolved_tag=""
    LANCACHE_IMAGE_REGISTRY="${lancache_image_registry}" \
        LANCACHE_IMAGE_PREFIX="${lancache_image_prefix}" \
        LANCACHE_IMAGE_CHANNEL="${lancache_image_channel}" \
        LANCACHE_IMAGE_TAG="${tag_input}" \
        lancache_expected_image_pins resolved_tag secondary_refs ""
    lancache_image_tag="${resolved_tag}"

    # What: verifies tag platform before secondary writes
    # Why: a platform failure must stop before registering
    # From: Issue #1683 | PR #2020
    assert_resolved_image_tag_platform_supported "${lancache_image_registry}" "${lancache_image_prefix}" "${lancache_image_tag}"

    # What: IP_HTTP is the primary's own IP_HTTP, not asked
    # Why: zones, logs, API and cache use one address
    # From: Issue #1683 | PR #2020
    if [[ -n "${stored_ip_http}" && "${stored_ip_http}" != "${ip_http}" ]]; then
        print_warn "IP_HTTP of this secondary changes from ${stored_ip_http} to the primary's address ${ip_http}."
    fi
    if host_addrs=$(host_ipv4_addresses); then
        if row_value "${ip_http}" ' ' "${host_addrs}" > /dev/null; then
            print_warn "Cache IP ${ip_http} is an address of this host; it must be the proxy IP of the primary."
        fi
    else
        print_host_addresses_failed "$?" warn
    fi
    validate_env_value PRIMARY_URL "${primary}"

    # What: own snmp community; kept on --rotate
    # Why: the secondary render needs an SNMP community
    # From: Issue #1683
    local snmp_community
    snmp_community=$(get_or_generate_secret SNMP_COMMUNITY "${existing_env_file}" stack) || exit $?

    # What: own compose profiles survive --rotate
    # Why: rotate rewrites .env; the role is set anew below
    # From: Issue #1683 | PR #2017
    local own_profiles=""
    if [[ -n "${existing_env_file}" ]]; then
        own_profiles=$(get_env_var COMPOSE_PROFILES "${existing_env_file}") || exit $?
    fi

    # What: the .env of the secondary, checked, then locked
    # Why: one writer at a time; a bad value writes nothing
    # From: Issue #1683 | PR #2020
    local role_secondary env_text
    role_secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    validate_env_value LISTEN_IP "${listen_ip}"
    validate_env_value IP_HTTP "${ip_http}"
    if [[ -n "${move_from}" ]] && old_secondary_ran "${move_from}"; then
        move_ran=1
    fi
    print_step "Registering secondary"

    # What: lock and pause first, then the primary's entry
    # Why: a busy lock must not leave an entry behind
    # From: Issue #1683
    begin_stack_change secondary settings_exit
    SECONDARY_ENTRY="${name} at ${primary}"
    secondary_register_post response "${primary}" "${token}" "${name}" "${listen_ip}" false

    # What: the HTTPS IP must match the one read before
    # Why: the answers were given for that HTTPS state
    # From: Issue #1683 | PR #2020
    local kit_https
    kit_https=$(json_value .primary_https "${response}") || die "${bad_response}"
    [[ -z "${listen_ip_https}" || "${kit_https}" = "${ip_https}" ]] \
        || die "The primary's HTTPS IP changed during setup (${ip_https} -> ${kit_https:-none}); run setup.sh secondary again."
    read_secondary_kit "${response}"
    # What: no own https IP leaves LISTEN_IP_HTTPS empty
    # Why: compose owns the off bind and both ports
    # From: Issue #1683 | PR #2020
    env_text="PRIMARY_URL=${primary}
DNS_SECONDARY_NAME=${name}
DNS_REPLICATION_ROLE=${role_secondary}
IP_HTTP=${ip_http}
LISTEN_IP=${listen_ip}
IP_HTTPS=${ip_https}
LISTEN_IP_HTTPS=${listen_ip_https}
PDNS_API_KEY=${pdns_api_key}
SNMP_COMMUNITY=${snmp_community}
DDNS_TSIG_KEY=${ddns_tsig_key}
DDNS_TSIG_NAME=${tsig_name}
DNS_SECONDARY_ZONES=${secondary_zones}
DNS_LOCAL_REVERSE_ZONES=${local_reverse}
LANCACHE_IMAGE_REGISTRY=${lancache_image_registry}
LANCACHE_IMAGE_PREFIX=${lancache_image_prefix}
LANCACHE_IMAGE_CHANNEL=${lancache_image_channel}
LANCACHE_IMAGE_TAG=${lancache_image_tag}"
    # What: every other line of the old .env stays as it is
    # Why: rotate renews keys; it drops no operator value
    # From: Issue #1683
    local kept_key kept_keys kept_raw kept_file
    local -a kept_files=() env_lines=()
    if [[ -n "${existing_env_file}" ]]; then
        # What: .env.local of an old dir first; it wins
        # Why: that dir is left behind; prod copies the file
        # From: Issue #1683
        { is_prod_stack_path "${found}" || [[ ! -f "${existing_env_file}.local" ]]; } \
            || kept_files+=("${existing_env_file}.local")
        kept_files+=("${existing_env_file}")
    fi
    for kept_file in "${kept_files[@]}"; do
        kept_keys=$(env_file_keys "${kept_file}") || exit $?
        while IFS= read -r kept_key; do
            [[ -n "${kept_key}" ]] || continue
            mapfile -t env_lines <<< "${env_text}" || exit $?
            ! list_has "${kept_key}" "${env_lines[@]%%=*}" || continue
            kept_raw=$(env_raw_assignments "${kept_key}" "${kept_file}" last only) || exit $?
            env_text+=$'\n'"${kept_key}=${kept_raw}"
        done <<< "${kept_keys}"
    done
    mkdir -p -- "${settings_dir}" || die "Failed to create ${settings_dir} (exit $?)."
    local env_before=""
    [[ ! -f "${secondary_env_file}" ]] || work_path env_before "${settings_dir}/.env.before.XXXXXX"
    begin_settings_change "${secondary_env_file}" "${env_before}"
    # What: the operator's override files move along
    # Why: from here on only the settings dir is read
    # From: Issue #1683 | PR #2017
    if is_prod_stack_path "${found}" && [[ "${found_settings}" != "${settings_dir}" ]]; then
        local f
        for f in "${CHANNEL_STACK_FILES[@]}"; do
            [[ "${f}" != .env && -f "${found_settings}/${f}" ]] || continue
            SETTINGS_ADDED+=("${settings_dir}/${f}")
            copy_with_attributes --content "${found_settings}/${f}" "${settings_dir}/${f}" \
                || die "Failed to copy ${found_settings}/${f} to ${settings_dir} (exit $?)."
        done
    fi
    with_env_lock "${secondary_env_file}" write_file_atomically "${secondary_env_file}" <<< "${env_text}" \
        || die "Failed to write ${secondary_env_file} (exit $?)."
    write_lancache_image_refs "${secondary_env_file}" "${secondary_refs}" || exit $?
    set_compose_profiles "${install_dir}" "${secondary_env_file}" "${own_profiles}" || exit $?
    print_ok ".env written: ${secondary_env_file}"

    pull_stack_images "${install_dir}" "${secondary_env_file}" "nothing was started or stopped."
    SETTINGS_COMPLETE=1
    [[ "${CHANNEL_CODE_IN_PLACE}" = 1 ]] || set_active_channel_dir "${CHANNEL_CODE_DIR}"
    # What: the old secondary stops; files and volume stay
    # Why: one dns container name; rollback starts it again
    # From: Issue #1683 | PR #2020
    if [[ -n "${move_from}" ]]; then
        print_step "Stopping the old secondary in ${move_from}"
        old_secondary_act stop "${move_from}" \
            || secondary_start_failed "${move_from}" "${install_dir}" "the old one did not stop (exit $?)"
    fi
    print_step "Starting secondary DNS container"
    stack_up "${install_dir}" "${secondary_env_file}" -d \
        || secondary_start_failed "${move_from}" "${install_dir}" "start failed (exit $?)"
    if started_stack_health_gate "${install_dir}" "${secondary_env_file}"; then
        print_ok "Secondary DNS '${name}' is running from ${install_dir}. Configure this host's IP as DNS on your clients."
        # What: old containers go; files and volumes stay
        # Why: the new one took over their name and job
        # From: Issue #1683 | PR #2020
        [[ -z "${move_from}" ]] || old_secondary_act rm "${move_from}" \
            || print_warn "Could not remove the old containers of ${move_from} (exit $?); remove them by hand."
        # What: old settings in channel dirs go later
        # Why: until then an older setup.sh still finds them
        # From: Issue #1683 | PR #2017
        [[ "${found_settings}" != "${settings_dir}" || "${settings_dir}" = "${install_dir}" ]] \
            || remove_moved_secondary_settings "${name}"
        # What: the same host services as a primary
        # Why: start at boot and drift repair for every role
        # From: Issue #1683 | PR #2020
        print_step "Installing host services"
        unit_dir="${install_dir}"
        if [[ "${CHANNEL_CODE_IN_PLACE}" = 0 ]]; then
            unit_dir=$(channel_active_stack) || exit $?
        fi
        write_lancache_host_services "${unit_dir}"
        if [[ "${HOST_SERVICES_AVAILABLE}" = 1 ]]; then
            start_stack_units
        fi
    elif [[ -n "${move_from}" ]]; then
        secondary_start_failed "${move_from}" "${install_dir}" "not healthy"
    else
        # What: an unhealthy secondary ends with an error
        # Why: only the way back is missing without one
        # From: Issue #1683 | PR #2017
        die_with_recovery_help "Secondary DNS '${name}' was started, but it is not healthy; its host services were not enabled. Fix the cause, then run: setup.sh secondary --name ${name} --rotate" "${install_dir}"
    fi
}

# What: true when old dir $1 ran, or a killed run stopped it
# Why: only what ran is started again on the way back
# From: Issue #1683
old_secondary_ran() {
    local rows
    rows=$(containers_of_dir "$1" status=running) || exit $?
    [[ -n "${rows}" ]] || rows=$(containers_of_dir "$1" 'name=-old$') || exit $?
    [[ -n "${rows}" ]]
}

# What: stop, start or rm of the containers of an old dir
# Why: by label; its compose file needs an SOT long gone
# From: Issue #1683 | PR #2020
old_secondary_act() {
    local action="$1" dir="$2" rows id info name setup_sh
    # What: a prod dir shares the compose project
    # Why: compose replaces its container by itself
    # From: Issue #1683 | PR #2020
    if is_prod_stack_path "${dir}"; then
        [[ "${action}" = start && "${move_ran}" = 1 ]] || return 0
        setup_sh=$(unit_setup_sh "${dir}") || return $?
        ( STACK_SETUP_SH="${setup_sh}" stack_compose "${dir}" "${dir}/.env" up -d )
        return
    fi
    if [[ "${action}" = rm ]]; then
        remove_containers_of_dir "${dir}"
        return
    fi
    rows=$(containers_of_dir "${dir}") || return $?
    while IFS='|' read -r id _; do
        [[ -n "${id}" ]] || continue
        info=$(docker inspect --format '{{.State.Running}} {{.Name}}' "${id}") || return $?
        name="${info#* /}"
        # What: <name>-old ran before, <name>-off did not
        # Why: the way back starts only what ran, reruns too
        # From: Issue #1683
        case "${action}:${info}" in
            stop:*-off) ;;
            stop:*-old) docker stop "${id}" >/dev/null || return $? ;;
            stop:true*)
                # What: the name is set before the stop
                # Why: a rerun must see that it ran
                # From: Issue #1683
                docker rename "${id}" "${name}-old" || return $?
                docker stop "${id}" >/dev/null || return $?
                ;;
            stop:*) docker rename "${id}" "${name}-off" || return $? ;;
            start:*-old)
                docker rename "${id}" "${name%-old}" || return $?
                docker start "${id}" >/dev/null || return $?
                ;;
            start:*-off) docker rename "${id}" "${name%-off}" || return $? ;;
            *) ;;
        esac
    done <<< "${rows}"
}

# What: removes settings of secondary $1 from channel dirs
# Why: the keys may lie in one place only
# From: Issue #1683 | PR #2017
remove_moved_secondary_settings() {
    local name="$1" dirs dir stored
    dirs=$(host_stack_dirs) || exit $?
    while IFS= read -r dir; do
        stored=$(get_env_var DNS_SECONDARY_NAME "${dir}/.env" last only) || exit $?
        [[ "${stored}" = "${name}" ]] || continue
        remove_stack_settings "${dir}" || exit $?
        print_ok "Old settings in ${dir} removed"
    done <<< "${dirs}"
}

# What: a failed new secondary gives way to the old one
# Why: the host must never stay without its DNS
# From: Issue #1683 | PR #2020
secondary_start_failed() {
    local old="$1" new="$2" why="$3" start_rc dns_container
    [[ -n "${old}" ]] || die "The secondary in ${new}: ${why}. Review the Docker logs."
    local env_file
    env_file=$(runtime_env_file_for_install_dir "${new}") || exit $?
    stack_compose "${new}" "${env_file}" down || print_warn "Could not stop the new secondary in ${new} (exit $?)."
    # What: settings and current go back to the old code
    # Why: channel dirs share <state root>/secondary
    # From: Issue #1683 | PR #2017
    if ! ( put_settings_back ); then
        # What: the exit handler tries again and says how
        # Why: it keeps the copy and the convergence pause
        # From: Issue #1683 | PR #2017
        SETTINGS_COMPLETE=0
        die "The new secondary: ${why}; its settings ${env_file} could not be put back, and the old one in ${old} was not started."
    fi
    # What: a link that stays wrong only warns here
    # Why: the old secondary must still get its state back
    # From: Issue #1683
    if is_channel_layout_repo "${old%/"${PROD_STACK_REL}"}"; then
        ( set_active_channel_dir "${old%/"${PROD_STACK_REL}"}" ) \
            || print_warn "Fix the link named above by hand; the return to the old secondary goes on."
    fi
    old_secondary_act start "${old}" \
        || {
            start_rc=$?
            dns_container=$(prod_env_default CONTAINER_NAME_DNS) || exit $?
            die "The new secondary: ${why}; the old one in ${old} did not start again either (exit ${start_rc}). Start it by hand: docker start ${dns_container}."
        }
    [[ "${move_ran}" = 1 ]] \
        || die "The new secondary: ${why}. The old one in ${old} is back and stopped, as before this run."
    die "The new secondary: ${why}. The old one in ${old} runs again; nothing else was changed."
}

# What: loads the SOT of SCRIPT_DIR and the prod paths
# Why: after a code switch the old SOT values are wrong
# From: Issue #1683 | PR #2017
load_script_dir_sot() {
    LANCACHE_SOT_TEXT=$(lancache_repo_file_text "${LANCACHE_SOT}") || exit $?
    RUNTIME_DEFAULTS_ROWS=""
    RUNTIME_DEFAULTS_ROWS=$(runtime_defaults_list) || exit $?
    PROD_COMPOSE_REL=$(lancache_sot_value compose_file runtime) || exit $?
    PROD_STACK_REL="${PROD_COMPOSE_REL%/*}"
    PROD_COMPOSE="${SCRIPT_DIR}/${PROD_COMPOSE_REL}"
    PROD_STACK_DIR="${SCRIPT_DIR}/${PROD_STACK_REL}"
    # What: the lock wait of the old code is dropped
    # Why: each code reads the value of its own SOT
    # From: Issue #1683
    _ENV_LOCK_WAIT=""
}

# What: the first .env text; values are unquoted
# Why: the check below reads the keys from this body
# From: Issue #1683 | PR #1912
render_initial_env() {
    cat <<EOF
# What: LAN IP for HTTP; HTTP cached, HTTPS passed on
# Why: HTTP mode needs no CA certificate
# From: Issue #1683 | PR #1858
IP_HTTP=${IP_HTTP}

# What: second LAN IP for the HTTPS DNS and proxy
# Why: only with HTTPS mode; empty in HTTP mode
# From: Issue #1683 | PR #1858
IP_HTTPS=${IP_HTTPS}

# What: root of all persistent state
# Why: cache, DNS, DHCP and NTP data live below it
# From: Issue #1683 | PR #1858
LANCACHE_STATE_DIR=${LANCACHE_STATE_DIR}

HTTPS_ENABLED=${HTTPS_ENABLED}

# What: cache directory, only when it is not the default
# Why: the default lies below LANCACHE_STATE_DIR
# From: Issue #1683 | PR #2017
${CACHE_DIR_LINE}

# What: index RAM in MB and cache size in whole GiB
# Why: .env never repeats a runtime.defaults value
# From: Issue #1683 | PR #2017
${CACHE_MEM_MB_LINE}
${CACHE_MAX_GB_LINE}

# What: image source; a channel pins each image digest
# Why: pulls go by digest or by an immutable tag
# From: Issue #1683 | PR #1858
LANCACHE_IMAGE_REGISTRY=${LANCACHE_IMAGE_REGISTRY}
LANCACHE_IMAGE_PREFIX=${LANCACHE_IMAGE_PREFIX}
LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL}
LANCACHE_IMAGE_TAG=${LANCACHE_IMAGE_TAG}

# What: Kea directory, only when it is not the default
# Why: the default lies below LANCACHE_STATE_DIR
# From: Issue #1683 | PR #2017
${KEA_DATA_DIR_LINE}
# What: DHCP_MODE, only when it is not the default
# Why: a plain install keeps the DHCP of the router
# From: Issue #1683 | PR #2017
${DHCP_MODE_LINE}
DHCP_SUBNET=${DHCP_SUBNET}
DHCP_GATEWAY=${DHCP_GATEWAY}
DHCP_RANGE_START=${DHCP_RANGE_START}
DHCP_RANGE_END=${DHCP_RANGE_END}
DHCP_SUBNET_START=${DHCP_SUBNET_START}
DHCP_DNS_PRIMARY=${DHCP_DNS_PRIMARY}
DHCP_DNS_SECONDARY=${DHCP_DNS_SECONDARY}
UPSTREAM_DHCP_IP=${UPSTREAM_DHCP_IP}
# What: relay local address (giaddr); see docs/README.md
# Why: only DHCP_MODE=dnsmasq-relay uses it
# From: Issue #1683 | PR #1858
DHCP_RELAY_LOCAL_ADDR=${DHCP_RELAY_LOCAL_ADDR}

# What: optional dnsmasq proxy options; empty by default
# Why: only PXE clients get them via ProxyDHCP
# From: Issue #1683 | PR #1858
DHCP_PROXY_INTERFACE=${DHCP_PROXY_INTERFACE}
DHCP_PROXY_ROUTER=${DHCP_PROXY_ROUTER}
DHCP_NTP_SERVERS=${DHCP_NTP_SERVERS}
DHCP_PROXY_DOMAIN=${DHCP_PROXY_DOMAIN}
DHCP_PROXY_BOOT_FILENAME=${DHCP_PROXY_BOOT_FILENAME}
DHCP_PROXY_BOOT_SERVER=${DHCP_PROXY_BOOT_SERVER}
# What: PXE boot-pointer fields; empty means no PXE
# Why: dnsmasq-proxy points PXE clients only when set
# From: Issue #705
DHCP_PROXY_PXE_BOOT_SERVER=${DHCP_PROXY_PXE_BOOT_SERVER}
DHCP_PROXY_PXE_BOOT_FILENAME_BIOS=${DHCP_PROXY_PXE_BOOT_FILENAME_BIOS}
DHCP_PROXY_PXE_BOOT_FILENAME_UEFI=${DHCP_PROXY_PXE_BOOT_FILENAME_UEFI}

# What: NTP_ENABLED, only when it is not the default
# Why: the watchdog runs chronyd in services only when 1
# From: Issue #1683 | PR #1912
${NTP_ENABLED_LINE}

# What: generated secrets; keep them unchanged
# Why: DHCP, DNS and the Admin UI share these values
# From: Issue #1683 | PR #1858
KEA_CTRL_TOKEN=${KEA_CTRL_TOKEN?}
DDNS_TSIG_KEY=${DDNS_TSIG_KEY?}
PDNS_API_KEY=${PDNS_API_KEY?}
SNMP_COMMUNITY=${SNMP_COMMUNITY?}

# What: token for ./setup.sh secondary registration
# Why: whoever knows it can register a secondary
# From: Issue #1683 | PR #1858
SECONDARY_REGISTRATION_TOKEN=${SECONDARY_REGISTRATION_TOKEN?}

# What: 1 = a host service runs ./setup.sh auto-update
# Why: an update restarts the containers of the stack
# From: Issue #1683 | PR #1858
AUTO_UPDATE_ENABLED=${AUTO_UPDATE_ENABLED}

# What: external DNS; empty zones send all names there
# Why: a router may answer the names of LAN devices
# From: Issue #1918 | PR #1858
DNS_UPSTREAM_SERVERS=${DNS_UPSTREAM_SERVERS}
DNS_UPSTREAM_ZONES=${DNS_UPSTREAM_ZONES}
DNS_UPSTREAM_UNSIGNED_ZONES=${DNS_UPSTREAM_UNSIGNED_ZONES}

# What: DHCP_DOMAIN, the LAN domain, if not the default
# Why: the Admin UI DNS settings can change it later
# From: Issue #1683 | PR #1980
${DHCP_DOMAIN_LINE}

# What: more LAN domains, comma separated; may be empty
# Why: each one is its own zone; the Admin UI edits them
# From: Issue #1683
DNS_EXTRA_LAN_DOMAINS=${DNS_EXTRA_LAN_DOMAINS}

# What: 1 = LanCache-NG answers private PTR lookups itself
# Why: kea DDNS writes PTR records into these zones
# From: Issue #1918 | PR #1858
${DNS_LOCAL_REVERSE_ZONES_LINE}

# What: Admin UI login; empty only with ALLOW_INSECURE_UI
# Why: an open Admin UI controls the whole stack
# From: Issue #1683 | PR #1858
UI_AUTH_USER=${UI_AUTH_USER}
UI_AUTH_PASSWORD_HASH=${UI_AUTH_PASSWORD_HASH}
ALLOW_INSECURE_UI=${ALLOW_INSECURE_UI}

# What: session lifetime in seconds
# Why: a login must not stay valid forever
# From: Issue #1683 | PR #1858
UI_SESSION_TTL_SECONDS=${UI_SESSION_TTL_SECONDS}

# What: UI_BIND_IP binds the Admin UI elsewhere than IP_HTTP
# Why: ${UI_LOOPBACK_HINT} limits access to this host
# From: Issue #1683 | PR #1858
EOF
}

# What: checks every ${VAR} the text uses, before writing
# Why: a value with a newline or quote would break .env
# From: Issue #1683 | PR #1912
validate_initial_env() {
    local body line key ref
    body=$(declare -f render_initial_env) \
        || die "Cannot read render_initial_env (exit $?)."
    while IFS= read -r line; do
        key="${line%%=*}"
        is_env_name "${key}" || key=""
        # What: every form counts: ${VAR}, ${VAR?}
        # Why: the secrets are written as ${VAR?}
        # From: Issue #1683 | PR #2017
        while [[ "${line}" =~ \$\{([A-Za-z_][A-Za-z0-9_]*)[^}]*\} ]]; do
            ref="${BASH_REMATCH[1]}"
            validate_env_value "${key:-${ref%_LINE}}" "${!ref-}"
            line="${line/"${BASH_REMATCH[0]}"/}"
        done
    done <<< "${body}"
}

# What: first-user production flow, linear and readable
# Why: containers may start only with a complete config
# From: Issue #1683 | PR #1858
cmd_install() {
    local docker_version_raw docker_version_numbers install_channel INSTALL_DIR ENV_FILE found_env
    local host_unit_owner detected_ip detect_rc IP_HTTP IP_HTTPS https_yn HTTPS_ENABLED
    local suggested_https own_binds keep_ip_http https_mode_word STATE_ROOT_DEFAULT CACHE_DIR
    local cache_default cache_max_gb_default default_cache_gb cache_gb default_cache_mem_mb
    local CACHE_MEM_MB auto_update_yn auto_update_word auto_update_text AUTO_UPDATE_ENABLED
    local default_dhcp_domain DHCP_DOMAIN DNS_EXTRA_LAN_DOMAINS default_dhcp_mode DHCP_MODE
    local dhcp_modes DHCP_SUBNET_DEFAULT DHCP_GATEWAY_DEFAULT DHCP_RANGE_START_DEFAULT
    local DHCP_RANGE_END_DEFAULT DHCP_SUBNET_START_DEFAULT KEA_DATA_DIR DHCP_SUBNET DHCP_GATEWAY
    local DHCP_RANGE_START DHCP_RANGE_END DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY
    local UPSTREAM_DHCP_IP DHCP_RELAY_LOCAL_ADDR DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER
    local DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER
    local DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS
    local DHCP_PROXY_PXE_BOOT_FILENAME_UEFI kea_default boot_filename_error install_reverse_zones
    local install_reverse_names ntp_yn ntp_port ntp_default_word NTP_ENABLED NTP_DATA_DIR
    local UI_LOOPBACK_HINT UI_AUTH_USER UI_AUTH_PASSWORD UI_AUTH_PASSWORD_HASH ALLOW_INSECURE_UI
    local ui_user_default existing_ui_user insecure_yn env_copy install_override LANCACHE_IMAGE_REFS
    local secret_rows secret_key secret_value UI_SESSION_TTL_SECONDS CACHE_DIR_LINE
    local KEA_DATA_DIR_LINE CACHE_MEM_MB_LINE CACHE_MAX_GB_LINE DHCP_MODE_LINE DHCP_DOMAIN_LINE
    local DNS_LOCAL_REVERSE_ZONES_LINE default_ntp NTP_ENABLED_LINE syslog_ng_log_dir runtime_id
    local frame_line start_now suffix_repo_root install_healthy upstream_rc auto_unit_name ui_url_rc
    local ui_svc ui_port ui_url ca_state_dir ca_cert_name lan_addresses chown_err compose_version
    local DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES
    local DNS_LOCAL_REVERSE_ZONES
    local -a extra_entries install_lan_zones binds=()
    print_title_box "Initial Setup"
    printf "  This script sets up LanCache-NG and starts all containers.\n"
    printf "  After: ./setup.sh update  |  ./setup.sh debug  |  ./setup.sh update-ip\n"
    printf "  Help:  ./setup.sh --help (use './setup.sh <command> --help' for details)\n"

    # What: list-prompts skips root, Docker, git checks
    # Why: lets list-prompts run cheaply in CI
    # From: Issue #1683 | PR #1858
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
        print_step "Checking prerequisites"

        # What: installs what the stack needs on this host
        # Why: every later step uses Docker, jq or the tools
        # From: Issue #1683 | PR #2017
        assert_primary_host_free
        # What: an install without a terminal ends here
        # Why: it always asks; the host must not change yet
        # From: Issue #1683
        require_terminal "Server IP (HTTP mode)"
        ensure_stack_requirements_installed
        assert_primary_host_free

        # What: no checkout here: the channel step clones it
        # Why: it goes right into the chosen channel's dir
        # From: Issue #1683 | PR #1858
        if [[ ! -f "${PROD_COMPOSE}" ]]; then
            print_warn "No local repo found — the code of the chosen channel goes to ${DEFAULT_INSTALL_DIR}/<channel>."
            install_missing_tools git
        fi

        # What: version lines; an unknown version only warns
        # Why: a cosmetic print must not abort the install
        # From: Issue #1377
        docker_version_raw="$(docker --version)" || die "docker --version failed (exit $?)."
        if docker_version_numbers="$(grep -oP '[\d.]+' <<<"${docker_version_raw}")"; then
            print_ok "Docker ${docker_version_numbers%%$'\n'*}"
        else
            print_warn "Docker version not recognised: ${docker_version_raw}"
        fi
        if compose_version="$(docker compose version --short)"; then
            print_ok "Docker Compose ${compose_version}"
        else
            print_warn "Docker Compose version unavailable (exit $?)"
        fi
    fi

    # What: the image channel to install
    # Why: first, so the checkout can follow it
    # From: Issue #1683 | PR #1858
    print_step "Release channel"

    # What: the default is SOT release.install_channel
    # Why: an untested channel never installs unwarned
    # From: Issue #1683 | PR #1858
    install_channel=$(lancache_sot_value install_channel release) || exit $?
    choose_lancache_channel "${install_channel}" install

    # What: setup runs from the channel's dir
    # Why: compose files and images from one ref at once
    # From: Issue #1683 | PR #1858
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
        install_repo_follow_channel "${LANCACHE_IMAGE_CHANNEL}" "$@"
    fi

    # What: the stack runs from this checkout's deploy/prod
    # Why: AG-KD-008: deploy/prod is the only profile
    # From: Issue #1683 | PR #1858
    INSTALL_DIR="${PROD_STACK_DIR}"
    ENV_FILE="${INSTALL_DIR}/.env"

    # What: an existing install: asked before any change
    # Why: a no must leave the host as it was
    # From: Issue #1683 | PR #2017
    print_step "Existing install"
    for found_env in "${ENV_FILE}" "${ENV_FILE}.local"; do
        [[ -f "${found_env}" ]] || continue
        print_warn "Existing configuration found: ${found_env}"
        confirm_unless_yes 0 "Overwrite?"
        break
    done
    # What: asks before taking units of another install
    # Why: the other install would no longer start at boot
    # From: Issue #1683 | PR #1980
    host_unit_owner=$(stack_unit_install_dir) || exit $?
    if [[ -n "${host_unit_owner}" && ! "${host_unit_owner}" -ef "${INSTALL_DIR}" ]]; then
        print_warn "Host services now run the install in ${host_unit_owner}."
        confirm "Move them to ${INSTALL_DIR}?" "N" \
            || die "Stopped; host services stay with ${host_unit_owner}. Nothing was changed."
    fi
    print_ok "Installing into ${INSTALL_DIR}"

    # What: LAN IPs and HTTPS mode
    # Why: the DNS and proxy containers listen on these IPs
    # From: Issue #1683 | PR #1858
    print_step "Network configuration"

    # What: listing or detection failure leaves no default
    # Why: AG-SEC-007; a host without ip must not abort
    # From: Issue #1683 | PR #1858
    detected_ip=""
    if lan_addresses=$(host_ipv4_addresses lan); then
        printf "\n  Found LAN addresses:\n"
        print_host_addresses "${lan_addresses}"
        detect_rc=0
        detected_ip=$(detect_lan_ip) || detect_rc=$?
        [[ "${detect_rc}" -eq 0 ]] \
            || print_warn "No LAN IP detected (exit ${detect_rc}; see above); enter it below."
    else
        print_host_addresses_failed "$?" warn "Enter them below."
    fi
    printf "\n"

    # What: both LAN IPs start empty before they are asked
    # Why: ask_checked fills them by name; the init shows it
    # From: Issue #1683 | PR #1912
    IP_HTTP=""
    IP_HTTPS=""
    ask_checked IP_HTTP "Server IP (HTTP mode)" "${detected_ip}" is_valid_ipv4 "Invalid IPv4 address"

    printf "\n"
    printf '  %sHTTPS mode%s: also caches HTTPS downloads (Epic, EA, Blizzard…)\n' "${BOLD}" "${RESET}"
    printf "  Needs a second LAN IP and a CA certificate on clients.\n\n"
    https_yn=$(yn_default HTTPS_ENABLED) || exit $?
    HTTPS_ENABLED=0
    confirm_flag HTTPS_ENABLED "Enable HTTPS mode?" "${https_yn}"
    # What: the second LAN IP only with HTTPS mode
    # Why: HTTPS is optional; HTTP mode needs one IP
    # From: Issue #1683 | PR #1912
    if [[ "${HTTPS_ENABLED}" = 1 ]]; then
        suggested_https=$(next_ipv4 "${IP_HTTP}") || exit $?
        ask_checked IP_HTTPS "Second LAN IP (HTTPS mode)" "${suggested_https}" is_valid_ipv4 "Invalid IPv4 address"
        require_separate_lan_ips "${IP_HTTP}" "${IP_HTTPS}"
    fi
    # What: every port free on each used IP; own ones kept
    # Why: a busy one fails only at container start
    # From: Issue #1683 | PR #2017
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
        own_binds="" keep_ip_http=""
        if has_settings_file "${INSTALL_DIR}"; then
            keep_ip_http=$(get_env_var IP_HTTP "${ENV_FILE}") || exit $?
        fi
        if [[ -n "${keep_ip_http}" ]]; then
            own_binds_into own_binds "${INSTALL_DIR}" "${ENV_FILE}"
        fi
        stack_binds_into binds "${INSTALL_DIR}" "" "IP_HTTP=${IP_HTTP}" "IP_HTTPS=${IP_HTTPS}" || exit $?
        choose_lan_binds IP_HTTP IP_HTTPS binds "${own_binds}"
    fi
    https_mode_word=$([[ "${HTTPS_ENABLED}" = 1 ]] && echo "enabled (second IP ${IP_HTTPS})" || echo disabled) || exit $?
    print_ok "HTTPS mode ${https_mode_word}"

    # What: the directory for all persistent state
    # Why: cache, DNS, DHCP and NTP data live below it
    # From: Issue #1683 | PR #1858
    print_step "Data directory"

    STATE_ROOT_DEFAULT=$(install_state_root "${INSTALL_DIR}" "${ENV_FILE}") \
        || die "Cannot read the default state root from ${INSTALL_DIR} (exit $?)."
    printf "  LanCache-NG itself stays in %s.\n" "${INSTALL_DIR}"
    printf "  Here you choose where its data goes: cache, DNS, DHCP, NTP.\n"
    ask "Data folder (not the install folder)" "${STATE_ROOT_DEFAULT}"
    LANCACHE_STATE_DIR="$(realpath -m "${REPLY}")" || exit $?

    # What: creates the data folder; list-prompts does not
    # Why: the next steps place their defaults below it
    # From: Issue #1683 | PR #1912
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
        mkdir -p "${LANCACHE_STATE_DIR}" || die "Failed to create ${LANCACHE_STATE_DIR} (exit $?)."
    fi

    # What: cache directory, size and RAM buffer
    # Why: nginx needs size and keys_zone before it starts
    # From: Issue #1683 | PR #1858
    print_step "Cache configuration"

    CACHE_DIR=""
    cache_default=$(prod_state_dir_for_key CACHE_DIR "" "${LANCACHE_STATE_DIR}") || exit $?
    ask_checked CACHE_DIR "Cache directory (absolute path)" "${cache_default}" is_absolute_path "Not an absolute path"

    cache_max_gb_default=$(prod_env_default CACHE_MAX_GB) || exit $?
    default_cache_gb=$(cache_size_gb_from_env "${cache_max_gb_default}") \
        || die "The CACHE_MAX_GB default is not a GiB number."
    cache_gb=""
    ask_checked cache_gb "Cache size in GiB" "${default_cache_gb}" is_positive_integer "Not a positive number"
    # What: leading zeros leave before the value is stored
    # Why: 08 means 8; no reader may take it as octal
    # From: Issue #1683 | PR #2017
    cache_gb=$((10#${cache_gb}))

    default_cache_mem_mb=$(prod_env_default CACHE_MEM_MB) || exit $?
    printf "  RAM for the list of cached files (nginx keys_zone). It is no\n"
    printf "  file cache: 1 MB holds about 8000 entries. Linux keeps hot\n"
    printf "  files in free RAM by itself.\n"
    CACHE_MEM_MB=""
    ask_checked CACHE_MEM_MB "RAM for the cache index in MB" "${default_cache_mem_mb}" is_positive_integer "Not a positive number"
    CACHE_MEM_MB=$((10#${CACHE_MEM_MB}))

    # What: scheduled updates by a host service
    # Why: Watchtower cannot verify health or roll back
    # From: Issue #1683 | PR #1858
    print_step "Scheduled automatic updates"

    printf "  A host service can periodically run this project's own update logic:\n"
    printf "  it only proceeds if the release channel actually moved to a new\n"
    printf "  immutable image set, updates the Admin UI first and verifies it is\n"
    printf "  healthy, then the other services, and rolls back to the pre-update\n"
    printf "  backup automatically if a health check fails.\n"
    auto_update_yn=$(yn_default AUTO_UPDATE_ENABLED) || exit $?
    auto_update_word=$(yn_word "${auto_update_yn}") || exit $?
    printf "  Default: %s. Update manually any time with: ./setup.sh update\n\n" \
        "${auto_update_word}"

    auto_update_text=$(prod_env_default AUTO_UPDATE_TIMER_CALENDAR) || exit $?
    auto_update_text="enabled (ordered, health-gated, ${auto_update_text})"
    AUTO_UPDATE_ENABLED=0
    confirm_flag AUTO_UPDATE_ENABLED "Enable scheduled automatic updates?" "${auto_update_yn}"
    if [[ "${AUTO_UPDATE_ENABLED}" = 1 ]]; then
        print_ok "Scheduled automatic updates ${auto_update_text}"
    else
        print_warn "Scheduled automatic updates disabled — manual updates with: ./setup.sh update"
    fi

    # What: the LAN domain of all local names
    # Why: clients reach each local name under this domain
    # From: Issue #1683 | PR #1980
    print_step "LAN domain"
    default_dhcp_domain=$(prod_env_default DHCP_DOMAIN) || exit $?
    DHCP_DOMAIN="${default_dhcp_domain}"
    printf "  Every local name ends in this domain. With %s\n" "${DHCP_DOMAIN}"
    printf "  a printer is printer.%s; with lan printer.lan.\n\n" "${DHCP_DOMAIN}"
    ask_checked DHCP_DOMAIN "LAN domain" "${DHCP_DOMAIN}" is_lan_domain "Invalid LAN domain" 0 dns_name_normalized
    print_ok "LAN domain: ${DHCP_DOMAIN}"
    # What: optional extra LAN domains, each its own zone
    # Why: DHCP subnets may hand out another LAN domain
    # From: Issue #1683
    printf "  More LAN domains are optional, for example lab.lan for a\n"
    printf "  second subnet. Each one gets its own zone. Empty = none.\n\n"
    DNS_EXTRA_LAN_DOMAINS=$(prod_env_default DNS_EXTRA_LAN_DOMAINS) || exit $?
    extra_entries=()
    ask_list --optional extra_entries "Additional LAN domains (space or comma separated)" "${DNS_EXTRA_LAN_DOMAINS}" \
        "LAN domain" lan_domain_problem "${DHCP_DOMAIN}"
    DNS_EXTRA_LAN_DOMAINS=$(dns_names_joined "${extra_entries[@]}") || exit $?
    if [[ -n "${DNS_EXTRA_LAN_DOMAINS}" ]]; then
        print_ok "Additional LAN domains: ${DNS_EXTRA_LAN_DOMAINS}"
    else
        print_ok "No additional LAN domains"
    fi

    # What: DHCP mode and its addresses
    # Why: each mode needs its own set of keys
    # From: Issue #1683 | PR #1858
    print_step "DHCP mode"

    printf "  Kea (full mode): route and DNS options via Admin-UI\n"
    printf "  dnsmasq-proxy: experimental proxy-DHCP helper; it does not reliably replace DNS options from a normal router DHCP server\n"
    printf "  dnsmasq-relay: forward DHCP to an upstream server on another segment (relay only; injects nothing of its own)\n"
    printf "  off: keep router DHCP and do nothing in LanCache\n\n"

    default_dhcp_mode=$(prod_env_default DHCP_MODE) || exit $?
    # What: DHCP_MODE starts empty before it is asked
    # Why: ask_checked fills it by name; the init shows it
    # From: Issue #1683 | PR #2017
    DHCP_MODE=""
    dhcp_modes=$(prod_env_default DHCP_MODES) || exit $?
    ask_checked DHCP_MODE "DHCP mode (${dhcp_modes// /, })" "${default_dhcp_mode}" is_valid_dhcp_mode "Invalid DHCP mode" 0 dhcp_mode_normalized

    # What: DHCP defaults come from the SOT runtime.defaults
    # Why: AG-SEC-007; the SOT owns these values
    # From: Issue #1683 | PR #1912
    DHCP_SUBNET_DEFAULT=$(prod_env_default DHCP_SUBNET) || exit $?
    DHCP_GATEWAY_DEFAULT=$(prod_env_default DHCP_GATEWAY) || exit $?
    DHCP_RANGE_START_DEFAULT=$(prod_env_default DHCP_RANGE_START) || exit $?
    DHCP_RANGE_END_DEFAULT=$(prod_env_default DHCP_RANGE_END) || exit $?
    DHCP_SUBNET_START_DEFAULT=$(prod_env_default DHCP_SUBNET_START) || exit $?
    KEA_DATA_DIR=""
    DHCP_SUBNET=""
    DHCP_GATEWAY="${DHCP_GATEWAY_DEFAULT}"
    DHCP_RANGE_START=""
    DHCP_RANGE_END=""
    DHCP_SUBNET_START=""
    # What: both DHCP DNS values are empty unless set.
    # Why: dhcp::dns_addrs owns the rule for empty.
    # From: Issue #1683 | PR #1912
    DHCP_DNS_PRIMARY=""
    DHCP_DNS_SECONDARY=""
    UPSTREAM_DHCP_IP="${DHCP_GATEWAY}"
    # What: relay-mode local address, empty by default
    # Why: only dnsmasq-relay uses it
    # From: Issue #1683 | PR #1858
    DHCP_RELAY_LOCAL_ADDR=""
    # What: optional dnsmasq fields, empty unless opted in
    # Why: the operator opts in below, not by default
    # From: Issue #450 | PR #1912
    DHCP_PROXY_INTERFACE=""
    DHCP_PROXY_ROUTER=""
    DHCP_NTP_SERVERS=""
    DHCP_PROXY_DOMAIN=""
    DHCP_PROXY_BOOT_FILENAME=""
    DHCP_PROXY_BOOT_SERVER=""
    # What: PXE boot-pointer fields, asked or default
    # Why: .env is the one place an operator sets them
    # From: Issue #1683 | PR #1858
    DHCP_PROXY_PXE_BOOT_SERVER=""
    DHCP_PROXY_PXE_BOOT_FILENAME_BIOS=""
    DHCP_PROXY_PXE_BOOT_FILENAME_UEFI=""

    if [[ "${DHCP_MODE}" = "kea" ]]; then
        kea_default=$(prod_state_dir_for_key KEA_DATA_DIR "" "${LANCACHE_STATE_DIR}") || exit $?
        ask_checked KEA_DATA_DIR "Kea data directory (config + leases, absolute path)" "${kea_default}" is_absolute_path "Not an absolute path"

        ask_checked DHCP_SUBNET "DHCP subnet (CIDR)" "${DHCP_SUBNET_DEFAULT}" is_valid_cidr "Invalid CIDR"

        ask_checked DHCP_GATEWAY "Gateway" "${DHCP_GATEWAY_DEFAULT}" is_valid_ipv4 "Invalid IPv4 address"

        ask_checked DHCP_RANGE_START "IP pool start" "${DHCP_RANGE_START_DEFAULT}" is_valid_ipv4 "Invalid IPv4 address"

        ask_checked DHCP_RANGE_END "IP pool end" "${DHCP_RANGE_END_DEFAULT}" is_valid_ipv4 "Invalid IPv4 address"

        print_ok "DHCP enabled in Kea mode — Subnet: ${DHCP_SUBNET}, Pool: ${DHCP_RANGE_START}–${DHCP_RANGE_END}"
        print_warn "Before Kea is activated, setup will run a non-invasive DHCP discovery preflight."
        # What: the fence the dhcp container sets itself
        # Why: its entrypoint owns the rule
        # From: Issue #1683 | PR #1858
        print_ok "The dhcp container limits the Kea control API to loopback and Docker networks."
        printf "\n"
    elif [[ "${DHCP_MODE}" = "dnsmasq-proxy" ]]; then
        print_warn "dnsmasq-proxy uses dnsmasq proxy-DHCP."
        print_warn "It does not reliably replace DNS options from a normal router DHCP server."
        print_warn "Use Kea mode if LanCache must control normal client DNS settings."
        confirm "Continue with experimental dnsmasq-proxy mode?" "N" \
            || die "Cancelled dnsmasq-proxy mode. Re-run setup and choose kea or off."

        # What: blank: dnsmasq serves the LAN of IP_HTTP
        # Why: dnsmasq_conf::proxy_range owns blank
        # From: Issue #1683 | PR #2017
        ask_checked DHCP_SUBNET_START "DHCP subnet start for dnsmasq-proxy (blank = LAN of ${IP_HTTP})" "${DHCP_SUBNET_START_DEFAULT}" is_dnsmasq_subnet_start "Not a network address ending in .0" 1

        ask_checked DHCP_DNS_PRIMARY "Primary DNS option for proxy-DHCP/PXE clients (blank = HTTP IP)" "${DHCP_DNS_PRIMARY}" is_valid_ipv4 "Invalid IPv4 address" 1

        ask_checked DHCP_DNS_SECONDARY "Secondary DNS option for proxy-DHCP/PXE clients (blank = none)" "${DHCP_DNS_SECONDARY}" is_valid_ipv4 "Invalid IPv4 address" 1

        # What: optional relay/proxy options; all skippable
        # Why: a plain Enter still gives a working proxy
        # From: Issue #450
        boot_filename_error="Invalid boot filename (no whitespace, commas, or other .env-unsafe characters: ${ENV_UNSAFE_CHARS_TEXT})"
        print_warn "Optional: additional dnsmasq relay/proxy options (router, NTP, domain, PXE/TFTP boot, listen interface, custom options)."
        print_warn "These are delivered only to PXE/network-boot-aware clients via the supplemental ProxyDHCP exchange, never to ordinary DHCP clients -- see docs/README.md."
        if confirm "Configure additional dnsmasq relay/proxy options now?" "N"; then
            ask_checked DHCP_PROXY_INTERFACE "Listen interface (blank = listen on all interfaces)" "${DHCP_PROXY_INTERFACE}" is_valid_dhcp_proxy_interface "Invalid interface name" 1

            ask_checked DHCP_PROXY_ROUTER "Router/gateway option, PXE-scoped (blank = skip)" "${DHCP_PROXY_ROUTER}" is_valid_ipv4 "Invalid IPv4 address" 1

            ask_checked DHCP_NTP_SERVERS "NTP servers, PXE-scoped, comma-separated (blank = skip)" "${DHCP_NTP_SERVERS}" is_valid_dhcp_ntp_list "Invalid NTP servers list (must be comma-separated IPv4 addresses or host names)" 1

            ask_checked DHCP_PROXY_DOMAIN "Domain option, PXE-scoped (blank = skip)" "${DHCP_PROXY_DOMAIN}" is_valid_dns_name "Invalid domain name" 1

            ask_checked DHCP_PROXY_BOOT_FILENAME "PXE boot filename (blank = skip PXE boot info)" "${DHCP_PROXY_BOOT_FILENAME}" is_valid_dhcp_proxy_boot_filename "${boot_filename_error}" 1

            if [[ -n "${DHCP_PROXY_BOOT_FILENAME}" ]]; then
                ask_checked DHCP_PROXY_BOOT_SERVER "PXE boot server address (blank = this host's own address)" "${DHCP_PROXY_BOOT_SERVER}" is_valid_ipv4 "Invalid IPv4 address" 1
            else
                DHCP_PROXY_BOOT_SERVER=""
            fi

            print_ok "Additional dnsmasq relay/proxy options configured. More options can be added later on the Admin UI DHCP page."
        fi

        # What: PXE boot-pointer is its own opt-in gate
        # Why: without pxe-service dnsmasq never replies
        # From: Issue #1683 | PR #1858
        print_warn "Optional: PXE boot-pointer support. This makes dnsmasq start REPLYING to every PXE-tagged client on this segment, pointing them at an EXISTING external PXE/TFTP boot server -- lancache-ng does not host boot files itself. See docs/README.md."
        if confirm "Configure PXE boot-pointer support now?" "N"; then
            ask_checked DHCP_PROXY_PXE_BOOT_SERVER "External PXE/TFTP boot server address (blank = skip PXE boot-pointer support)" "${DHCP_PROXY_PXE_BOOT_SERVER}" is_valid_ipv4 "Invalid IPv4 address" 1

            if [[ -n "${DHCP_PROXY_PXE_BOOT_SERVER}" ]]; then
                ask_checked DHCP_PROXY_PXE_BOOT_FILENAME_BIOS "BIOS (legacy x86PC) boot filename (blank = skip BIOS clients)" "${DHCP_PROXY_PXE_BOOT_FILENAME_BIOS}" is_valid_dhcp_proxy_boot_filename "${boot_filename_error}" 1

                ask_checked DHCP_PROXY_PXE_BOOT_FILENAME_UEFI "UEFI (x86-64/ARM64) boot filename (blank = skip UEFI clients)" "${DHCP_PROXY_PXE_BOOT_FILENAME_UEFI}" is_valid_dhcp_proxy_boot_filename "${boot_filename_error}" 1

                require_complete_pxe_boot_pointer "${DHCP_PROXY_PXE_BOOT_SERVER}" "${DHCP_PROXY_PXE_BOOT_FILENAME_BIOS}" \
                    "${DHCP_PROXY_PXE_BOOT_FILENAME_UEFI}" "in your answers" "no .env was written; run setup.sh install again."
                print_ok "PXE boot-pointer support configured (external boot server: ${DHCP_PROXY_PXE_BOOT_SERVER})."
            fi
        fi

        print_ok "DHCP proxy mode enabled — subnet start: ${DHCP_SUBNET_START:-LAN of ${IP_HTTP}}"
    elif [[ "${DHCP_MODE}" = "dnsmasq-relay" ]]; then
        # What: relay mode needs only local and upstream IPs
        # Why: a relay injects no subnet, DNS or PXE options
        # From: Issue #1683 | PR #1858
        print_warn "dnsmasq-relay forwards every client's DHCP request to an upstream DHCP server on another segment."
        print_warn "The upstream server owns the whole lease and every option; LanCache injects nothing of its own here."

        # What: blank = empty key: the relay uses IP_HTTP
        # Why: dnsmasq_conf::render owns the blank case
        # From: Issue #1683 | PR #2017
        ask_checked DHCP_RELAY_LOCAL_ADDR "This relay's own IP on the client-facing network (giaddr, blank = ${IP_HTTP})" "" is_valid_ipv4 "Invalid IPv4 address" 1

        ask_checked UPSTREAM_DHCP_IP "Upstream DHCP server IP" "${DHCP_GATEWAY}" is_valid_ipv4 "Invalid IPv4 address"

        print_ok "DHCP relay mode enabled — relaying ${DHCP_RELAY_LOCAL_ADDR:-${IP_HTTP}} -> upstream ${UPSTREAM_DHCP_IP}"
    else
        print_ok "DHCP skipped — existing router DHCP remains active"
    fi

    # What: local private PTR zones, SOT default off
    # Why: kea DDNS writes PTR records into these zones
    # From: Issue #1918 | PR #1858
    print_step "Reverse lookups (PTR)"
    install_reverse_zones=$(sot_flag DNS_LOCAL_REVERSE_ZONES) || exit $?
    prompt_dns_local_reverse_zones "${install_reverse_zones}" "${DHCP_MODE}"

    # What: optional external DNS server for unknown names
    # Why: a router may answer the names of LAN devices
    # From: Issue #1918 | PR #1858
    print_step "External DNS server (optional)"
    install_lan_zones=()
    list_items_into install_lan_zones "${DHCP_DOMAIN} ${DNS_EXTRA_LAN_DOMAINS}"
    # What: reverse zones answered here are local too
    # Why: a zone of this stack is never forwarded
    # From: Issue #1683 | PR #2020
    install_reverse_names=""
    [[ "${DNS_LOCAL_REVERSE_ZONES}" != 1 ]] || install_reverse_names=$(prod_env_default DNS_PRIVATE_REVERSE_ZONES) || exit $?
    prompt_dns_upstream "" "" "" "${IP_HTTP},${IP_HTTPS}" "${install_lan_zones[*]}" "${install_reverse_names}" || exit $?
    if [[ -n "${DNS_UPSTREAM_SERVERS}" ]]; then
        print_ok "External DNS: ${DNS_UPSTREAM_SERVERS}"
    else
        print_ok "No external DNS server; LanCache-NG resolves names itself"
    fi

    # What: asks for the NTP start value
    # Why: the watchdog runs chronyd in its container
    # From: Issue #1683 | PR #1912
    print_step "LanCache-NG-NTP"

    printf "  A small, self-contained NTP server, disciplined against public NTP\n"
    ntp_yn=$(yn_default NTP_ENABLED) || exit $?
    ntp_port=$(prod_env_default NTP_PORT) || exit $?
    printf "  servers, that serves time to LAN clients on UDP/%s. Enable/disable and\n" "${ntp_port}"
    printf "  upstream server list are then configured from the Admin UI.\n"
    ntp_default_word=$(yn_word "${ntp_yn}") || exit $?
    printf "  Default: %s.\n\n" "${ntp_default_word}"

    NTP_ENABLED=0
    confirm_flag NTP_ENABLED "Enable LanCache-NG-NTP?" "${ntp_yn}"
    NTP_DATA_DIR=$(prod_state_dir_for_key NTP_DATA_DIR "" "${LANCACHE_STATE_DIR}") || exit $?
    if [[ "${NTP_ENABLED}" = "1" ]]; then
        print_ok "LanCache-NG-NTP enabled — configure upstream servers from the Admin UI setup page"
    else
        print_ok "LanCache-NG-NTP skipped — can be enabled later from the Admin UI"
    fi

    # What: Admin UI login and bind address
    # Why: the Admin UI controls the whole stack
    # From: Issue #1683 | PR #1858
    print_step "Admin-UI access control"

    printf "  Admin-UI runs on %s — reachable from your LAN by default.\n" "${IP_HTTP}"
    printf "  Password protection is optional, but recommended on shared or untrusted networks.\n"
    UI_LOOPBACK_HINT=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
    printf "  To restrict the UI to this host later, set UI_BIND_IP=%s in .env.\n\n" "${UI_LOOPBACK_HINT}"

    UI_AUTH_USER=""
    UI_AUTH_PASSWORD=""
    UI_AUTH_PASSWORD_HASH=""
    ALLOW_INSECURE_UI=""
    # What: ask until protection or open access is set
    # Why: a "no" to both must not end the install
    # From: Issue #1683 | PR #1980
    while true; do
    if confirm "Protect Admin-UI with password?" "N"; then
        # What: open access is switched off with the choice
        # Why: the hash comes after the pull; a run may stop
        # From: Issue #1683 | PR #2017
        ALLOW_INSECURE_UI=false
        ui_user_default=$(prod_env_default SETUP_UI_USER_DEFAULT) || exit $?
        ask "Username" "${ui_user_default}"
        UI_AUTH_USER="${REPLY}"

        # What: reads the stored user before the compare
        # Why: a read error must not rotate the password
        # From: Issue #1683 | PR #1858
        existing_ui_user=""
        if has_settings_file "${INSTALL_DIR}"; then
            existing_ui_user=$(get_env_var UI_AUTH_USER "${ENV_FILE}") || exit $?
        fi
        if has_settings_file "${INSTALL_DIR}" \
            && [[ "${existing_ui_user}" = "${UI_AUTH_USER}" ]] \
            && env_key_has_usable_secret UI_AUTH_PASSWORD_HASH "${ENV_FILE}"; then
            UI_AUTH_PASSWORD_HASH=$(get_env_var UI_AUTH_PASSWORD_HASH "${ENV_FILE}") || exit $?
            print_ok "Existing Admin-UI password preserved"
        elif has_settings_file "${INSTALL_DIR}" \
            && [[ "${existing_ui_user}" = "${UI_AUTH_USER}" ]] \
            && env_key_has_usable_secret UI_AUTH_PASSWORD "${ENV_FILE}"; then
            UI_AUTH_PASSWORD=$(get_env_var UI_AUTH_PASSWORD "${ENV_FILE}") || exit $?
            print_ok "Existing Admin-UI password preserved; it is stored as a hash after the image pull"
        elif [[ "${WIZARD_INTROSPECT_MODE}" = "1" ]]; then
            # What: introspection mode prints no real secret
            # Why: repeat runs must stay deterministic
            # From: Issue #1683 | PR #1858
            UI_AUTH_PASSWORD=""
            print_ok "Admin-UI password would be generated (skipped: introspection mode)"
        else
            UI_AUTH_PASSWORD=$(generate_managed_secret UI_AUTH_PASSWORD ui) || exit $?
            print_new_ui_password "${UI_AUTH_USER}" "${UI_AUTH_PASSWORD}" "${ENV_FILE}"
        fi
        break
    else
        insecure_yn=$(yn_default ALLOW_INSECURE_UI) || exit $?
        if confirm "Allow Admin-UI without authentication?" "${insecure_yn}"; then
            ALLOW_INSECURE_UI=true
            print_warn "No password protection — Admin-UI will be reachable on ${IP_HTTP}"
            print_warn "This is explicitly allowed by ALLOW_INSECURE_UI=true"
            break
        fi
        print_warn "The Admin-UI then needs a password; the question comes again."
    fi
    done

    # What: IPs missing here are offered after all answers
    # Why: no host change before every question is answered
    # From: Issue #1683 | PR #2017
    [[ "${WIZARD_INTROSPECT_MODE}" = 1 ]] || hold_operation_lock install || exit $?
    ensure_host_ipv4 "${IP_HTTP} ${detected_ip}" "${IP_HTTP}" "${IP_HTTPS}"

    # What: writes .env in one atomic step
    # Why: a half-written .env must never exist
    # From: Issue #1683 | PR #1858
    print_step "Writing .env"

    # What: from here on, the real install mutations run
    # Why: introspection mode must leave the host untouched
    # From: Issue #1683 | PR #1858
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then

    # What: lock and convergence pause, before any file
    # Why: a tick in between ran a half-done install
    # From: Issue #1683 | PR #2017
    begin_stack_change install settings_exit

    # What: an old .env.local is renamed or moved away
    # Why: the answers of this install must be what runs
    # From: Issue #1683 | PR #2017
    ENV_FILE=$(writable_env_file "${INSTALL_DIR}") || exit $?
    # What: a copy of the settings this install replaces
    # Why: the way back; it has keys of the Admin UI
    # From: Issue #1683 | PR #2017
    if [[ -f "${ENV_FILE}" ]]; then
        env_copy=$(kept_copy_name "${ENV_FILE}" install) || exit $?
        begin_settings_change "${ENV_FILE}" "${env_copy}"
        print_ok "Previous settings kept in ${env_copy}"
    fi
    if [[ -f "${ENV_FILE}.local" ]]; then
        install_override=""
        move_aside_into install_override "${ENV_FILE}.local" install
        SETTINGS_OVERRIDE_COPY="${install_override}"
        print_warn "Moved the override ${ENV_FILE}.local to ${install_override}; this install writes ${ENV_FILE} alone."
    fi

    # What: resolves registry, prefix, channel, tag and pins
    # Why: the image keys are fixed before .env is written
    # From: Issue #1683 | PR #1858
    LANCACHE_IMAGE_REGISTRY=$(resolve_lancache_image_registry "${ENV_FILE}") || exit $?
    LANCACHE_IMAGE_PREFIX=$(resolve_lancache_image_prefix "${ENV_FILE}") || exit $?
    LANCACHE_IMAGE_CHANNEL=$(resolve_lancache_image_channel "${ENV_FILE}") || exit $?
    # What: the pins start empty; the call fills them
    # Why: shellcheck sees no assignment through a nameref
    # From: Issue #1683
    LANCACHE_IMAGE_REFS=""
    lancache_expected_image_pins LANCACHE_IMAGE_TAG LANCACHE_IMAGE_REFS "${ENV_FILE}"

    # What: verifies the tag publishes this platform
    # Why: a platform failure must stop before state writes
    # From: Issue #1683 | PR #1858
    assert_resolved_image_tag_platform_supported "${LANCACHE_IMAGE_REGISTRY}" "${LANCACHE_IMAGE_PREFIX}" "${LANCACHE_IMAGE_TAG}"

    # What: every SOT secret: kept or generated
    # Why: the SOT lists the keys and how each is made
    # From: Issue #1683 | PR #1912
    secret_rows=$(managed_secret_rows stack) || exit $?
    while read -r secret_key _; do
        secret_value=$(get_or_generate_secret "${secret_key}" "${ENV_FILE}" stack) || exit $?
        local "${secret_key}"
        printf -v "${secret_key}" '%s' "${secret_value}" || exit $?
    done <<< "${secret_rows}"
    # What: an empty TTL means the SOT default
    # Why: .env never repeats a runtime.defaults value
    # From: Issue #1683 | PR #1912
    UI_SESSION_TTL_SECONDS=$(stored_ui_session_ttl "${ENV_FILE}") || exit $?
    CACHE_DIR_LINE=$(env_deviation_line CACHE_DIR "${CACHE_DIR}" "${cache_default}") || exit $?
    KEA_DATA_DIR_LINE=""
    [[ -z "${KEA_DATA_DIR}" ]] || KEA_DATA_DIR_LINE=$(env_deviation_line KEA_DATA_DIR "${KEA_DATA_DIR}" "${kea_default}") || exit $?
    CACHE_MEM_MB_LINE=$(env_deviation_line CACHE_MEM_MB "${CACHE_MEM_MB}" "${default_cache_mem_mb}") || exit $?
    CACHE_MAX_GB_LINE=$(env_deviation_line CACHE_MAX_GB "${cache_gb}" "${default_cache_gb}") || exit $?
    DHCP_MODE_LINE=$(env_deviation_line DHCP_MODE "${DHCP_MODE}" "${default_dhcp_mode}") || exit $?
    DHCP_DOMAIN_LINE=$(env_deviation_line DHCP_DOMAIN "${DHCP_DOMAIN}" "${default_dhcp_domain}") || exit $?
    DNS_LOCAL_REVERSE_ZONES_LINE=$(env_deviation_line DNS_LOCAL_REVERSE_ZONES "${DNS_LOCAL_REVERSE_ZONES}" "${install_reverse_zones}") || exit $?
    default_ntp=$(sot_flag NTP_ENABLED) || exit $?
    NTP_ENABLED_LINE=$(env_deviation_line NTP_ENABLED "${NTP_ENABLED}" "${default_ntp}") || exit $?

    # What: checks every value, then writes .env in one move
    # Why: a bad value must stop before the file exists
    # From: Issue #1683 | PR #2017
    validate_initial_env
    with_env_lock "${ENV_FILE}" write_file_atomically "${ENV_FILE}" -- render_initial_env \
        || die "Failed to write ${ENV_FILE} (exit $?)."
    print_ok ".env written: ${ENV_FILE}"
    write_lancache_image_refs "${ENV_FILE}" "${LANCACHE_IMAGE_REFS}" || exit $?
    set_compose_profiles "${INSTALL_DIR}" "${ENV_FILE}" "" || exit $?

    # What: creates the state directories
    # Why: compose bind mounts need existing directories
    # From: Issue #1683 | PR #1858
    print_step "Creating directories"
    mkdir -p "${CACHE_DIR}" || die "Failed to create ${CACHE_DIR} (exit $?)."
    print_ok "Cache:          ${CACHE_DIR}"
    if [[ -n "${KEA_DATA_DIR}" ]]; then
        mkdir -p "${KEA_DATA_DIR}" || die "Failed to create ${KEA_DATA_DIR} (exit $?)."
        print_ok "Kea data:       ${KEA_DATA_DIR}"
    fi
    if [[ "${NTP_ENABLED}" = "1" && -n "${NTP_DATA_DIR}" ]]; then
        mkdir -p "${NTP_DATA_DIR}" || die "Failed to create ${NTP_DATA_DIR} (exit $?)."
        print_ok "NTP data:       ${NTP_DATA_DIR}"
    fi
    # What: pre-creates syslog log root as the runtime uid
    # Why: Docker would create it root-owned, unwritable
    # From: Issue #1683 | PR #1912
    syslog_ng_log_dir=$(prod_state_dir_for_key SYSLOG_NG_LOG_DIR "${ENV_FILE}" "${LANCACHE_STATE_DIR}") || exit $?
    mkdir -p "${syslog_ng_log_dir}" || die "Failed to create ${syslog_ng_log_dir} (exit $?)."
    runtime_id=$(lancache_sot_value gid runtime) || exit $?
    if chown_err=$(chown "${runtime_id}:${runtime_id}" "${syslog_ng_log_dir}" 2>&1); then
        print_ok "Syslog-ng log root: ${syslog_ng_log_dir} (owned by uid ${runtime_id})"
    else
        # What: a failed chown is only a warning
        # Why: the container detector catches write loss
        # From: Issue #1683 | PR #1858
        print_warn "Could not chown ${syslog_ng_log_dir} to uid ${runtime_id} (${chown_err}) -- the services container may not be able to write logs there. See docs/architecture-ng.md's syslog-ng section, or chown it manually before starting the stack."
    fi

    # What: boot start, convergence, daily update
    # Why: units are enabled only after a good start
    # From: Issue #1683 | PR #1858
    print_step "Installing host services"

    # What: writes the host units; notes if a manager exists
    # Why: without systemd or OpenRC the start stays manual
    # From: Issue #1683 | PR #1983
    write_lancache_host_services "${INSTALL_DIR}"
    [[ "${HOST_SERVICES_AVAILABLE}" != "1" ]] \
        || print_ok "Host services installed; they are enabled after a healthy start, or at the end if you do not start now"

    # What: ends the block opened before "Writing .env"
    # Why: its lines are not indented; this names the pair
    # From: Issue #1683 | PR #1858
    fi

    # What: shows the answers, asks to start
    # Why: nothing starts without the operator yes
    # From: Issue #1683 | PR #1858
    printf "\n"
    frame_line=$(rule_line 46 ─) || exit $?
    printf '%s┌%s┐%s\n' "${BOLD}" "${frame_line}" "${RESET}"
    printf '%s│              Configuration                   │%s\n' "${BOLD}" "${RESET}"
    printf '%s├%s┤%s\n' "${BOLD}" "${frame_line}" "${RESET}"
    printf "  %-26s %s\n"    "HTTP IP:"                  "${IP_HTTP}"
    if [[ "${HTTPS_ENABLED}" = "1" ]]; then
        printf "  %-26s %s\n" "HTTPS IP:"                "${IP_HTTPS}"
    else
        printf "  %-26s %s\n" "HTTPS mode:"                "disabled"
    fi
    printf "  %-26s %s\n"    "Stack directory:"         "${INSTALL_DIR}"
    printf "  %-26s %s\n"    "Data directory:"          "${LANCACHE_STATE_DIR}"
    printf "  %-26s %s\n"    "Cache:"                   "${CACHE_DIR}"
    printf "  %-26s %s GiB\n" "Cache size:"              "${cache_gb}"
    printf "  %-26s %s MB\n"  "Cache RAM:"               "${CACHE_MEM_MB}"
    printf "  %-26s %s\n"    "DHCP mode:"               "${DHCP_MODE}"
    if [[ "${DHCP_MODE}" = "kea" ]]; then
        printf "  %-26s %s\n" "DHCP server:"             "${DHCP_SUBNET} (Pool: ${DHCP_RANGE_START}–${DHCP_RANGE_END})"
    else
        printf "  %-26s %s\n" "DHCP server:"             "disabled"
    fi
    if [[ "${DHCP_MODE}" = "dnsmasq-proxy" ]]; then
        printf "  %-26s %s\n" "DHCP proxy subnet start:" "${DHCP_SUBNET_START:-LAN of ${IP_HTTP}}"
        [[ -n "${DHCP_PROXY_INTERFACE}" ]] && printf "  %-26s %s\n" "  Listen interface:" "${DHCP_PROXY_INTERFACE}"
        [[ -n "${DHCP_PROXY_ROUTER}" ]] && printf "  %-26s %s\n" "  Router option (PXE-scoped):" "${DHCP_PROXY_ROUTER}"
        [[ -n "${DHCP_NTP_SERVERS}" ]] && printf "  %-26s %s\n" "  NTP option (PXE-scoped):" "${DHCP_NTP_SERVERS}"
        [[ -n "${DHCP_PROXY_DOMAIN}" ]] && printf "  %-26s %s\n" "  Domain option (PXE-scoped):" "${DHCP_PROXY_DOMAIN}"
        [[ -n "${DHCP_PROXY_BOOT_FILENAME}" ]] && printf "  %-26s %s\n" "  PXE boot filename:" "${DHCP_PROXY_BOOT_FILENAME}"
        # What: summary shows operator-set values when set
        # Why: an unshown value looks unconfigured
        # From: Issue #1683 | PR #1858
        [[ -n "${DHCP_PROXY_BOOT_SERVER}" ]] && printf "  %-26s %s\n" "  PXE boot server:" "${DHCP_PROXY_BOOT_SERVER}"
        [[ -n "${DHCP_PROXY_PXE_BOOT_SERVER}" ]] && printf "  %-26s %s\n" "  PXE boot-pointer server:" "${DHCP_PROXY_PXE_BOOT_SERVER}"
        [[ -n "${DHCP_PROXY_PXE_BOOT_FILENAME_BIOS}" ]] && printf "  %-26s %s\n" "  PXE boot-pointer (BIOS):" "${DHCP_PROXY_PXE_BOOT_FILENAME_BIOS}"
        [[ -n "${DHCP_PROXY_PXE_BOOT_FILENAME_UEFI}" ]] && printf "  %-26s %s\n" "  PXE boot-pointer (UEFI):" "${DHCP_PROXY_PXE_BOOT_FILENAME_UEFI}"
    fi
    if [[ "${NTP_ENABLED}" = "1" ]]; then
        printf "  %-26s %s\n" "LanCache-NG-NTP:" "enabled (configure upstream servers from the Admin UI)"
    else
        printf "  %-26s %s\n" "LanCache-NG-NTP:" "disabled"
    fi
    printf "  %-26s %s\n" "Central logging:" "on for every service; switch each in the Admin UI (Logs)"
    if [[ "${AUTO_UPDATE_ENABLED}" = "1" ]]; then
        printf "  %-26s %s\n" "Scheduled updates:"        "${auto_update_text}"
    else
        printf "  %-26s %s\n" "Scheduled updates:"        "disabled — manual: ./setup.sh update"
    fi
    if [[ -n "${DNS_UPSTREAM_SERVERS}" ]]; then
        printf "  %-26s %s\n" "External DNS:" \
            "${DNS_UPSTREAM_SERVERS} (domains: ${DNS_UPSTREAM_ZONES:-all}; no DNSSEC: ${DNS_UPSTREAM_UNSIGNED_ZONES:-none})"
    else
        printf "  %-26s %s\n" "External DNS:" "none — LanCache-NG resolves names itself"
    fi
    if [[ -n "${UI_AUTH_USER}" ]]; then
        printf "  %-26s %s\n" "Admin-UI auth:"           "enabled (user: ${UI_AUTH_USER})"
    else
        printf "  %-26s %s\n" "Admin-UI auth:"           "disabled (explicitly allowed)"
    fi
    printf '%s└%s┘%s\n\n' "${BOLD}" "${frame_line}" "${RESET}"

    # What: "Start now?" asks like every yes/no question
    # Why: y, yes, n and no count; a typo asks again
    # From: Issue #1683 | PR #2017
    start_now=1
    confirm "Start now?" "Y" || start_now=0
    # What: skips the real start in introspection mode
    # Why: list-prompts must not change the host
    # From: Issue #1683 | PR #1858
    [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]] \
        || { HOST_SERVICES_AVAILABLE=0 start_stack_later "${INSTALL_DIR}" 0; exit 0; }

    # What: pulls images before enabling any unit
    # Why: failed first installs stay reversible
    # From: Issue #1683 | PR #1858
    if install_dir_is prod "${INSTALL_DIR}"; then
        suffix_repo_root=$(deploy_prod_repo_root "${INSTALL_DIR}") || exit $?
        ensure_public_suffix_list "${suffix_repo_root}" || exit $?
    fi
    cd "${INSTALL_DIR}" || exit $?
    pull_stack_images "${INSTALL_DIR}" "${ENV_FILE}" "then rerun setup.sh."

    # What: hashes the chosen Admin UI password
    # Why: the plaintext never reaches .env
    # From: Issue #1683 | PR #1912
    if [[ -n "${UI_AUTH_PASSWORD}" ]]; then
        set_ui_password_hash "${ENV_FILE}" "${UI_AUTH_PASSWORD}" || exit $?
    fi

    # What: probes the LAN for a DHCP server before Kea runs
    # Why: two DHCP servers on one LAN break its clients
    # From: Issue #1683 | PR #2017
    run_kea_dhcp_activation_preflight "${ENV_FILE}"

    # What: old UI settings are marked done; the .env stands
    # Why: up to here an abort goes back to the old settings
    # From: Issue #1683 | PR #2017
    merge_retired_ui_settings "${INSTALL_DIR}" "${ENV_FILE}" retire || exit $?
    SETTINGS_COMPLETE=1

    # What: "Start now? n" stops here, units on for boot
    # Why: the stack must still start at the next boot
    # From: Issue #1683 | PR #2017
    print_step "Starting stack"
    if [[ "${start_now}" = 0 ]]; then
        start_stack_later "${INSTALL_DIR}" "${AUTO_UPDATE_ENABLED}"
        exit 0
    fi
    stack_up "${INSTALL_DIR}" "${ENV_FILE}" -d || die "Failed to start the stack in ${INSTALL_DIR} (exit $?)."
    print_ok "Stack started"

    install_healthy=1
    started_stack_health_gate "${INSTALL_DIR}" "${ENV_FILE}" || install_healthy=0

    # What: a chosen external DNS server is checked live
    # Why: the prompt promised: rolled back if still dead
    # From: Issue #1918 | PR #2017
    if [[ "${install_healthy}" = 1 && -n "${DNS_UPSTREAM_SERVERS}" ]]; then
        print_step "Checking the external DNS server"
        upstream_rc=0
        # What: the way back is "no external DNS server"
        # Why: install has no earlier setting to return to
        # From: Issue #1918 | PR #2017
        check_dns_upstream_or_restore "${INSTALL_DIR}" "${ENV_FILE}" "${DNS_UPSTREAM_KEYS[@]/%/=}" || upstream_rc=$?
        case "${upstream_rc}" in
            0) print_ok "External DNS server ${DNS_UPSTREAM_SERVERS} is in use" ;;
            1) print_warn "External DNS server ${DNS_UPSTREAM_SERVERS} did not work; LanCache-NG resolves names itself. Set it again with: ${SCRIPT_DIR}/setup.sh configure-upstream-dns" ;;
            *)
                print_error "External DNS server ${DNS_UPSTREAM_SERVERS} did not work, and switching it off failed; see: ${SCRIPT_DIR}/setup.sh debug"
                install_healthy=0
                ;;
        esac
    fi

    # What: boot start, drift repair and update after health
    # Why: they would start a broken stack over and over
    # From: Issue #1683 | PR #2017
    if [[ "${install_healthy}" = 1 && "${HOST_SERVICES_AVAILABLE}" = 1 ]]; then
        start_stack_units
        reconcile_auto_update_timer_state "${ENV_FILE}"
        if [[ "${AUTO_UPDATE_ENABLED}" = 1 ]]; then
            auto_unit_name=$(host_unit_name "${AUTO_UPDATE_TIMER_UNIT}") || exit $?
            print_ok "${auto_unit_name} enabled (scheduled automatic updates)"
        fi
    fi

    # What: Admin UI URL from the ui port mapping
    # Why: compose owns IP and port; it never aborts
    # From: Issue #1683 | PR #1858
    ui_url_rc=0
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    ui_port=$(prod_env_default UI_LISTEN_PORT) || exit $?
    ui_url=$(service_published_ips "${INSTALL_DIR}" "${ENV_FILE}" "${ui_svc}" tcp "${ui_port}") || ui_url_rc=$?
    if [[ -n "${ui_url}" ]]; then
        ui_url=$(host_port "${ui_url%%$'\n'*}" "${ui_port}") || exit $?
        ui_url="http://${ui_url}"
    fi
    if [[ "${ui_url_rc}" -ne 0 || -z "${ui_url}" ]]; then
        print_warn "Cannot derive the Admin-UI URL (exit ${ui_url_rc}); the stack runs, see the ui ports in ${INSTALL_DIR}/docker-compose.yml."
        ui_url="(see the ui ports in ${INSTALL_DIR}/docker-compose.yml)"
    fi
    if [[ "${install_healthy}" = 0 ]]; then
        print_result_banner '0;33' "LanCache-NG started, but not all containers are healthy"
    else
        print_result_banner '0;32' "LanCache-NG is running!"
    fi
    if [[ -n "${UI_AUTH_USER}" ]]; then
        printf '  %sAdmin-UI:%s    %s  (User: %s)\n' "${BOLD}" "${RESET}" "${ui_url}" "${UI_AUTH_USER}"
    else
        printf '  %sAdmin-UI:%s    %s\n' "${BOLD}" "${RESET}" "${ui_url}"
    fi
    printf "\n"
    if [[ "${HTTPS_ENABLED}" = "1" ]]; then
        printf '  %sCA certificate%s (available after first start):\n' "${BOLD}" "${RESET}"
        ca_state_dir=$(prod_state_dir_for_key CA_DIR "${ENV_FILE}") || exit $?
        ca_cert_name=$(prod_env_default CA_CERT_FILE) || exit $?
        printf "    %s/%s\n" "${ca_state_dir}" "${ca_cert_name}"
        printf "    → install on clients for HTTPS mode\n"
        printf '    → guide: %s/wiki\n' "${LANCACHE_REPO_URL}"
        printf "\n"
    fi
    print_heading "Configure DNS on clients"
    printf "    HTTP mode (no certificate): %s\n" "${IP_HTTP}"
    if [[ "${HTTPS_ENABLED}" = "1" ]]; then
        printf "    HTTPS mode (with certificate):   %s\n" "${IP_HTTPS}"
    fi
    printf "\n"
    print_heading "Commands"
    printf "    Status:  %s/setup.sh debug\n"  "${SCRIPT_DIR}"
    printf "    Update:  %s/setup.sh update\n" "${SCRIPT_DIR}"
    printf "\n"
    # What: show the token a secondary registers with
    # Why: the operator needs it to register a secondary
    # From: Issue #1683 | PR #1980
    printf '  %sSecondary DNS token:%s %s\n' "${BOLD}" "${RESET}" "${SECONDARY_REGISTRATION_TOKEN:-}"
    printf "    Also in the Admin-UI: DNS, Secondary DNS.\n"
    printf "\n"
    # What: an unhealthy start ends with an error
    # Why: a caller must not take it for a finished install
    # From: Issue #1683 | PR #2017
    [[ "${install_healthy}" = 1 ]] \
        || die_with_recovery_help "The stack was started, but it is not healthy; its host services were not enabled. Fix the cause, then run setup.sh install again." "${INSTALL_DIR}"
}

ansi_for_fd BOLD 1 1; ansi_for_fd RESET 1 0

# What: maps old command spellings to their names
# Why: docs/README.md still names --reconfigure
# From: Issue #1683 | PR #1912
setup_command="${1:-}"
case "${setup_command}" in
    --secondary) setup_command=secondary ;;
    --reconfigure|reconfigure) setup_command=update-ip ;;
    install-requirements-primary|install-requirements-secondary)
        setup_command=install-requirements ;;
    *) ;;
esac
# What: "<command> --help" asks print_command_help
# Why: help needs no root
# From: Issue #1683 | PR #1912
help_asked=0
[[ "${2:-}" != "--help" && "${2:-}" != "help" ]] || help_asked=1
if [[ "${setup_command}" = secondary ]]; then
    ! list_has -h "${@:2}" || help_asked=1
    ! list_has --help "${@:2}" || help_asked=1
fi
[[ "${help_asked}" = 1 ]] \
    && [[ ! "${setup_command}" =~ ^(compose|prepare-update|converge-reconcile|converge-tick|openrc-loop)$ ]] \
    || help_asked=0
# What: no command or help prints the help, changes nothing
# Why: only the explicit install command installs
# From: Issue #1683 | PR #1858
usage_asked=0
[[ ! "${setup_command}" =~ ^(|help|--help|-h)$ ]] || usage_asked=1
if [[ "${usage_asked}" = 1 && ! -f "${SCRIPT_DIR}/${LANCACHE_SOT}" ]]; then
    print_usage "LANCACHE_STATE_DIR in ${LANCACHE_SOT}" || exit $?
    exit 0
fi
[[ "${help_asked}" = 1 ]] || require_root_for_command "${setup_command}"
[[ "${usage_asked}" = 1 ]] || run_setup_of_ref "$@"
load_script_dir_sot
# What: DEFAULT_INSTALL_DIR is set before any command
# Why: the help and every command read it
# From: Issue #1683 | PR #1912
ensure_default_install_dir
if [[ "${usage_asked}" = 1 ]]; then
    print_usage || exit $?
    exit 0
fi
# What: a command without help text runs as without --help
# Why: its root check comes from here
# From: Issue #1683
if [[ "${help_asked}" = 1 ]]; then
    command_help=$(print_command_help "${setup_command}") || exit $?
    if [[ -n "${command_help}" ]]; then
        printf '%s\n' "${command_help}" || exit $?
        exit 0
    fi
    require_root_for_command "${setup_command}"
fi
# What: a frame for the whole run, before any command
# Why: a signal waits for the cleanup of a running command
# From: Issue #1683 | PR #2017
on_exit ""
# What: runs the subcommand named in the first argument
# Why: the install flow below runs only for install
# From: Issue #1683 | PR #1858
case "${setup_command}" in
    install)
        # What: "install <channel>" picks the channel
        # Why: one-liner needs no env var or prompt
        # From: Issue #1683
        if [[ -n "${2:-}" ]]; then
            channel_problem=$(is_offered_channel "$2") \
                || die "Not a channel${channel_problem:+: ${channel_problem}}"
            export LANCACHE_IMAGE_CHANNEL="$2"
        fi
        ;;
    list-prompts)
        # What: list-prompts records, then falls through
        # Why: the walk uses the real wizard branch logic
        # From: Issue #1683 | PR #1858
        WIZARD_INTROSPECT_MODE=1
        if [[ -n "${2:-}" ]]; then
            [[ -f "$2" ]] || die "Answers file not found: $2"
            # What: fd 9 is opened once for the answers file
            # Why: no nested re-exec can reuse fd 9
            # From: Issue #1683 | PR #1858
            exec 9<"$2" || exit $?
            WIZARD_INTROSPECT_ANSWERS_FD=9
        fi
        ;;
    install-requirements)
        cmd_install_requirements; exit 0 ;;
    update)
        [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]] || on_exit resumed_update_stopped
        cmd_update "${2:-}"; exit 0 ;;
    auto-update)
        cmd_auto_update "${2:-}"; exit 0 ;;
    prepare-update)
        # What: internal-only; not in the usage text
        # Why: the update of the running code calls it
        # From: Issue #1683 | PR #2017
        cmd_prepare_update "$2"; exit 0 ;;
    converge-reconcile)
        # What: internal-only; not in the usage text
        # Why: units written by older setup.sh still call it
        # From: Issue #1683 | PR #1858
        cmd_converge_reconcile "${2:-}"; exit 0 ;;
    converge-tick)
        # What: internal-only; not in the usage text
        # Why: the converge service and OpenRC loop call it
        # From: Issue #819
        cmd_converge_tick "${2:-}"; exit $? ;;
    openrc-loop)
        # What: internal-only; not in the usage text
        # Why: the OpenRC loop services call it
        # From: Issue #1683 | PR #1858
        shift; cmd_openrc_loop "$@"; exit 0 ;;
    compose)
        # What: docker compose for the stack; also for units
        # Why: compose always needs the stack's file list
        # From: Issue #1683 | PR #1858
        shift; cmd_compose "$@" || exit $?; exit 0 ;;
    debug)
        cmd_debug "${2:-}"; exit 0 ;;
    create-logs-for-issue)
        shift; cmd_create_logs_for_issue "$@" || exit $?; exit 0 ;;
    backup)
        shift; cmd_backup "$@" || exit $?; exit 0 ;;
    restore)
        shift; cmd_restore "$@" || exit $?; exit 0 ;;
    secondary)
        shift; cmd_secondary "$@"; exit 0 ;;
    update-ip)
        cmd_update_ip "${2:-}"; exit 0 ;;
    configure-upstream-dns)
        cmd_configure_upstream_dns "${2:-}"; exit 0 ;;
    reset-to-last-known-good-config)
        shift; cmd_reset_to_last_known_good_config "$@"; exit 0 ;;
    reset-sign-in)
        shift; cmd_reset_sign_in "$@"; exit 0 ;;
    *)           die "Unknown command: $1. Run './setup.sh --help' for available commands." ;;
esac

cmd_install "$@"
