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
# Why: conditions switch set -e off; || checks instead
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
SCRIPT_DIR=/dev/null SETUP_SH=setup.sh
if [[ -f "${BASH_SOURCE[0]:-}" ]]; then
    # What: a relative path starts with ./
    # Why: else cd searches CDPATH and prints what it finds
    # From: Issue #1683 | PR #2044
    SCRIPT_DIR="${BASH_SOURCE[0]}"
    [[ "${SCRIPT_DIR}" = /* ]] || SCRIPT_DIR="./${SCRIPT_DIR}"
    SCRIPT_DIR=$(cd -- "${SCRIPT_DIR%/*}/" && pwd) || exit $?
fi
# What: the units this script manages
# Why: start, stop, checks and messages must name one unit
# From: Issue #1683 | PR #1858
STACK_UNIT="lancache.service"
CONVERGE_SERVICE_UNIT="lancache-converge.service"
CONVERGE_TIMER_UNIT="lancache-converge.timer"
# What: the units every install enables and starts
# Why: enable, start and the start hint name one list
# From: Issue #1683 | PR #2044
STACK_UNITS=("${STACK_UNIT}" "${CONVERGE_TIMER_UNIT}")
AUTO_UPDATE_SERVICE_UNIT="lancache-auto-update.service"
AUTO_UPDATE_TIMER_UNIT="lancache-auto-update.timer"
DOCKER_UNIT="docker.service"
# What: one host-wide lock for runs that change the stack
# Why: two runs at once stop, write and start each other
# From: Issue #1683 | PR #2044
readonly RUN_LOCK=/run/lancache-ng
# What: ending of the file that flock holds for a file
# Why: the services lock the .env by the same name
# From: Issue #1683 | PR #2044
readonly LOCK_SUFFIX=.lock
# What: ending of the file whose values win over a .env
# Why: the services read the overrides by the same name
# From: Issue #1683 | PR #2044
readonly OVERRIDE_SUFFIX=.local
# What: folder of the volume archives inside a backup
# Why: backup, check and restore must name the same one
# From: Issue #1683 | PR #2044
readonly VOLUME_ARCHIVE_DIR=docker-volumes
# What: mark of OpenRC: the stack stopped along with Docker
# Why: the next tick starts it again, unlike a stop by hand
# From: Issue #1683 | PR #2017
readonly STACK_STOPPED_BY_DOCKER="${RUN_LOCK}/stopped-by-docker"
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
# From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2044
COMMAND_CHANGES_HOST=0
# What: the exit frame: its shell, handler, end flag, files
# Why: after a signal $? may be 0; the flag proves the end
# From: Issue #1683 | PR #2017
EXIT_FRAME_PID=""
EXIT_HANDLER=""
EXIT_COMPLETE=0
WORK_PATHS=()
# What: functions that print the reason before they exit
# Why: exit_frame names the place of every other exit
# From: Issue #1683 | PR #2044
readonly -a EXIT_REPORTED_BY=(die exit_on_signal die_with_recovery_help die_convergence_kept_paused)
# What: compose labels: the project, and the key of a volume
# Why: filters and restored volumes must use the same ones
# From: Issue #1683 | PR #2044
readonly COMPOSE_PROJECT_LABEL=com.docker.compose.project COMPOSE_VOLUME_LABEL=com.docker.compose.volume
# What: names stack_compose removes from compose's env
# Why: compose takes them from the env files, not the shell
# From: Issue #1683 | PR #2020
readonly -a STACK_COMPOSE_UNSET_NAMES=(LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX LANCACHE_IMAGE_CHANNEL
    LANCACHE_IMAGE_TAG)
# What: a change of settings: .env, copy to change, old one
# Why: each command changes and goes back the same way
# From: Issue #1683 | PR #2044
SETTINGS_FILE="" SETTINGS_NEW="" SETTINGS_BEFORE="" SETTINGS_OVERRIDE_COPY=""
# What: empty: none, done; new: on the copy; applied: live
# Why: the exit handler undoes only a change under way
# From: Issue #1683 | PR #2044
SETTINGS_STATE=""
# What: files the run added next to them
# Why: a failed run must not leave them behind
# From: Issue #1683 | PR #2017
SETTINGS_ADDED=()
# What: name and primary once the registration was sent
# Why: a failed run then says what the primary may list
# From: Issue #1683 | PR #2044
SECONDARY_ENTRY=""
# What: the commit prepare_code_move has tried
# Why: a push during the backup must not slip in untested
# From: Issue #1683 | PR #2017
_UPDATE_TESTED_COMMIT=""
# What: folder of a secondary's settings in the state root
# Why: a channel switch then swaps code, never settings
# From: Issue #1683 | PR #2017
SECONDARY_SETTINGS_NAME=secondary
# What: last env file read; [i] is one line; ROW: KEY=raw
# Why: subshells per key would make an update slow
# From: Issue #1683 | PR #2044
_ENV_P_TEXT=() _ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_LINE=() _ENV_P_ROW=()
_ENV_P_ERROR="" _ENV_P_PROC="" _ENV_P_VALUE=""
# What: the lines of one key, and the one that counts
# Why: the last line wins, as in compose
# From: Issue #1683 | PR #2044
_ENV_S_RAW=() _ENV_S_PICK=-1 _ENV_S_VALUE="" _ENV_S_ERROR=""
# What: first commit no remote holds; empty: none
# Why: such work must not be lost by a move or a cleanup
# From: Issue #1683 | PR #2044
UNPUSHED_COMMIT=""
# What: every program setup.sh runs; the text adds Docker
# Why: start step, result line and help share one list
# From: Issue #1683 | PR #2017
readonly -a STACK_TOOLS=(curl jq dig ip ss flock tar rsync realpath grep)
# What: programs to fetch code and to test a new address
# Why: a must for some commands, a wish for the others
# From: Issue #1683 | PR #2044
readonly -a CODE_TOOLS=(git arping)
REQUIREMENTS_TEXT="${STACK_TOOLS[*]} ${CODE_TOOLS[*]},
the programs for secrets and archives, and Docker with
the Compose v2 and Buildx plugins"
# What: name start of the image keys in compose and .env
# Why: the pins are read from both by the same name
# From: Issue #1683 | PR #2044
readonly IMAGE_REF_PREFIX=LANCACHE_IMAGE_REF_
# What: image label that holds the commit it was built from
# Why: read in the registry and from a container alike
# From: Issue #1683 | PR #2044
readonly IMAGE_COMMIT_LABEL=org.opencontainers.image.revision
# What: what stands before the commit in an image tag
# Why: the tag is built, cut and told apart by one word
# From: Issue #1683 | PR #2044
readonly COMMIT_TAG_PREFIX="sha-"
# What: the forms is_fixed_image_tag takes, in words
# Why: every message about a wrong tag names the same ones
# From: Issue #1683 | PR #2044
readonly FIXED_TAG_TEXT="${COMMIT_TAG_PREFIX}<40-hex commit SHA>, vX.Y.Z or vX.Y.Z-rc.N"
# What: what a channel besides the release one holds
# Why: warning, menu and hint say the same (AG-REL-009)
# From: Issue #1683 | PR #2044
readonly PRESTABLE_TEXT="pre-stable: tested daily builds of the next version; they can still break, so not for production"
# What: what a failed start with a health check means
# Why: its exit code does not tell the two cases apart
# From: Issue #1683 | PR #2044
readonly START_FAILED_TEXT="did not start completely or is not healthy"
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
# What: old settings per service: folder, operator's ending
# Why: the move of their values and git checks name one set
# From: Issue #1683 | PR #2044
readonly LEGACY_SETTINGS_DIR=config/prod LEGACY_LOCAL_SUFFIX=.local.env
# What: per-service health baseline, filled before update
# Why: gate fails only on healthy-to-unhealthy regressions
# From: Issue #1683 | PR #1858
declare -A _UPDATE_HEALTH_BASELINE=()
# What: services a change concerns; empty: the whole stack
# Why: a sign-in reset must not wait for a broken service
# From: Issue #1683 | PR #2044
_UPDATE_SERVICES=()
# What: where git keeps the branches of the origin
# Why: every lookup of an origin branch names one place
# From: Issue #1683 | PR #2044
readonly ORIGIN_BRANCHES=refs/remotes/origin
# What: name of the link to the running channel's code
# Why: every reader of the link takes it from here
# From: Issue #1683 | PR #2044
readonly CHANNEL_LINK_NAME=current
# What: names of the operator's compose override file
# Why: the first one found is loaded; a move takes both
# From: Issue #1683 | PR #2044
readonly -a COMPOSE_OVERRIDE_FILES=(docker-compose.override.yml docker-compose.override.yaml)
# What: the .env keys of the external DNS setting
# Why: change and way back name the same keys
# From: Issue #1683 | PR #2044
readonly -a DNS_UPSTREAM_KEYS=(DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES)
# What: stack files a channel switch carries along
# Why: switch and rollback must name the same files
# From: Issue #1683 | PR #1858
CHANNEL_STACK_FILES=(.env ".env${OVERRIDE_SUFFIX}" "${COMPOSE_OVERRIDE_FILES[@]}")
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

# What: why terminal_available found no terminal
# Why: the message about it must name the cause
# From: Issue #1683 | PR #2044
TERMINAL_PROBLEM=""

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

# What: plain globals hold the current update flow state
# Why: nested namerefs are fragile; no concurrent updates
# From: Issue #1683 | PR #1858
_UPDATE_ENV_FILE=""
_UPDATE_STACK_DIR=""
_UPDATE_ENV_RENAMED=0
_UPDATE_IMAGE_PINS=""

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
# What: seconds to wait for the lock of a .env
# Why: one read of the SOT serves every write
# From: Issue #1683 | PR #2017
_ENV_LOCK_WAIT=""
# What: folder and command that undo a stopped update
# Why: the exit path runs them after the function is gone
# From: Issue #1683 | PR #1983
_UPDATE_ROLLBACK_DIR="" _UPDATE_ROLLBACK=()
# What: code of the chosen channel: folder, old commit, ours
# Why: one function gets the code, another one activates it
# From: Issue #1683 | PR #2017
CHANNEL_CODE_DIR="" CHANNEL_CODE_OLD="" CHANNEL_CODE_BRANCH="" CHANNEL_CODE_IN_PLACE=0
# What: the state before older code runs an install
# Why: a stopped install must leave the host as it was
# From: Issue #1683 | PR #2044
OLDER_CODE_BRANCH="" OLDER_CODE_CURRENT="" OLDER_CODE_SETTINGS=""
# What: command of this run and what its command line asks
# Why: the lock and the messages name the command
# From: Issue #1683 | PR #1912
setup_command="" COMMAND_LINE=("$@")
# What: words and switches of the command line, checked
# Why: run_command reads them once for every command
# From: Issue #1683 | PR #2044
ARGS=()
declare -A OPT=()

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
    local colour="$1" mark="$2" on off text
    shift 2
    text="$*"
    ansi_for_fd on 1 "${colour}"
    ansi_for_fd off 1 0
    # What: a message names the .env, not its working copy
    # Why: the operator reads and edits only the .env
    # From: Issue #1683 | PR #2044
    [[ -z "${SETTINGS_NEW}" ]] || text="${text//"${SETTINGS_NEW}"/"${SETTINGS_FILE}"}"
    printf '  %s%s%s %s\n' "${on}" "${mark}" "${off}" "${text}"
}

# What: a step heading: a blank line, a bold arrow, text
# Why: a long run must show which step it is in
# From: Issue #1683 | PR #2044
print_step() {
    local bold on off
    ansi_for_fd bold 1 1
    ansi_for_fd on 1 '0;36'
    ansi_for_fd off 1 0
    printf '\n%s%s▶ %s%s\n' "${bold}" "${on}" "$*" "${off}"
}

# What: result lines: done, warning, error, skipped step
# Why: errors and skips leave stdout free for values
# From: Issue #1683 | PR #2044
print_ok()   { print_marked '0;32' ✓ "$*"; }
print_warn() { print_marked '0;33' ⚠ "$*"; }
print_error(){ print_marked '0;31' ✗ "$*" >&2; }
print_skip() { print_marked '0;33' ↷ "SKIP: $*" >&2; }

# What: prints the error and ends the run with status 1
# Why: a caller must not take a failed run for a good one
# From: Issue #1683 | PR #2044
die()        { print_error "$*"; exit 1; }

# What: prints a rule of $1 characters
# Why: tr works on bytes and cannot repeat such a character
# From: Issue #1683 | PR #2017
rule_line() {
    local rule
    printf -v rule '%*s' "$1" ''
    printf '%s\n' "${rule// /═}"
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

# What: title $1, then lines "name: value"; empty ones not
# Why: values must line up, however long the names are
# From: Issue #1683 | PR #2044
print_values() {
    local width=0 i
    local -a pairs=("${@:2}")
    for (( i = 0; i < ${#pairs[@]}; i += 2 )); do
        [[ -z "${pairs[i + 1]}" || "${#pairs[i]}" -le "${width}" ]] || width=${#pairs[i]}
    done
    [[ -z "$1" ]] || printf '  %s%s:%s\n' "${BOLD}" "$1" "${RESET}"
    for (( i = 0; i < ${#pairs[@]}; i += 2 )); do
        [[ -z "${pairs[i + 1]}" ]] || printf '    %-*s  %s\n' "$((width + 1))" "${pairs[i]}:" "${pairs[i + 1]}"
    done
    printf '\n'
}

# What: result text $2 in colour $1 between green rules
# Why: the result must stand out from the log above it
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

# What: the DNS IP of each mode, for the clients
# Why: install and update-ip end with the same answer
# From: Issue #1683 | PR #2044
print_client_dns() {
    print_values "Configure DNS on clients" "HTTP mode (no certificate)" "$1" "HTTPS mode (with certificate)" "$2"
}

# What: array $1 = items of $2 split at commas, blanks, LF
# Why: an unquoted split would expand * to file names
# From: Issue #1683 | PR #2017
list_items_into() {
    local -n _items_ref="$1"
    read -ra _items_ref <<< "${2//[,[:space:]]/ }" || exit $?
}

# What: the lines of text $2 as one line, joined by $1
# Why: a line feed would break a message or a .env line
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
# Why: a part of an item must not count as a match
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
# From: Issue #1683 | PR #2044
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
    TERMINAL_PROBLEM=$( { : < /dev/tty; } 2>&1 )
}

# What: no terminal for question $1 stops with an error
# Why: a failed tty read must not take the default
# From: Issue #1683 | PR #1858
require_terminal() {
    terminal_available \
        || die "setup.sh needs a terminal to ask '$1'; run it in an interactive shell (for SSH: ssh -t). ${TERMINAL_PROBLEM}"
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
    # From: Issue #1683 | PR #2021
    [[ "${read_rc}" -eq 0 || -n "${REPLY}" ]] \
        || die "No answer to '${prompt}': the input ended (Ctrl-D?). setup.sh stops here; run it again to go on."
    REPLY="${REPLY:-${default}}"
}

# What: judges value $3 by check $4: value to $1, why to $2
# Why: a question asks again where an update stops
# From: Issue #1683 | PR #2044
checked_value_into() {
    local -n _value_ref="$1" _why_ref="$2"
    local _raw="$3" _check="$4" _error="$5" _optional="${6:-0}" _form="${7:-}" _said _said_file _ok=0
    shift $(( $# < 7 ? $# : 7 ))
    # What: function $7 reshapes the value first
    # Why: the check must see the value that is stored
    # From: Issue #1683 | PR #2017
    [[ -z "${_form}" ]] || _raw=$("${_form}" "${_raw}") || exit $?
    _value_ref="${_raw}"
    [[ "${_optional}" != 1 || -n "${_raw}" ]] || return 0
    # What: a failed check may print its reason to stdout
    # Why: the error names it; the check runs in this shell
    # From: Issue #1683 | PR #2017
    work_path _said_file
    "${_check}" "${_raw}" "$@" > "${_said_file}" || _ok=1
    _said=$(<"${_said_file}") || exit $?
    rm -f -- "${_said_file}" || print_error "Failed to remove ${_said_file} (exit $?)."
    if [[ "${_ok}" = 0 ]] && ! env_value_is_safe "${_raw}"; then
        _ok=1 _said="'${_raw}' holds ${ENV_UNSAFE_CHARS_TEXT}"
    fi
    _why_ref="${_error}: ${_said:-${_raw:-(empty)}}"
    return "${_ok}"
}

# What: asks until the answer passes a check function
# Why: a typo must neither end the run nor be stored
# From: Issue #1683 | PR #1912
ask_checked() {
    local prompt="$2" default="$3" why=""
    ask "${prompt}" "${default}"
    # What: an optional value is asked again without default
    # Why: Enter must be able to skip it
    # From: Issue #1683 | PR #2044
    [[ "${6:-0}" != 1 ]] || default=""
    until checked_value_into "$1" why "${REPLY}" "${@:4}"; do
        print_error "${why}"
        ask "${prompt}" "${default}"
    done
}

# What: check, error, optional, form of key $3 into $1
# Why: wizard, update and update-ip judge a value alike
# From: Issue #1683 | PR #2044
setting_rule_into() {
    local -n _rule_ref="$1" _set="$2"
    local error="Invalid boot filename (no whitespace, commas, or other .env-unsafe characters: ${ENV_UNSAFE_CHARS_TEXT})" optional=1 max
    case "$3" in
        IP_HTTP | LISTEN_IP | DHCP_GATEWAY | UPSTREAM_DHCP_IP)
            _rule_ref=(is_valid_ipv4 "Invalid IPv4 address") ;;
        IP_HTTPS) _rule_ref=(is_other_ipv4 "Invalid IPv4 address" 0 "" "${_set[IP_HTTP]:-}") ;;
        LISTEN_IP_HTTPS) _rule_ref=(is_other_ipv4 "Invalid IPv4 address" 0 "" "${_set[LISTEN_IP]:-}") ;;
        PRIMARY_URL) _rule_ref=(is_http_url "Not an http(s) URL") ;;
        DNS_SECONDARY_NAME)
            error=$(secondary_name_rule) || exit $?
            _rule_ref=(is_secondary_name "Not a valid name (${error})")
            ;;
        DHCP_DNS_PRIMARY | DHCP_DNS_SECONDARY | DHCP_RELAY_LOCAL_ADDR | DHCP_PROXY_ROUTER | DHCP_PROXY_BOOT_SERVER)
            _rule_ref=(is_valid_ipv4 "Invalid IPv4 address" 1) ;;
        DHCP_SUBNET) _rule_ref=(is_valid_cidr "Invalid CIDR") ;;
        # What: the pool of Kea lies in its subnet
        # Why: Kea and the Admin UI refuse any other pool
        # From: Issue #1683 | PR #2044
        DHCP_RANGE_START)
            _rule_ref=(ipv4_in_cidr "Not an IPv4 address in ${_set[DHCP_SUBNET]:-}" 0 "" "${_set[DHCP_SUBNET]:-}") ;;
        DHCP_RANGE_END)
            _rule_ref=(is_pool_end "Not an IPv4 address in ${_set[DHCP_SUBNET]:-} from ${_set[DHCP_RANGE_START]:-} on" 0 ""
                "${_set[DHCP_SUBNET]:-}" "${_set[DHCP_RANGE_START]:-}")
            ;;
        DHCP_SUBNET_START) _rule_ref=(is_dnsmasq_subnet_start "Not a network address ending in .0" 1) ;;
        # What: Kea needs a network card; dnsmasq takes all
        # Why: without a card Kea opens no socket
        # From: Issue #1683 | PR #2044
        DHCP_PROXY_INTERFACE)
            error="Invalid interface name"
            [[ "${_set[DHCP_MODE]:-}" != kea ]] || optional=0 error="Kea needs a network card, for example eth0"
            _rule_ref=(is_list_of "${error}" "${optional}" "" is_valid_dhcp_proxy_interface)
            ;;
        DHCP_NTP_SERVERS)
            _rule_ref=(is_list_of "Invalid NTP servers list (must be comma-separated IPv4 addresses or host names)" 1 "" is_valid_dhcp_ntp_server) ;;
        DHCP_PROXY_DOMAIN) _rule_ref=(is_valid_dns_name "Invalid domain name" 1) ;;
        DHCP_PROXY_BOOT_FILENAME | DHCP_PROXY_PXE_BOOT_FILENAME_BIOS)
            _rule_ref=(is_valid_dhcp_proxy_boot_filename "${error}" 1) ;;
        # What: PXE needs a server and one boot filename
        # Why: a client gets no answer with a half missing
        # From: Issue #1683 | PR #1858
        DHCP_PROXY_PXE_BOOT_SERVER)
            error="Invalid IPv4 address"
            [[ -z "${_set[DHCP_PROXY_PXE_BOOT_FILENAME_BIOS]:-}${_set[DHCP_PROXY_PXE_BOOT_FILENAME_UEFI]:-}" ]] \
                || optional=0 error="A PXE boot filename needs the IPv4 address of its server"
            _rule_ref=(is_valid_ipv4 "${error}" "${optional}")
            ;;
        DHCP_PROXY_PXE_BOOT_FILENAME_UEFI)
            [[ -z "${_set[DHCP_PROXY_PXE_BOOT_SERVER]:-}" || -n "${_set[DHCP_PROXY_PXE_BOOT_FILENAME_BIOS]:-}" ]] \
                || optional=0 error="The PXE boot server needs a BIOS or UEFI boot filename"
            _rule_ref=(is_valid_dhcp_proxy_boot_filename "${error}" "${optional}")
            ;;
        DHCP_DOMAIN) _rule_ref=(is_lan_domain "Invalid LAN domain" 0 dns_name_normalized) ;;
        DHCP_MODE) _rule_ref=(is_valid_dhcp_mode "Invalid DHCP mode" 0 dhcp_mode_normalized) ;;
        CACHE_DIR | KEA_DATA_DIR) _rule_ref=(is_absolute_path "Not an absolute path") ;;
        CACHE_MAX_GB | CACHE_MEM_MB | CACHE_VALID_DAYS) _rule_ref=(is_setting_number "Not a positive number" 0 "" "$3") ;;
        # What: stored session lifetime; empty = default
        # Why: a bad value must not yield an endless login
        # From: Issue #1683 | PR #1858
        UI_SESSION_TTL_SECONDS)
            max=$(prod_env_default UI_SESSION_TTL_MAX_SECONDS) || exit $?
            _rule_ref=(uint_in_range "Not a whole number of seconds from 1 to ${max}" 1 "" 1 "${max}")
            ;;
        LANCACHE_STATE_DIR | UI_AUTH_USER) _rule_ref=(is_nonempty_value "Not a usable value") ;;
        *) die "setting_rule_into: no rule for $3" ;;
    esac
}

# What: judges value $2 of array $1; the reason goes to $3
# Why: a rule may look at other values of the same array
# From: Issue #1683 | PR #2044
setting_passes() {
    local at="${1}[$2]"
    local -a rule
    setting_rule_into rule "$1" "$2"
    checked_value_into "${at}" "$3" "${!at:-}" "${rule[@]}"
}

# What: asks for setting $2 of array $1; $4 or its default
# Why: a question must refuse what an update would refuse
# From: Issue #1683 | PR #2044
ask_setting() {
    local default="${4:-}" state="${1}[LANCACHE_STATE_DIR]"
    local -a rule
    (( $# > 3 )) || default=$(prod_env_default "$2" "${!state:-}") || exit $?
    setting_rule_into rule "$1" "$2"
    ask_checked "${1}[$2]" "$3" "${default}" "${rule[@]}"
}

# What: reads keys $3.. of .env $2 into array $1, checked
# Why: an update stops before it changes such a value
# From: Issue #1683 | PR #2044
require_settings() {
    local -n _held_ref="$1"
    local key why=""
    for key in "${@:3}"; do
        _held_ref["${key}"]=$(get_env_var "${key}" "$2") || exit $?
    done
    for key in "${@:3}"; do
        setting_passes "$1" "${key}" why \
            || die "${key} in $2: ${why}. Correct it, then rerun setup.sh update."
    done
}

# What: splits list answer $2; the word $3 means none
# Why: check and result read the answer one way
# From: Issue #1683 | PR #2044
list_answer_into() {
    if [[ -n "$3" && "${2,,}" = "$3" ]]; then
        list_items_into "$1" ""
    else
        list_items_into "$1" "$2"
    fi
}

# What: false and the first problem of a list answer
# Why: ask_checked needs one check for the whole list
# From: Issue #1683 | PR #2021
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
        # From: Issue #1683 | PR #2021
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
# From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2044
sot_flag() {
    local value
    value=$(prod_env_default "$1") || exit $?
    bool_word "$1" "${value}"
}

# What: "enabled" or "disabled" for the SOT default of $1
# Why: help text and question must name one default
# From: Issue #1683 | PR #2044
default_word() {
    local value
    value=$(sot_flag "$1") || exit $?
    if [[ "${value}" = 1 ]]; then printf 'enabled\n'; else printf 'disabled\n'; fi
}

# What: drops the blanks around the value of variable $1
# Why: read -r would keep CR, VT and FF at both ends
# From: Issue #1683 | PR #2044
trim_blanks() {
    local -n _trim_ref="$1"
    _trim_ref="${_trim_ref#"${_trim_ref%%[![:space:]]*}"}"
    _trim_ref="${_trim_ref%"${_trim_ref##*[![:space:]]}"}"
}

# What: 1 or 0 for yes/no text $2 of key $1, else dies
# Why: same words as Rust parse_bool; empty reads as off
# From: Issue #1683 | PR #2044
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
# Why: an .env may say 1, true, yes or on
# From: Issue #1683 | PR #2044
env_flag() {
    local value
    value=$(env_or_sot_default "$1" "$2") || exit $?
    bool_word "$1" "${value}"
}

# What: true if .env $1 runs HTTPS mode
# Why: a secondary has no switch, only the second IP
# From: Issue #1683 | PR #2044
https_mode_is_on() {
    local stored
    stored=$(get_env_var HTTPS_ENABLED "$1") || exit $?
    if [[ -z "${stored}" ]]; then
        stored=$(get_env_var IP_HTTPS "$1") || exit $?
        [[ -n "${stored}" ]]
        return
    fi
    stored=$(bool_word HTTPS_ENABLED "${stored}") || exit $?
    [[ "${stored}" = 1 ]]
}

# What: one command: needs, flags, value flags, words, run
# Why: a typo or a missing root must stop before any change
# From: Issue #1683 | PR #2044
run_command() {
    local cmd_flags="$2" cmd_values="$3" cmd_words="$4" cmd_run="$5" cmd_help=0 cmd_rc=0 cmd_dir
    local -a cmd_needs
    list_items_into cmd_needs "$1"
    shift 5
    if [[ "${cmd_words}" != raw ]] && { [[ "${1:-}" = help ]] || list_has --help "$@" || list_has -h "$@"; }; then
        cmd_help=1
    elif list_has root "${cmd_needs[@]}"; then
        (( EUID == 0 )) || die "This command must be run as root (sudo ./setup.sh ${setup_command})."
        COMMAND_CHANGES_HOST=1
    fi
    run_setup_of_ref "${COMMAND_LINE[@]}"
    load_script_dir_sot
    ensure_default_install_dir
    if [[ "${cmd_help}" = 1 ]]; then
        print_command_help "${setup_command}" || exit $?
        exit 0
    fi
    if [[ "${cmd_words}" = raw ]]; then
        ARGS=("$@")
    else
        read_command_args "${cmd_flags}" "${cmd_values}" "${cmd_words}" "$@"
    fi
    # What: an update in new code can go back from here on
    # Why: a tool it cannot get must not strand the stack
    # From: Issue #1683 | PR #2044
    if [[ "${setup_command}" = update && "${LANCACHE_UPDATE_RESUMED:-0}" = 1 \
        && -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        cmd_dir=$(resolve_stack_dir "${ARGS[0]:-}") || exit $?
        roll_back_if_stopped "${cmd_dir}" rollback_stack_update "${cmd_dir}"
    fi
    ! list_has tools "${cmd_needs[@]}" || install_stack_tools "${cmd_needs[@]}"
    "${cmd_run}" "${ARGS[@]}" || cmd_rc=$?
    exit "${cmd_rc}"
}

# What: words go to ARGS, switches to OPT; others end it
# Why: a typo must not be taken for a folder
# From: Issue #1683 | PR #2044
read_command_args() {
    local max="$3" word
    local -a flags=() values=()
    list_items_into flags "$1"
    list_items_into values "$2"
    shift 3
    while (( $# > 0 )); do
        word="$1"
        shift
        [[ "${word}" != -y ]] || word=--yes
        if list_has "${word}" "${flags[@]}"; then
            OPT["${word}"]=1 OPT[last]="${word}"
        elif list_has "${word}" "${values[@]}"; then
            require_value "${word}" "${1:-}"
            OPT["${word}"]="$1"
            shift
        elif [[ "${word}" = -* || "${#ARGS[@]}" -ge "${max}" ]]; then
            print_command_help "${setup_command}" >&2 || exit $?
            die "Unknown argument: ${word}"
        else
            ARGS+=("${word}")
        fi
    done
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
    local rc=$? signal_rc="" path left="" by="${BASH_COMMAND}" where="${FUNCNAME[1]:-main}"
    trap - EXIT
    # What: a signal from here on keeps the work files
    # Why: it may end the handler; one may be the last copy
    # From: Issue #1683 | PR #2044
    trap 'signal_rc=129' HUP
    trap 'signal_rc=130' INT
    trap 'signal_rc=143' TERM
    # What: an exit without a reason names its place
    # Why: no run may end without saying so (AG-INT-002)
    # From: Issue #1683 | PR #2044
    [[ "${rc}" = 0 || "${by}" != exit* ]] || list_has "${where}" "${EXIT_REPORTED_BY[@]}" \
        || print_error "setup.sh${setup_command:+ ${setup_command}} stopped with exit ${rc} in ${where}."
    [[ -z "${EXIT_HANDLER}" ]] || ( "${EXIT_HANDLER}" "${rc}" "${EXIT_COMPLETE}" ) || rc=$?
    [[ -n "${signal_rc}" ]] || remove_work_paths
    for path in "${WORK_PATHS[@]}"; do
        [[ ! -e "${path}" ]] || left+=" ${path}"
    done
    [[ -z "${left}" ]] || print_error "Stopped by a signal during the cleanup; these work files stay:${left}"
    exit "${signal_rc:-${rc}}"
}

# What: a temporary file or dir; its path goes to var $1
# Why: the exit frame removes it on every way out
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

# What: true for an IPv4 other than $2
# Why: http and https DNS bind apart (AG-SETUP-001)
# From: Issue #1683 | PR #2044
is_other_ipv4() {
    is_valid_ipv4 "$1" || return 1
    [[ "$1" = "$2" ]] || return 0
    printf '%s is already the other IP; HTTP and HTTPS need one each\n' "$1"
    return 1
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

# What: true for a number inside the SOT bounds of key $2
# Why: the services do not start with a value outside them
# From: Issue #1683 | PR #2044
is_setting_number() {
    local rows row min max
    rows=$(lancache_sot_list schema runtime) || exit $?
    row=$(row_value "$2" = "${rows}") || row=""
    IFS=';' read -r _ min max _ <<< "${row}" || return $?
    uint_in_range "$1" "${min:-1}" ${max:+"${max}"} && return 0
    [[ -z "${max}" ]] || printf '%s is not from %s to %s\n' "$1" "${min:-1}" "${max}"
    return 1
}

# What: true if the value starts with /
# Why: cache and Kea data dirs must be absolute paths
# From: Issue #1683 | PR #1858
is_absolute_path() {
    [[ "${1:-}" == /* ]]
}

# What: true if the value is a valid IPv4 ending in .0
# Why: dnsmasq proxy-DHCP needs a subnet base address
# From: Issue #1683 | PR #1858
is_dnsmasq_subnet_start() {
    local ip="$1"

    is_valid_ipv4 "${ip}" && [[ "${ip}" == *".0" ]]
}

# What: true for an interface name of 1 to 15 characters
# Why: hand-edited .env fails as closed as Admin UI input
# From: Issue #450
is_valid_dhcp_proxy_interface() {
    [[ "${1:-}" =~ ^[A-Za-z0-9._-]{1,15}$ ]]
}

# What: true for a DNS name; labels 1-63, total up to 253
# Why: RFC 1035 allows no longer label or name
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

# What: true when check $2 accepts every entry of list $1
# Why: NTP servers and interfaces are lists of such values
# From: Issue #1683 | PR #2017
is_list_of() {
    local entry
    local -a entries
    list_items_into entries "$1"
    for entry in "${entries[@]}"; do
        "$2" "${entry}" || return 1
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
# Why: 0::1 and ::1 are one address, but two texts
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

# What: true if $1 and $2 are one IP, however written
# Why: 0::1 is ::1; ::ffff:192.0.2.1 is 192.0.2.1
# From: Issue #1918 | PR #2044
same_ip() {
    local one="" two=""
    ip_value_form "$1" one && ip_value_form "$2" two && [[ "${one}" = "${two}" ]]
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

# What: IPv4 $2 as a number into $1
# Why: subnets and ranges compare as numbers
# From: Issue #1683 | PR #2044
ipv4_number_into() {
    local -n _number_ref="$1"
    local a b c d
    IFS=. read -r a b c d <<< "$2" || return $?
    _number_ref=$(( (a << 24) | (b << 16) | (c << 8) | d ))
}

# What: true if an IPv4 lies inside an IPv4 CIDR
# Why: LOOPBACK_NETS names loopback as nets, not as IPs
# From: Issue #1918 | PR #1858
ipv4_in_cidr() {
    local net bits n=0 m=0
    is_valid_ipv4 "$1" && ipv4_cidr_split "$2" net bits || return 1
    ipv4_number_into n "$1" || return $?
    ipv4_number_into m "${net}" || return $?
    (( bits == 0 || (n >> (32 - bits)) == (m >> (32 - bits)) ))
}

# What: true if IPv4 $1 is in CIDR $2 and not before $3
# Why: Kea refuses a pool that ends before it starts
# From: Issue #1683 | PR #2044
is_pool_end() {
    local n=0 m=0
    ipv4_in_cidr "$1" "$2" || return 1
    ipv4_number_into n "$1" || return $?
    ipv4_number_into m "$3" || return $?
    (( n >= m ))
}

# What: true if IP $1 lies in the SOT loopback nets
# Why: 127.0.0.2 is on every host but on no interface
# From: Issue #1683 | PR #2044
is_loopback_ip() {
    local nets net addr
    local -a loopback_nets
    ip_value_form "$1" addr || return 1
    nets=$(prod_env_default LOOPBACK_NETS) || exit $?
    list_items_into loopback_nets "${nets}"
    for net in "${loopback_nets[@]}"; do
        if same_ip "${net}" "${addr}" || ipv4_in_cidr "${addr}" "${net}"; then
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
    local entry="$1" own="$2" host port net addr=""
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
        for net in "${own_ips[@]}"; do
            if same_ip "${net}" "${addr}"; then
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
# Why: xfoo.lan ends with foo.lan, but is not below it
# From: Issue #1683 | PR #2044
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
    # From: Issue #1683 | PR #2019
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
# From: Issue #1683 | PR #2021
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
    # From: Issue #1683 | PR #2021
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
    local servers="$1" zones="$2" unsigned="$3" own lan reverse=""
    local -n _net_ref="$4"
    local use_yn="N" scope="all"
    local -a entries lan_zones
    [[ -z "${servers}" ]] || use_yn="Y"
    [[ -z "${zones}" ]] || scope="domains"
    printf "  Names LanCache-NG does not know (for example your NAS) are\n"
    printf "  resolved from the internet. A router or firewall that knows\n"
    printf "  them can answer instead. Game CDN names stay with LanCache-NG.\n\n"
    DNS_UPSTREAM_SERVERS="" DNS_UPSTREAM_ZONES="" DNS_UPSTREAM_UNSIGNED_ZONES=""
    if ! confirm "Use an external DNS server?" "${use_yn}"; then
        return 0
    fi
    # What: own IPs and zones, from the .env names in $4
    # Why: a zone of this stack is never forwarded
    # From: Issue #1683 | PR #2044
    own="${_net_ref[IP_HTTP]},${_net_ref[IP_HTTPS]}"
    list_items_into lan_zones "${_net_ref[DHCP_DOMAIN]} ${_net_ref[DNS_EXTRA_LAN_DOMAINS]}"
    lan="${lan_zones[*]}"
    if [[ "${DNS_LOCAL_REVERSE_ZONES}" = 1 ]]; then
        reverse="${_net_ref[DNS_PRIVATE_REVERSE_ZONES]:-}"
        [[ -n "${reverse}" ]] || reverse=$(prod_env_default DNS_PRIVATE_REVERSE_ZONES) || exit $?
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
    local current="$1" dhcp_mode="$2"
    if [[ "${dhcp_mode}" = "kea" ]]; then
        DNS_LOCAL_REVERSE_ZONES=1
        print_ok "Local reverse zones on: Kea writes PTR records for its leases"
        return 0
    fi
    printf "  Reverse lookups (IP to name, PTR) of private networks go to\n"
    printf "  the external DNS server or the internet. LanCache-NG can\n"
    printf "  answer them itself instead, from its own reverse zones.\n\n"
    confirm_flag DNS_LOCAL_REVERSE_ZONES "Answer private reverse lookups locally?" "${current}"
}

# What: true for a boot filename without blank or comma
# Why: dnsmasq dhcp-boot splits its fields at commas
# From: Issue #450
is_valid_dhcp_proxy_boot_filename() {
    [[ -n "$1" && "${#1}" -le 255 && "$1" != *[[:space:],]* ]]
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
# From: Issue #1683 | PR #2044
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
# Why: HTTPS mode needs a second IP; this is a first guess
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
    [[ "${_ls_ref}" != unknown ]] || print_warn "arping gave no usable answer for ${ip} on ${dev} (exit ${rc}): ${out}"
}

# What: offers ip addr add for each IP this host lacks
# Why: compose cannot bind an IP that no interface holds
# From: Issue #1683 | PR #2044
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
        # From: Issue #1683 | PR #2044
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
        if is_valid_ipv4 "${ip}"; then
            printf '%s\n' "${ip}"
            return 0
        fi
    fi

    addrs=$(host_ipv4_addresses lan) \
        || { print_host_addresses_failed "$?"; return 2; }
    ip=$(awk 'NR == 1 { print $1 }' <<< "${addrs}") || exit $?
    if is_valid_ipv4 "${ip}"; then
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
    local -a env_files=() services=() wanted=()
    shift 2
    work_path tmp -d
    stack="${tmp}/${PROD_STACK_REL}"
    make_dir "${stack}"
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
    [[ -z "${env_file}" ]] || env_files_into env_files "${env_file}"
    {
        for file in "${env_files[@]}"; do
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
    while read -r svc bind; do
        ! list_has "${svc}" "${wanted[@]}" || printf '%s\n' "${bind}"
    done <<< "${rows}"
)

# What: true if bound address $1 covers IP $2
# Why: ss and docker add brackets, %device; * is every IP
# From: Issue #1683 | PR #2020
bind_covers_ip() {
    local addr="${1#\[}"
    addr="${addr%\]}"
    addr="${addr%%\%*}"
    [[ "${addr}" = "*" || "${addr}" = 0.0.0.0 ]] || same_ip "${addr}" "$2"
}

# What: $1 = who holds binds $4.. on IP $2 (or own), not $3
# Why: $3 are our own ports; a busy one fails only at start
# From: Issue #1683 | PR #2020
port_holders_into() {
    local -n _ph_ref="$1"
    local on="$2" own="$3" sockets proto addr rest bind ip
    shift 3
    _ph_ref=""
    sockets=$(ss -H -ltnup) \
        || die "Failed to list the port listeners of this host (exit $?)."
    for bind in "$@"; do
        ip="${on:-${bind% *}}"
        ! list_has "${ip} ${bind#* }" "${own}" || continue
        while read -r proto _ _ _ addr rest; do
            [[ "${addr##*:}/${proto}" = "${bind#* }" ]] || continue
            if [[ "${ip}" = 0.0.0.0 ]] || bind_covers_ip "${addr%:*}" "${ip}"; then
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
        # From: Issue #1683 | PR #2044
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
        ask_checked "$1" "Use another bind IP" "${suggestion:-${_bind_ref}}" is_other_ipv4 "Invalid IPv4 address" 0 "" "${6:-}"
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

# What: settles IPs $1 and $2 (keys $3 $4): free, distinct
# Why: a container cannot bind a port that is taken
# From: Issue #1683 | PR #2044
choose_addresses() {
    local first="$1" second="$2" own="$5" hint="$6" loopback="$7" other=""
    local -a binds=() keys=("$3=${!1}")
    if [[ -n "${second}" ]]; then
        other="${!second}"
        keys+=("$4=${other}")
    fi
    stack_binds_into binds "${@:8:2}" "${keys[@]}" "${@:10}" || exit $?
    choose_bind_ip "${first}" binds "${own}" "${hint}" "${loopback}" "${other}"
    [[ -z "${other}" ]] || choose_bind_ip "${second}" binds "${own}" "${hint}" "${loopback}" "${!first}"
    require_free_binds "${own}" "${binds[@]}"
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
# Why: the services know only the words of the SOT
# From: Issue #1683 | PR #2017
dhcp_mode_normalized() {
    local mode="${1,,}"
    [[ "${mode}" != "disabled" ]] || mode="off"
    printf '%s\n' "${mode}"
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
# From: Issue #1683 | PR #2044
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
    # What: a v0.3 stack keeps the profiles of its .env
    # Why: its HTTPS DNS, DHCP and NTP start only with them
    # From: Issue #1683 | PR #2044
    if install_dir_is v0.3 "${stack_dir}"; then
        printf '%s\n' "${existing}"
        return 0
    fi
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
# Why: no step may run on a doubtful answer
# From: Issue #1683 | PR #1858
confirm() {
    local prompt="$1" default="${2:-N}" hint="[y/N]"
    # What: the capital letter of the hint marks the default
    # Why: built here, so hint and default cannot disagree
    # From: Issue #1683 | PR #2017
    [[ "${default}" != "Y" ]] || hint="[Y/n]"
    # What: ask again until the answer is y, yes, n or no.
    # Why: a typo must not count as no and skip the step.
    # From: Issue #1683 | PR #2017
    local answer
    ask_checked answer "${prompt} ${hint}" "${default}" is_yes_no "Answer y or n" 0 yes_no_letter
    [[ "${answer}" = y ]]
}

# What: answer $1 as y or n; any other word stays as it is
# Why: one list of words for the check and the reading
# From: Issue #1683 | PR #2044
yes_no_letter() {
    case "${1,,}" in
        y | yes) printf 'y\n' ;;
        n | no) printf 'n\n' ;;
        *) printf '%s\n' "$1" ;;
    esac
}

# What: true for y or n, as yes_no_letter writes them
# Why: any other word must be asked again
# From: Issue #1683 | PR #2021
is_yes_no() {
    [[ "$1" = [yn] ]]
}

# What: $1 in lower case
# Why: ask_checked takes its normalizer as a function name
# From: Issue #1683 | PR #2017
lower_case() {
    printf '%s\n' "${1,,}"
}

# What: yes/no $2 into $1 as 1 or 0; $3: default or its key
# Why: the .env holds 1 or 0, the question asks yes or no
# From: Issue #1683 | PR #2017
confirm_flag() {
    local -n _confirm_flag_ref="$1"
    local _flag="$3" _default=N
    [[ "${_flag}" = [01] ]] || _flag=$(sot_flag "${_flag}") || exit $?
    [[ "${_flag}" != 1 ]] || _default=Y
    _confirm_flag_ref=0
    ! confirm "$2" "${_default}" || _confirm_flag_ref=1
}

# What: true if $1 is a channel besides the release one
# Why: it holds the next version, tested but not released
# From: Issue #1683 | PR #1858
is_prestable_channel() {
    local others asked
    others=$(lancache_other_channels) || exit $?
    asked=$(lancache_stack_pointer_channel_for "$1") || exit $?
    list_has "${asked}" "${others}"
}

# What: warns that channel $1 is pre-stable
# Why: the operator must know it before the pull
# From: Issue #1683 | PR #2017
warn_prestable_channel() {
    print_warn "The $1 channel is ${PRESTABLE_TEXT}."
}

# What: a new install asks once if $1 is pre-stable
# Why: a preset and a typed channel take the same path
# From: Issue #1683 | PR #2044
confirm_install_channel() {
    [[ "$2" = install && -z "${LANCACHE_CHANNEL_CONFIRMED:-}" ]] || return 0
    is_prestable_channel "$1" || return 0
    warn_prestable_channel "$1"
    confirm "Install from $1 anyway?" "N" || return 1
    export LANCACHE_CHANNEL_CONFIRMED=1
}

# What: sets LANCACHE_IMAGE_CHANNEL: preset, else asked
# Why: code and images both follow from this choice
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
        if is_prestable_channel "${offered}"; then
            printf "  %s — %s.\n" "${offered}" "${PRESTABLE_TEXT}"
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
# Why: prompt, argument, .env and environment get one text
# From: Issue #1683 | PR #2017
is_offered_channel() {
    local selectable retired reason
    selectable=$(lancache_selectable_channels) || exit $?
    list_has "$1" "${selectable}" && return 0
    retired=$(lancache_release_rows retired) || exit $?
    if reason=$(row_value "$1" ' ' "${retired}"); then
        reason="no longer supported (${reason})"
    fi
    selectable=$(lines_joined / "${selectable}") || exit $?
    printf "'%s' is %s; use one of: %s\n" "$1" "${reason:-not offered}" "${selectable}"
    return 1
}

# What: runs a broadcast DHCP probe before Kea activation
# Why: two DHCP servers on one LAN break its clients
# From: Issue #1683 | PR #1858
run_kea_dhcp_activation_preflight() {
    local env_file="$1" output="" count="" error="" running svc server_identifier="" probe_rc=0 dhcp_mode

    dhcp_mode=$(env_or_sot_default DHCP_MODE "${env_file}") || exit $?
    if [[ "${dhcp_mode}" != "kea" ]]; then
        print_skip "DHCP activation preflight: DHCP_MODE is '${dhcp_mode}', not kea"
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
    output=$(stack_exec "${INSTALL_DIR}" "${env_file}" "${svc}" lancache-ng ui dhcp-probe) || probe_rc=$?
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
# Why: a host may have a second one beside its own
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
# Why: the stack needs none of the recommended packages
# From: Issue #1683 | PR #1858
apt_install() {
    apt-get install -y --no-install-recommends "$@" || die "Failed to install $* (exit $?)."
}

# What: one info line before a package install
# Why: requirements are installed without a question
# From: Issue #1683 | PR #1997
announce_install() {
    local reason="$1"
    shift
    print_step "Installing requirements: ${reason} ($*)"
}

# What: refreshes the apt index; $1 says what it stops
# Why: apt installs only what a fresh index names
# From: Issue #1683 | PR #2044
apt_index_refresh() {
    apt-get update -y || die "apt-get update failed (exit $?); $1"
}

# What: installs RPM packages with manager $1
# Why: an unattended run has nobody to answer dnf
# From: Issue #1683 | PR #2044
rpm_install() {
    "$1" install -y "${@:2}" || die "Failed to install ${*:2} (exit $?)."
}

# What: installs packages via apt, dnf, yum, pacman or apk
# Why: each distro has its own command; unknown ones stop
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
    version=$(apt_package_candidate_version "$1") || exit $?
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
# From: Issue #1683 | PR #2044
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
    version=$(apt_package_candidate_version "$1") || exit $?
    # What: the epoch before the colon is no version
    # Why: 2:1.29 is Compose v1
    # From: Issue #1683 | PR #2044
    [[ "${version#*:}" =~ ^2[.-] ]]
}

# What: dies unless the docker client and Compose v2 run
# Why: an install step can succeed without either binary
# From: Issue #1683 | PR #1858
verify_docker_installation() {
    local out
    command_available docker \
        || die "Docker client binary is missing after installation. Install the Docker client by hand, then rerun setup.sh."

    out=$(compose_v2_version) \
        || die "Docker Compose v2 is missing after installation (exit $?): ${out}"
}

# What: the docker compose version text; rc 0 when v2 runs
# Why: the docker client also exists without the plugin
# From: Issue #1683 | PR #2021
compose_v2_version() {
    docker compose version 2>&1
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
    apt_install ca-certificates curl gnupg
    install -m 0755 -d "${key_dir}" || die "Failed to create ${key_dir} (exit $?)."
    # What: gpg replaces an existing key without asking
    # Why: a rerun has no terminal for gpg's question
    # From: Issue #1683 | PR #2021
    curl "${CURL_LIMITS[@]}" -fsSL "${DOCKER_REPO_URL}/${os_id}/gpg" \
        | gpg --batch --yes --dearmor -o "${key_file}" \
        || die "Failed to install Docker's apt signing key (exit $?)."
    chmod a+r "${key_file}" || die "Failed to make Docker's apt signing key readable (exit $?)."
    dpkg_arch=$(dpkg --print-architecture) || die "dpkg --print-architecture failed (exit $?)."
    write_file_atomically "${repo_file}" 0644 \
        <<< "deb [arch=${dpkg_arch} signed-by=${key_file}] ${DOCKER_REPO_URL}/${os_id} ${codename} stable" || exit $?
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
        compose_package=$(first_apt_package apt_has_compose_v2 "${APT_COMPOSE_PACKAGES[@]}") || exit $?
        if [[ -z "${compose_package}" ]]; then
            print_warn "No Compose v2 package was found in the configured apt repositories. Adding Docker's official apt repository."
            install_docker_apt_repo
            compose_package=$(first_apt_package apt_has_compose_v2 "${APT_COMPOSE_PACKAGES[@]}") || exit $?
            [[ -n "${compose_package}" ]] \
                || die "No Docker Compose v2 package found. Please install ${what} manually, then rerun setup.sh."
        fi
    fi
    # What: a Compose-only install stops after the plugin
    # Why: Docker itself is already on the host
    # From: Issue #1683 | PR #1858
    if [[ "${part}" = compose ]]; then
        apt_install "${compose_package}"
        return 0
    fi

    # What: installs buildx when the apt index has it
    # Why: docker buildx is needed before the first pull
    # From: Issue #1683 | PR #1858
    buildx_package=$(first_apt_package apt_package_available "${APT_BUILDX_PACKAGES[@]}") || exit $?
    # What: a Buildx-only install takes the index's package
    # Why: Docker itself is already on the host
    # From: Issue #1683 | PR #2044
    if [[ "${part}" = buildx ]]; then
        [[ -n "${buildx_package}" ]] \
            || die "The apt index has no Buildx package (${APT_BUILDX_PACKAGES[*]}). Add Docker's apt repository or install Docker Buildx manually, then rerun setup.sh."
        apt_install "${buildx_package}"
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
    apt_install "${docker_packages[@]}"
    # What: falls back to docker-cli for the distro engine
    # Why: Trixie ships the client in docker-cli
    # From: Issue #1683 | PR #1858
    if [[ "${docker_packages[0]}" = "${APT_DOCKER_ENGINE}" ]] && ! command_available docker && apt_package_available "${APT_DOCKER_CLI}"; then
        print_warn "${APT_DOCKER_ENGINE} did not provide /usr/bin/docker; installing ${APT_DOCKER_CLI} for the Docker client."
        apt_install "${APT_DOCKER_CLI}"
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

# What: dies if a package here conflicts with Docker CE
# Why: rpm conflicts mid-install would half-configure
# From: Issue #1683 | PR #1858
guard_rpm_docker_conflicts() {
    local os_id conflicts
    local -a blockers=(docker docker-client docker-client-latest docker-common docker-latest
        docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine)
    os_id=$(os_release_field ID) || exit $?
    # What: podman and runc must go only on RHEL and alike
    # Why: Docker's guide lets Fedora keep its own ones
    # From: Issue #1683 | PR #1858
    if [[ "${os_id}" = fedora ]]; then
        blockers+=(podman-docker "${FEDORA_DOCKER_ENGINE}")
    else
        blockers+=(podman runc)
    fi
    conflicts=$(rpm_installed_package_list "${blockers[@]}") || exit $?
    conflicts=$(lines_joined ' ' "${conflicts}") || exit $?
    [[ -z "${conflicts}" ]] \
        || die "Docker's RPM packages conflict with these installed packages: ${conflicts}. Remove them first (for example: dnf remove ${conflicts}), then rerun setup.sh."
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
    # From: Issue #1683 | PR #2021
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
        # From: Issue #1683 | PR #2021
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
# From: Issue #1683 | PR #2044
docker_is_from_fedora() {
    local installed
    installed=$(rpm_installed_package_list "${FEDORA_DOCKER_ENGINE}") || exit $?
    [[ -n "${installed}" ]]
}

# What: $1 = the Buildx packages of package manager $2
# Why: the install and its hint name the same packages
# From: Issue #1683 | PR #2044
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
            install_docker_apt "${part}"
            ;;
        dnf|yum)
            if [[ "${part}" = compose || "${part}" = buildx ]] && docker_is_from_fedora; then
                [[ "${part}" = buildx ]] || rpm_packages=("${FEDORA_COMPOSE}")
                install_packages "${reason}." "${rpm_packages[@]}"
            else
                announce_install "${reason}, from Docker's RPM repository" "${rpm_list}"
                install_docker_rpm "${manager}" "${rpm_packages[@]}"
            fi
            ;;
        pacman)
            install_packages "${reason}." "${pacman_packages[@]}"
            ;;
        apk)
            install_packages "${reason}." "${apk_packages[@]}"
            ;;
        *)
            die "No supported package manager found. Please install ${manual} manually, then rerun setup.sh."
            ;;
    esac || die "Failed to install ${what}."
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

# What: asks Docker for its version; info: answer or cause
# Why: poll_until takes its check as a command
# From: Issue #1683 | PR #2017
_docker_info_round() {
    info=$(docker version --format '{{.Server.Version}}' 2>&1) && return 0
    trim_blanks info
    return 1
}

# What: waits until Docker answers, up to the SOT time
# Why: rc-service returns before dockerd listens
# From: Issue #1683 | PR #2017
wait_for_docker_daemon() {
    local why="$1" wait poll info=""
    wait=$(prod_env_default SETUP_DOCKER_WAIT_SECONDS) || exit $?
    poll=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    poll_until "${wait}" "${poll}" _docker_info_round \
        || die "${why} (no answer within ${wait} s): ${info}"
}

# What: Docker's userland-proxy set as the SOT says
# Why: docker-proxy copies hairpin traffic
# From: Issue #1683 | PR #1985
ensure_docker_userland_proxy() {
    local file want current new service_manager text
    file=$(lancache_sot_value docker_daemon_json runtime) || exit $?
    want=$(lancache_sot_value docker_userland_proxy runtime) || exit $?
    current="unset"
    if [[ -f "${file}" ]]; then
        text=$(cat -- "${file}") || die "Cannot read ${file} (exit $?); Docker was not changed."
        current=$(json_value 'if has("userland-proxy") then ."userland-proxy" | tostring else "unset" end' "${text}") \
            || die "Cannot read ${file} as JSON (exit $?); Docker was not changed."
    fi
    [[ "${current}" == "${want}" ]] && return 0
    print_step "Docker userland-proxy: ${current} -> ${want}"
    # What: no init to restart Docker leaves it unchanged
    # Why: a file without a restart reads as done next run
    # From: Issue #1683 | PR #2021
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
        print_warn "No terminal: Docker unchanged. Run this setup.sh command again in a terminal to apply it. ${TERMINAL_PROBLEM}"
        return 0
    fi
    confirm "Change it and restart Docker now?" "Y" || {
        print_warn "Skipped; Docker unchanged."
        return 0
    }
    local old_copy=""
    make_dir "${file%/*}"
    if [[ -f "${file}" ]]; then
        old_copy=$(kept_copy_name "${file}" userland-proxy) || exit $?
        copy_with_attributes --content "${file}" "${old_copy}"
        new=$(jq --argjson v "${want}" '."userland-proxy" = $v' "${file}") \
            || die "Cannot update ${file} (exit $?); Docker was not changed."
    else
        new=$(jq -n --argjson v "${want}" '{"userland-proxy": $v}') \
            || die "Cannot write ${file} (exit $?)."
    fi
    write_file_atomically "${file}" 0644 <<< "${new}" || exit $?
    # What: a failed restart puts the old file back
    # Why: the setting and the running Docker must agree
    # From: Issue #1683 | PR #2021
    local stack_ran=0
    ! host_unit_active "${STACK_UNIT}" || stack_ran=1
    if ! ( with_lock "${RUN_LOCK}"; host_unit_action "${DOCKER_UNIT}" restart ); then
        if [[ -n "${old_copy}" ]]; then
            copy_with_attributes --content "${old_copy}" "${file}" "Docker did not restart."
        else
            rm -f -- "${file}" || die "Docker did not restart, and removing the new ${file} failed (exit $?)."
        fi
        die "Docker did not restart; ${file} is as before. Check Docker, then rerun setup.sh."
    fi
    local old_file="there was no ${file} before"
    [[ -z "${old_copy}" ]] || old_file="the old file is ${old_copy}"
    wait_for_docker_daemon "Docker does not answer after the restart; ${old_file}"
    # What: the stack unit that ran is up again, too
    # Why: systemd only queues its start; it is needed next
    # From: Issue #1683 | PR #2017
    [[ "${stack_ran}" = 0 ]] || ( host_unit_action "${STACK_UNIT}" start ) \
        || print_warn "The stack did not start again after the Docker restart; the next steps go on."
    print_ok "Docker userland-proxy is ${want}"
}

# What: Docker with Compose and Buildx, installed, running
# Why: may restart Docker, so each role is checked before
# From: Issue #1683 | PR #1858
ensure_stack_requirements_installed() {
    local info out
    if ! command_available docker; then
        install_docker_parts all
        print_ok "Docker installed"
    fi

    if ! _docker_info_round; then
        print_warn "Docker daemon not reachable (${info}) — starting now..."
        host_unit_action "${DOCKER_UNIT}" on
        wait_for_docker_daemon "Docker daemon is still not reachable after starting it"
    fi

    if ! out=$(compose_v2_version); then
        print_warn "Docker Compose plugin not usable (${out}) — installing..."
        install_docker_parts compose
    fi
    # What: Buildx is checked also when Docker was there
    # Why: every image lookup needs it; fail here, not later
    # From: Issue #1683 | PR #2044
    if ! out=$(docker_buildx_version); then
        print_warn "Docker Buildx not usable (${out}) — installing..."
        install_docker_parts buildx
    fi
    ensure_docker_userland_proxy
}

# What: every program setup.sh runs here, once, at the start
# Why: a missing one would stop a run in its middle
# From: Issue #1683 | PR #2044
install_stack_tools() {
    local generators compressors tool
    local -a needed=("${STACK_TOOLS[@]}") wanted=() left=()
    # What: refuses an unsupported arch before any install
    # Why: no host change on a host the stack cannot run on
    # From: Issue #1683 | PR #1858
    assert_prebuilt_image_platform_supported
    generators=$(lancache_sot_list secret_generators runtime) || exit $?
    compressors=$(lancache_sot_list archive_compressors runtime) || exit $?
    while read -r _ tool _; do
        list_has "${tool}" "${needed[@]}" || needed+=("${tool}")
    done <<< "${generators}"
    while read -r _ tool _; do
        command_available "${tool}" || wanted+=("${tool}")
    done <<< "${compressors}"
    # What: $@: needs of the command; the rest is a wish
    # Why: a restore without network must not stop for them
    # From: Issue #1683 | PR #2044
    if list_has code "$@"; then needed+=("${CODE_TOOLS[@]}"); else wanted+=("${CODE_TOOLS[@]}"); fi
    ! list_has password "$@" || wanted+=(argon2)
    ( install_missing_tools "${needed[@]}" "${wanted[@]}" ) && return 0
    # What: again, the wanted ones one by one
    # Why: one unknown package makes apt and dnf refuse all
    # From: Issue #1683 | PR #2044
    install_missing_tools "${needed[@]}"
    for tool in "${wanted[@]}"; do
        ( install_missing_tools "${tool}" ) || left+=("${tool}")
    done
    (( ${#left[@]} > 0 )) || return 0
    print_warn "Not installed: ${left[*]}. The run goes on; a step that needs one of them stops there."
    ! list_has argon2 "${left[@]}" || print_warn "argon2 stores an Admin UI password; RHEL and its relatives have it in EPEL."
}

# What: runs the requirements step; prints the next step
# Why: the host can be prepared before the role is chosen
# From: Issue #1683 | PR #2017
cmd_install_requirements() {
    local requirements
    ensure_stack_requirements_installed
    requirements=$(lines_joined ' ' "${REQUIREMENTS_TEXT}") || exit $?
    print_ok "Requirements installed (${requirements}). Next: ./setup.sh install (primary) or ./setup.sh secondary."
}

# What: true for a name stack_compose sets or removes
# Why: a shell value of such a name never reaches compose
# From: Issue #1683 | PR #2044
stack_compose_owns_name() {
    local name="$1" keys
    case "${name}" in
        COMPOSE_PROFILES | ROLE_* | SOT_*) return 0 ;;
        *) ;;
    esac
    ! list_has "${name}" "${STACK_COMPOSE_UNSET_NAMES[@]}" || return 0
    keys=$(sot_list_keys state_dir_keys) || exit $?
    list_has "${name}" "${keys}"
}

# What: is $1 a name the shell and compose both take?
# Why: .env keys and process variables share one rule
# From: Issue #1683 | PR #2044
is_env_name() {
    [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]
}

# What: sets _ENV_P_PROC to the process value of $1, or 1
# Why: compose lets the process env win over env files
# From: Issue #1683 | PR #2044
_env_process_value() {
    local name="$1" attrs
    [[ -z "${_ENV_P_FILE_ONLY:-}" ]] || return 1
    is_env_name "${name}" && [[ -v "${name}" ]] || return 1
    attrs="${!name@a}"
    [[ "${attrs}" == *x* ]] || return 1
    ! stack_compose_owns_name "${name}" || return 1
    _ENV_P_PROC="${!name}"
}

# What: _ENV_P_VALUE = compose's value of line entry $1
# Why: ${X:-y} and escapes have one owner, compose itself
# From: Issue #1683 | PR #2044
_env_compose_value() {
    local key="${_ENV_P_KEY[$1]}" before=$((_ENV_P_LINE[$1] - 1)) prior="${2:-}" dir cfg
    local -a run=(env "${STACK_COMPOSE_UNSET_NAMES[@]/#/-u}")
    [[ -z "${_ENV_P_FILE_ONLY:-}" ]] || run=(env -i PATH="${PATH}" HOME="${HOME:-/root}")
    _ENV_P_ERROR=""
    work_path dir -d
    cat -- "${prior:-/dev/null}" > "${dir}/a" || return 1
    printf '%s\n' "${_ENV_P_TEXT[@]:0:before}" "${_ENV_P_ROW[$1]}" > "${dir}/b" || return 1
    cfg=$(printf 'services: {x: {image: x, env_file: ["%s/a", "%s/b"]}}\n' "${dir}" "${dir}" \
        | "${run[@]}" docker compose --env-file /dev/null -p x -f - config --format json 2> "${dir}/err") \
        || { _ENV_P_ERROR=$(<"${dir}/err"); return 1; }
    cat -- "${dir}/err" >&2 || return 1
    _ENV_P_VALUE=$(json_value ".services.x.environment[\$k]" "${cfg}" --arg k "${key}") || return 1
    _ENV_P_VALUE="${_ENV_P_VALUE//\$\$/\$}"
}

# What: reads the KEY= lines of $1; "must" dies on an error
# Why: one line is one setting, as the Admin UI reads it
# From: Issue #1683 | PR #2044
env_file_lines() {
    local line raw n=0 form='^[[:space:]]*(export[[:space:]]+)?([A-Za-z0-9_.-]+)[[:space:]]*[=:](.*)$'
    local open_double='^"([^"\\]|\\.)*\\?$' open_single=$'^\'([^\'\\\\]|\\\\.)*\\\\?$'
    _ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_LINE=() _ENV_P_ROW=() _ENV_P_ERROR=""
    _ENV_P_TEXT=()
    mapfile -t _ENV_P_TEXT < "$1" || _ENV_P_ERROR="cannot read the file"
    # What: a byte order mark is not part of the first key
    # Why: compose drops it; Windows editors write one
    # From: Issue #1683 | PR #2044
    (( ${#_ENV_P_TEXT[@]} == 0 )) || _ENV_P_TEXT[0]="${_ENV_P_TEXT[0]#$'\xef\xbb\xbf'}"
    for line in "${_ENV_P_TEXT[@]}"; do
        n=$((n + 1))
        [[ "${line}" =~ ${form} ]] || continue
        raw="${BASH_REMATCH[3]}"
        _ENV_P_KEY+=("${BASH_REMATCH[2]}")
        trim_blanks raw
        _ENV_P_RAW+=("${raw}") _ENV_P_LINE+=("${n}") _ENV_P_ROW+=("${_ENV_P_KEY[-1]}=${raw}")
        # What: rc 1 for a quote its line does not close
        # Why: compose takes the next lines into the value
        # From: Issue #1683 | PR #2044
        if [[ -z "${_ENV_P_ERROR}" && ( "${raw}" =~ ${open_double} || "${raw}" =~ ${open_single} ) ]]; then
            _ENV_P_ERROR="line ${n}: the quote of ${_ENV_P_KEY[-1]} does not end in its line"
        fi
    done
    [[ "${2:-}" != must || -z "${_ENV_P_ERROR}" ]] || die "Cannot read $1: ${_ENV_P_ERROR}."
    [[ -z "${_ENV_P_ERROR}" ]]
}

# What: _ENV_P_VALUE = value of line $1; $2 = prior file
# Why: only a $ or an escape needs compose, thus docker
# From: Issue #1683 | PR #2044
_env_line_value() {
    local raw="${_ENV_P_RAW[$1]}" quote
    quote="${raw:0:1}"
    [[ "${quote}" == [\"\'] ]] || quote=""
    if [[ ( "${raw}" == *'$'* && "${quote}" != "'" ) || ( "${raw}" == *"\\"* && -n "${quote}" ) ]]; then
        _env_compose_value "$1" "${2:-}" && return 0
        _ENV_P_ERROR="line ${_ENV_P_LINE[$1]}: docker compose cannot read the value of ${_ENV_P_KEY[$1]}${_ENV_P_ERROR:+: ${_ENV_P_ERROR}}"
        return 1
    fi
    if [[ -n "${quote}" ]]; then
        raw="${raw:1}"
        _ENV_P_VALUE="${raw%%"${quote}"*}"
    else
        _ENV_P_VALUE="${raw%% \#*}"
        trim_blanks _ENV_P_VALUE
    fi
}

# What: array $1 = env file $2, then its .local if any
# Why: compose takes a key from the later file; so do we
# From: Issue #1683 | PR #2044
env_files_into() {
    local -n _files_ref="$1"
    _files_ref=("$2")
    [[ ! -e "$2${OVERRIDE_SUFFIX}" ]] || _files_ref+=("$2${OVERRIDE_SUFFIX}")
}

# What: all lines of key $1; the one mode $3 picks, or -1
# Why: <file>.local wins; an empty later line can hide one
# From: Issue #1683 | PR #1858
env_key_statements() {
    local key="$1" env_file="$2" mode="$3" scope="${4:-}" f prior="" i error _ENV_P_FILE_ONLY=""
    _ENV_S_RAW=() _ENV_S_PICK=-1 _ENV_S_VALUE="" _ENV_S_ERROR=""
    local -a env_files
    env_files_into env_files "${env_file}"
    [[ "${scope}" != only ]] || _ENV_P_FILE_ONLY=1 env_files=("${env_file}")
    for f in "${env_files[@]}"; do
        [[ -e "${f}" ]] || continue
        env_file_lines "${f}" must
        for i in "${!_ENV_P_KEY[@]}"; do
            [[ "${_ENV_P_KEY[i]}" = "${key}" ]] || continue
            _ENV_S_RAW+=("${_ENV_P_RAW[i]}")
            error=""
            _env_line_value "${i}" "${prior}" || error="${f}: ${_ENV_P_ERROR}"
            [[ "${mode}" != nonempty || -n "${_ENV_P_VALUE}${error}" ]] || continue
            _ENV_S_PICK=$(( ${#_ENV_S_RAW[@]} - 1 )) _ENV_S_VALUE="${_ENV_P_VALUE}" _ENV_S_ERROR="${error}"
        done
        prior="${f}"
    done
}

# What: raw text of key $1: last, nonempty or exists (rc)
# Why: copies keep quotes and ${VAR}
# From: Issue #1683 | PR #1858
env_raw_assignments() {
    env_key_statements "$1" "$2" "$3" "${4:-}"
    [[ "$3" != exists ]] || return $(( ${#_ENV_S_RAW[@]} == 0 ))
    (( _ENV_S_PICK < 0 )) || printf '%s\n' "${_ENV_S_RAW[_ENV_S_PICK]}"
}

# What: the keys one env file assigns, each once, in order
# Why: a key can stand twice; a list must name it once
# From: Issue #1683 | PR #2017
env_file_keys() {
    local key
    local -A listed=()
    env_file_lines "$1" must
    for key in "${_ENV_P_KEY[@]}"; do
        [[ -z "${listed["${key}"]:-}" ]] || continue
        listed["${key}"]=1
        printf '%s\n' "${key}"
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
    env_key_statements "${key}" "${env_file}" "${mode}" "${scope}"
    [[ -z "${_ENV_S_ERROR}" ]] || die "Cannot read ${key} from ${_ENV_S_ERROR}."
    printf '%s' "${_ENV_S_VALUE}"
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

# What: one managed secret, made by its SOT generator
# Why: only a key of that list is redacted in log bundles
# From: Issue #1683 | PR #1858
generate_managed_secret() {
    local key="$1" owner="$2" row kind value="" chunk
    row=$(managed_secret_rows "${owner}" "${key}") || exit $?
    [[ "${row}" == "${key} "?* && "${row}" != *$'\n'* ]] \
        || die "SOT runtime.managed_secrets needs one ${owner} row for ${key}."
    kind="${row#"${key} "}"
    # What: alnum20: letters, digits of base64_32
    # Why: a UI password a person can type
    # From: Issue #1683 | PR #1858
    if [[ "${kind}" = alnum20 ]]; then
        while (( ${#value} < 20 )); do
            chunk=$(secret_generator_output "${key}" base64_32) || exit $?
            value+="${chunk//[^A-Za-z0-9]/}"
        done
        value="${value:0:20}"
    else
        value=$(secret_generator_output "${key}" "${kind}") || exit $?
    fi
    [[ -n "${value}" ]] || die "Generated empty secret for ${key}."
    printf '%s\n' "${value}"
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

# What: true if lock text $1 names a command of $2..
# Why: with_lock writes "<command> (pid N)" into a lock
# From: Issue #1683 | PR #2044
lock_names() {
    list_has "${1%% *}" "${@:2}"
}

# What: true while this run or its caller holds lock $1
# Why: a nested or exec'd setup.sh must not block itself
# From: Issue #1683 | PR #2044
holds_lock() {
    local holder lock="$1${LOCK_SUFFIX}" held="${LANCACHE_LOCKS_HELD:-}"
    list_has "$1" "${held//:/$'\n'}" || return 1
    # What: with $2: only if another command holds it
    # Why: a command handed to other code is still itself
    # From: Issue #1683 | PR #2044
    [[ -n "${2:-}" ]] || return 0
    holder=$(<"${lock}") || die "Cannot read ${lock} (exit $?)."
    ! lock_names "${holder}" "$2"
}

# What: $2.. under the lock of file $1; no command: keeps it
# Why: two writers at once would lose one change
# From: Issue #1683 | PR #2017
with_lock() {
    local try=0 file lock fd holder told="" before="${LANCACHE_LOCKS_HELD:-}" start=${SECONDS} rc=0
    if [[ "$1" = --try ]]; then
        try=1
        shift
    fi
    file="$1" lock="$1${LOCK_SUFFIX}"
    shift
    if holds_lock "${file}"; then
        "$@"
        return
    fi
    command_available flock || die "flock is missing; run: ${SETUP_SH} install-requirements"
    # What: the helper reads no stdin
    # Why: the caller's stdin holds the file to write
    # From: Issue #1683 | PR #2017
    [[ -n "${_ENV_LOCK_WAIT:-}" ]] || _ENV_LOCK_WAIT=$(prod_env_default ENV_LOCK_WAIT_SECONDS </dev/null) || exit $?
    exec {fd}>>"${lock}" || die "Cannot open ${lock} (exit $?)."
    until flock -w 1 "${fd}"; do
        holder=$(<"${lock}") || exit $?
        # What: waits for a tick or start, else the SOT time
        # Why: both end soon; a second update must stop
        # From: Issue #1683 | PR #2017
        if [[ "${try}" = 0 ]] && { lock_names "${holder}" converge-tick compose \
            || [[ -z "${holder}" && $((SECONDS - start)) -lt "${_ENV_LOCK_WAIT}" ]]; }; then
            [[ -z "${holder}" || -n "${told}" ]] || print_ok "Waiting for: ${holder}" >&2
            told="${holder}"
            continue
        fi
        exec {fd}>&-
        holder="${holder:-another writer (the Admin UI)}"
        [[ "${try}" = 0 ]] \
            || { print_skip "${lock} is held by: ${holder}"; return 1; }
        die "${lock} is held by: ${holder}. Wait for it to end, then run setup.sh${setup_command:+ ${setup_command}} again."
    done
    LANCACHE_LOCKS_HELD="${before}:${file}"
    # What: a lock kept to the end names its run
    # Why: a refused or waiting run says who works
    # From: Issue #1683 | PR #2017
    if (( $# == 0 )); then
        printf '%s (pid %s)\n' "${setup_command}" "$$" > "${lock}" || die "Failed to write ${lock} (exit $?)."
        export LANCACHE_LOCKS_HELD LANCACHE_LOCK_FD="${fd}"
        return 0
    fi
    "$@" || rc=$?
    LANCACHE_LOCKS_HELD="${before}"
    exec {fd}>&-
    return "${rc}"
}

# What: rows KEY=raw (set) or KEY (remove) into file $1
# Why: one write path; the file changes once or not at all
# From: Issue #1683 | PR #2017
env_keys_write() {
    with_lock "$1" env_keys_write_locked "$@"
}

# What: the write itself; with_lock holds the lock
# Why: no other writer may come between read and write
# From: Issue #1683 | PR #2017
env_keys_write_locked() {
    local env_file="$1" row key i line
    local -A rows=() lines=() old=() placed=()
    local -a changed=() key_lines=()
    shift
    for row in "$@"; do
        key="${row%%=*}"
        [[ "${row}" != *=* ]] || validate_env_assignment "${key}" "${row#*=}"
        rows["${key}"]="${row}"
    done
    _ENV_P_TEXT=() _ENV_P_KEY=()
    if [[ -e "${env_file}" ]]; then
        env_file_lines "${env_file}" || die "Cannot change ${env_file}: ${_ENV_P_ERROR}; it was not changed."
    fi
    for i in "${!_ENV_P_KEY[@]}"; do
        key="${_ENV_P_KEY[i]}"
        [[ -n "${rows["${key}"]:-}" ]] || continue
        lines["${key}"]+=" $((_ENV_P_LINE[i] - 1))" old["${key}"]="${_ENV_P_ROW[i]}"
    done
    # What: one line with the wanted text stays as it is
    # Why: a repeated run must not write the file again
    # From: Issue #1683 | PR #2044
    for key in "${!rows[@]}"; do
        row="${rows["${key}"]}"
        [[ "${row}" == *=* || -n "${old["${key}"]:-}" ]] || continue
        [[ "${lines["${key}"]:-}" != " "*" "* && "${old["${key}"]:-}" = "${row}" ]] || changed+=("${key}")
    done
    (( ${#changed[@]} > 0 )) || return 0
    for key in "${changed[@]}"; do
        row="${rows["${key}"]}"
        list_items_into key_lines "${lines["${key}"]:-}"
        for line in "${key_lines[@]}"; do
            if [[ "${row}" == *=* && -z "${placed["${key}"]:-}" ]]; then
                _ENV_P_TEXT[line]="${row}" placed["${key}"]=1
            else
                unset "_ENV_P_TEXT[line]"
            fi
        done
    done
    # What: new keys go to the end, in the given order
    # Why: the rows come in the order the caller chose
    # From: Issue #1683 | PR #2044
    for row in "$@"; do
        key="${row%%=*}"
        [[ "${row}" == *=* && -z "${lines["${key}"]:-}${placed["${key}"]:-}" ]] || continue
        _ENV_P_TEXT+=("${rows["${key}"]}") placed["${key}"]=1
    done
    { (( ${#_ENV_P_TEXT[@]} == 0 )) || printf '%s\n' "${_ENV_P_TEXT[@]}"; } | write_file_atomically "${env_file}" || exit $?
}

# What: dies when <file>.local sets key $1, unless to $3
# Why: its value wins; a write would change nothing
# From: Issue #1683 | PR #2020
die_if_env_local_sets() {
    local key="$1" env_file="$2" value
    env_raw_assignments "${key}" "${env_file}${OVERRIDE_SUFFIX}" exists only || return 0
    if (( $# > 2 )); then
        value=$(get_env_var "${key}" "${env_file}") || exit $?
        [[ "${value}" != "$3" ]] || return 0
    fi
    die "${env_file}${OVERRIDE_SUFFIX} sets ${key}, which wins over ${env_file}. Remove that line, then run setup.sh${setup_command:+ ${setup_command}} again; nothing was changed."
}

# What: sets KEY=VALUE after validating its characters
# Why: a metacharacter would change the value compose reads
# From: Issue #1683 | PR #1858
set_env_key() {
    local key="$1" value="$2" env_file="$3"
    validate_env_value "${key}" "${value}"
    env_keys_write "${env_file}" "${key}=${value}"
}

# What: row KEY=value, or only KEY at the default $3
# Why: .env never repeats a default; a missing key means it
# From: Issue #1683 | PR #2044
env_row_unless_default() {
    [[ "$2" = "$3" ]] && printf '%s\n' "$1" || printf '%s=%s\n' "$1" "$2"
}

# What: stores $1=$2 in file $4, or drops it at default $3
# Why: env_keys_write takes a row without "=" as a removal
# From: Issue #1683 | PR #2044
set_env_key_unless_default() {
    local row
    validate_env_value "$1" "$2"
    row=$(env_row_unless_default "$1" "$2" "$3") || exit $?
    env_keys_write "$4" "${row}"
}

# What: dies on a bad .env key or a line break in a value
# Why: a broken line would change the lines after it, too
# From: Issue #1683 | PR #1858
validate_env_assignment() {
    local key="$1" assignment_value="$2"
    is_env_name "${key}" || die "Invalid .env key: ${key}"
    ! has_line_break "${assignment_value}" \
        || die "${key} contains a line break and cannot be copied into .env."
    # What: a stray quote is refused
    # Why: it would swallow the lines below it
    # From: Issue #1683 | PR #2044
    env_file_lines /dev/stdin <<< "${key}=${assignment_value}" \
        || die "${key} does not read back as one .env value and cannot be copied into .env."
}

# What: fills an absent or empty key from $4 or key $5
# Why: an update fills gaps, never a value the user set
# From: Issue #1683 | PR #1858
env_key_fill() {
    local key="$1" env_file="$2" when="$3" value="$4" source="${5:-}" existing
    validate_env_value "${key}" "${value}"
    # What: a key the .local file sets is no gap to fill
    # Why: it wins over .env; a fill there would do nothing
    # From: Issue #1683 | PR #2044
    if [[ -e "${env_file}${OVERRIDE_SUFFIX}" ]]; then
        if [[ "${when}" = absent ]] && env_raw_assignments "${key}" "${env_file}${OVERRIDE_SUFFIX}" exists only; then
            return 0
        fi
        existing=$(env_raw_assignments "${key}" "${env_file}${OVERRIDE_SUFFIX}" nonempty only) || exit $?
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
            env_keys_write "${env_file}" "${key}=${existing}" || return $?
            return 0
        fi
    fi
    if [[ -n "${source}" ]]; then
        # What: a renamed key takes the old key's raw text
        # Why: quoting and ${VAR} survive; no empty key
        # From: Issue #1683 | PR #1858
        existing=$(env_raw_assignments "${source}" "${env_file}" nonempty only) || exit $?
        if [[ -n "${existing}" ]]; then
            env_keys_write "${env_file}" "${key}=${existing}" || return $?
        elif [[ -n "${value}" ]] || env_raw_assignments "${key}" "${env_file}" exists only; then
            set_env_key "${key}" "${value}" "${env_file}" || return $?
        fi
        return 0
    fi
    env_keys_write "${env_file}" "${key}=${value}"
}

# What: renamed .env keys: add, move or warn
# Why: add keeps a rollback's old compose working
# From: Issue #1683 | PR #1912
env_key_or_old_name() {
    local env_file="$1" mode="$2" pair
    for pair in IP_HTTP:IP_STANDARD IP_HTTPS:IP_SSL HTTPS_ENABLED:SSL_ENABLED \
        PDNS_DIR:PDNS_STANDARD_DIR; do
        # What: an old name in <env>.local is only reported
        # Why: that file belongs to the operator
        # From: Issue #1683 | PR #2017
        if [[ "${mode}" = warn ]]; then
            ! env_raw_assignments "${pair#*:}" "${env_file}${OVERRIDE_SUFFIX}" exists only \
                || print_warn "${env_file}${OVERRIDE_SUFFIX} sets the old name ${pair#*:}, which no container reads. Rename it to ${pair%%:*} there; setup.sh never writes that file."
            continue
        fi
        env_key_fill "${pair%%:*}" "${env_file}" empty "" "${pair#*:}" || return $?
        [[ "${mode}" = add ]] || env_keys_write "${env_file}" "${pair#*:}" || return $?
    done
}

# What: the legacy path of state child $1, or the root
# Why: old data must be found where 1.x left it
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
    # From: Issue #1683 | PR #2044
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
    local existing_assignment row

    existing_assignment=$(env_raw_assignments "${key}" "${env_file}" nonempty only) || exit $?
    if [[ -n "${existing_assignment}" ]]; then
        row=$(env_row_unless_default "${key}" "${existing_assignment}" "${derived_path}") || exit $?
        if [[ "${row}" != *=* ]]; then
            env_keys_write "${env_file}" "${row}" || return $?
            return 0
        elif [[ "${existing_assignment}" == *'$'* ]] || is_absolute_path "${existing_assignment}"; then
            env_keys_write "${env_file}" "${key}=${existing_assignment}" || return $?
            return 0
        fi
        # What: a broken value (e.g. 50) is dropped as unset
        # Why: compose reads a bare word as a volume
        # From: Issue #1683 | PR #1858
        env_keys_write "${env_file}" "${key}" || return $?
    fi

    # What: leaves optional keys absent at the derived root
    # Why: a later LANCACHE_STATE_DIR change still applies
    # From: Issue #1683 | PR #1858
    set_env_key_unless_default "${key}" "${desired_path}" "${derived_path}" "${env_file}"
}

# What: drops a set number that its rule refuses
# Why: the build-manifest.yml default then applies
# From: Issue #1683 | PR #2020
drop_invalid_number() {
    local why=""
    local -A number=()
    number["$1"]=$(get_env_var "$1" "$2" last only) || exit $?
    [[ -n "${number["$1"]}" ]] && ! setting_passes number "$1" why || return 0
    env_keys_write "$2" "$1" || exit $?
    print_warn "$1: ${why}; removed, the build-manifest.yml default applies"
}

# What: true when path $1 ends in the prod stack dir
# Why: role, name and state root follow from this one rule
# From: Issue #1683 | PR #2044
is_prod_stack_path() {
    [[ "/${1%/}" = */"${PROD_STACK_REL}" ]]
}

# What: an install's state root: env, own dir, legacy, SOT
# Why: a wrong root would hide existing zones and cache
# From: Issue #1683 | PR #1858
install_state_root() {
    local install_dir="$1" env_file="$2" state legacy_root
    state=$(get_env_var LANCACHE_STATE_DIR "${env_file}") || exit $?
    [[ -z "${state}" ]] || { printf '%s\n' "${state}"; return 0; }
    # What: deploy/prod keeps state outside the checkout
    # Why: state must not live in the Git checkout, any role
    # From: Issue #1683 | PR #2020
    if is_prod_stack_path "${install_dir}"; then
        state=$(prod_env_default LANCACHE_STATE_DIR) || exit $?
        is_absolute_path "${state}" \
            || die "The SOT runtime default LANCACHE_STATE_DIR is no absolute path: ${state}"
    else
        state="${install_dir}"
    fi
    # What: v0.3 and a secondary keep their own dir
    # Why: their state is never in the legacy root
    # From: Issue #1683 | PR #1858
    if install_dir_is v0.3 "${install_dir}" || install_dir_is secondary "${install_dir}"; then
        printf '%s\n' "${state}"
        return 0
    fi
    legacy_root=$(legacy_state_path) || exit $?
    legacy_dir_or_default "${legacy_root}" "${state}"
}

# What: the settings dir of a secondary with stack dir $1
# Why: a channel switch then swaps code, never settings
# From: Issue #1683 | PR #2017
secondary_settings_dir() {
    local dir="${1%/}" code root
    code=$(stack_code_dir "${dir}") || exit $?
    root="${code%/*}"
    # What: the state root, also inside an unpacked backup
    # Why: restore reads the archived stack the same way
    # From: Issue #1683 | PR #2017
    if [[ "${code}" != "${dir}" && ! -e "${root}/${SECONDARY_SETTINGS_NAME}/docker-compose.yml" ]] \
        && { [[ "${root}" = */"${DEFAULT_INSTALL_DIR#/}" ]] || is_channel_root_dir "${root}/"; }; then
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
# From: Issue #1683 | PR #2044
has_settings_file() {
    [[ -f "$1/.env" || -f "$1/.env${OVERRIDE_SUFFIX}" ]]
}

# What: the stack dir whose settings dir is $1
# Why: state paths and compose belong to the stack dir
# From: Issue #1683 | PR #2017
stack_dir_of_settings() {
    local dir="${1%/}" stack settings
    stack=$(channel_active_stack "${dir%/*}") || exit $?
    if [[ "${dir##*/}" = "${SECONDARY_SETTINGS_NAME}" ]]; then
        settings=$(stack_settings_dir "${stack}") || exit $?
        if [[ "${settings}" = "${dir}" ]]; then
            dir="${stack}"
        fi
    fi
    printf '%s\n' "${dir}"
}

# What: dir $2 has role $1: prod, secondary or v0.3
# Why: a command for one role would damage the other
# From: Issue #1683 | PR #1858
install_dir_is() {
    local role="$1" dir="${2%/}" found=none settings stored_secondary=0
    settings=$(stack_settings_dir "${dir}") || exit $?
    ! env_is_secondary "${settings}/.env" || stored_secondary=1
    # What: deploy/prod is the primary unless stored else
    # Why: a hand-set LISTEN_IP must not change its role
    # From: Issue #1683 | PR #2017
    if is_prod_stack_path "${dir}"; then
        found=prod
        [[ "${stored_secondary}" = 0 ]] || found=secondary
    elif [[ "${stored_secondary}" = 1 ]] || env_raw_assignments LISTEN_IP "${settings}/.env" exists only; then
        found=secondary
    elif [[ -f "${dir}/docker-compose.yml" ]]; then
        found=v0.3
    fi
    [[ "${found}" = "${role}" ]]
}

# What: true when .env $1 stores the role of a secondary
# Why: .env.local must not change the role
# From: Issue #1683 | PR #2020
env_is_secondary() {
    local stored secondary
    stored=$(get_env_var DNS_REPLICATION_ROLE "$1" last only) || exit $?
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    [[ "${stored}" = "${secondary}" ]]
}

# What: the code dir of stack dir $1, links kept
# Why: commands and units go on naming the link current
# From: Issue #1683 | PR #2044
stack_code_dir() {
    printf '%s\n' "${1%/"${PROD_STACK_REL}"}"
}

# What: true when git tracks the file $2 of stack dir $1
# Why: a write or a delete would block git; an error stops
# From: Issue #1683 | PR #2044
git_tracks_file() {
    local tracked code
    code=$(stack_code_dir "$1") || exit $?
    [[ -e "${code}/.git" ]] || return 1
    tracked=$(git -C "$1" ls-files -- "$2") \
        || die "Failed to read the git index of $1 (exit $?)."
    [[ -n "${tracked}" ]]
}

# What: the archived settings $1/.env fit a tracked $2/.env
# Why: restore must not overwrite the template git tracks
# From: Issue #1683 | PR #2044
keep_tracked_env() {
    local template
    [[ -f "$1/.env" ]] && git_tracks_file "$2" .env || return 0
    if [[ ! -e "$1/.env${OVERRIDE_SUFFIX}" ]]; then
        mv -- "$1/.env" "$1/.env${OVERRIDE_SUFFIX}" || die "Failed to rename the unpacked .env (exit $?); nothing was restored."
        print_warn "Git tracks $2/.env; the settings of the backup go to $2/.env${OVERRIDE_SUFFIX}."
        return
    fi
    work_path template
    git -C "$2" show HEAD:./.env > "${template}" || die "Failed to read $2/.env from git (exit $?); nothing was restored."
    if yes_no_or_die "the unpacked .env" cmp -s -- "${template}" "$1/.env"; then
        rm -f -- "$1/.env" || die "Failed to remove the unpacked .env (exit $?); nothing was restored."
    else
        die "Git tracks $2/.env, and the backup has its own .env and .env${OVERRIDE_SUFFIX}. Run setup.sh update $2 first, then restore. Nothing was restored."
    fi
}

# What: true if only $1.local holds the settings of $1
# Why: a v0.4.0 install can have no .env
# From: Issue #1683 | PR #2044
is_lone_env_local() {
    [[ -f "$1${OVERRIDE_SUFFIX}" && ! -e "$1" ]]
}

# What: the settings file of stack dir $1; $2 = write
# Why: setup.sh and the ui write it; .env.local overrides
# From: Issue #1683 | PR #2017
runtime_env_file_for_install_dir() {
    local env_file
    env_file=$(stack_settings_dir "$1") || exit $?
    env_file="${env_file}/.env"
    # What: a lone .env.local holds the settings
    # Why: only a command that writes may rename it
    # From: Issue #1683 | PR #2017
    if [[ "${2:-}" = write ]] && is_lone_env_local "${env_file}"; then
        with_lock "${env_file}" _rename_lone_env_local_locked "${env_file}" || exit $?
    fi
    if is_lone_env_local "${env_file}"; then
        printf '%s\n' "${env_file}${OVERRIDE_SUFFIX}"
        return 0
    fi
    # What: next to a .env git tracks, .env.local counts
    # Why: a v0.3 .env is a git template; a write blocks git
    # From: Issue #1683 | PR #2020
    if [[ -f "${env_file}${OVERRIDE_SUFFIX}" ]] && git_tracks_file "$1" .env; then
        env_file="${env_file}${OVERRIDE_SUFFIX}"
    fi
    printf '%s\n' "${env_file}"
}

# What: renames $1.local to $1 while $1 does not exist
# Why: under the lock the Admin UI cannot write it first
# From: Issue #1683 | PR #2044
_rename_lone_env_local_locked() {
    local env_file="$1"
    [[ ! -e "${env_file}" ]] || return 0
    mv -- "${env_file}${OVERRIDE_SUFFIX}" "${env_file}" \
        || die "Failed to rename ${env_file}${OVERRIDE_SUFFIX} to ${env_file} (exit $?)."
    print_warn "Renamed ${env_file}${OVERRIDE_SUFFIX} to ${env_file}: .env holds the settings, a new .env${OVERRIDE_SUFFIX} only overrides single keys." >&2
}

# What: names the keys <file>.local overrides
# Why: a forgotten test override must stay visible
# From: Issue #1683 | PR #2017
note_env_overrides() {
    local env_file="$1" keys
    [[ -f "${env_file}${OVERRIDE_SUFFIX}" ]] || return 0
    keys=$(env_file_keys "${env_file}${OVERRIDE_SUFFIX}") || exit $?
    keys=$(lines_joined ' ' "${keys}") || exit $?
    print_warn "${env_file}${OVERRIDE_SUFFIX} overrides ${keys:-no key} of ${env_file}; delete it to run with ${env_file} alone."
    env_key_or_old_name "${env_file}" warn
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
    local install_dir="$1" env_file="$2" real rows state override existing profiles settings
    local -a files=() sot_env=() env_files=() role_env=()
    shift 2
    # What: compose gets the real path, not the link
    # Why: labels and bind sources name one dir per stack
    # From: Issue #1683 | PR #2017
    real=$(realpath -e -- "${install_dir}") || exit $?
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
    state=$(install_state_root "${install_dir}" "${env_file}") || exit $?
    # What: a relative data folder is an error, no abort
    # Why: compose takes it for a volume; debug must go on
    # From: Issue #1683 | PR #2044
    if ! is_absolute_path "${state}" && ! install_dir_is v0.3 "${install_dir}"; then
        print_error "LANCACHE_STATE_DIR=${state} in ${env_file} is no absolute path. Correct it, then run setup.sh again."
        return 1
    fi
    rows=$(sot_compose_env "${env_file}" "${state}") || exit $?
    mapfile -t sot_env <<< "${rows}" || return $?
    env_files_into env_files "${env_file}"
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
    env "${STACK_COMPOSE_UNSET_NAMES[@]/#/-u}" \
        "${sot_env[@]}" "${role_env[@]}" COMPOSE_PROFILES="${profiles}" docker compose "${env_files[@]/#/--env-file=}" "${files[@]}" "$@"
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
# Why: the compose files and overrides decide what runs
# From: Issue #1683 | PR #2017
stack_services_into() {
    local -n _stack_services_ref="$1"
    local list
    list=$(stack_compose "$2" "$3" config --services) || return $?
    mapfile -t _stack_services_ref <<< "${list}"
}

# What: prints one entry of dir $1, nothing when empty
# Why: hidden files count as content, too
# From: Issue #1683 | PR #2017
dir_first_entry() {
    find -H "$1" -mindepth 1 -maxdepth 1 "${@:2}" -print -quit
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
# From: Issue #1683 | PR #2044
sot_list_keys() {
    local rows
    rows=$(lancache_sot_list "$1" runtime) || exit $?
    awk '{ print $1 }' <<< "${rows}"
}

# What: a state key's dir: its value, else root/subdir
# Why: install, backup and compose must find the same dir
# From: Issue #1683 | PR #1858
prod_state_dir_for_key() {
    local key="$1" env_file="$2" state="${3:-}" dir="" sub role_sub stack_dir
    [[ -z "${env_file}" ]] || dir=$(get_env_var "${key}" "${env_file}") || exit $?
    if [[ -z "${dir}" ]]; then
        if [[ -n "${env_file}" && -z "${state}" ]]; then
            stack_dir=$(stack_dir_of_settings "${env_file%/*}") || exit $?
            state=$(install_state_root "${stack_dir}" "${env_file}") || exit $?
        fi
        [[ -n "${state}" ]] || die "No LANCACHE_STATE_DIR for ${key} (env file: ${env_file:-none})."
        sub=$(prod_state_subdir "${key}") || exit $?
        dir="${state}/${sub}"
        role_sub=$(prod_state_role_sub "${key}" "${env_file}") || exit $?
        # What: old flat data stays put; plain: no look
        # Why: a new default must not hide old zones.
        # From: Issue #1683 | PR #2020
        if [[ -z "${role_sub}" || "${4:-}" = plain || -d "${dir}${role_sub}" ]] || ! legacy_dir_holds_data "${dir}"; then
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
    make_dir "${dest}"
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
                copy_with_attributes --content "${f}" "${dest}/${to}"
            fi
            # What: the serial counter is not compared
            # Why: the CA moves it on with each new cert
            # From: Issue #1683 | PR #1858
            [[ "${f##*/}" != ca.srl ]] || continue
            yes_no_or_die "${dest}/${to}" cmp -- "${f}" "${dest}/${to}" \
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
    local dir out active given
    # What: no dir given means the default one
    # Why: every command takes an empty dir the same way
    # From: Issue #1683 | PR #2044
    given="${1:-${DEFAULT_INSTALL_DIR}}"
    dir=$(realpath -m -- "${given}") || die "Cannot resolve the path ${given} (exit $?)."
    active=$(channel_active_stack "${dir}") || exit $?
    # What: <root>/current wins over an old root checkout
    # Why: after a move, the old code must not run again
    # From: Issue #1683 | PR #1858
    if [[ ! -f "${dir}/docker-compose.yml" && -f "${active}/docker-compose.yml" ]]; then
        out="${active}"
    elif [[ ! -f "${dir}/docker-compose.yml" && -f "${dir}/${PROD_COMPOSE_REL}" ]]; then
        out="${dir}/${PROD_STACK_REL}"
    elif [[ ! -f "${dir}/docker-compose.yml" ]]; then
        out=$(stack_dir_of_settings "${dir}") || exit $?
    else
        out="${dir}"
    fi
    realpath -m -- "${out}" || die "Cannot resolve the path ${out} (exit $?)."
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

# What: writes the host services; $2 start or boot: turns on
# Why: the stack must start at boot and repair its drift
# From: Issue #1683 | PR #2044
write_lancache_host_services() {
    local stack_dir="$1" turn="${2:-}" manager setup_sh env_file unit_name active command
    manager=$(host_service_manager) || exit $?
    # What: the units of the active stack name the link
    # Why: a channel switch then needs no new units
    # From: Issue #1683 | PR #2044
    active=$(channel_active_stack) || exit $?
    [[ ! "${stack_dir}" -ef "${active}" ]] || stack_dir="${active}"
    setup_sh=$(unit_setup_sh "${stack_dir}") || exit $?
    HOST_SERVICES_AVAILABLE=1
    case "${manager}" in
        systemd) write_lancache_systemd_units "${stack_dir}" ;;
        openrc) write_lancache_openrc_services "${stack_dir}" ;;
        *)
            HOST_SERVICES_AVAILABLE=0
            print_warn "Neither systemd nor OpenRC found — host services were not written."
            command=$(stack_start_command "${stack_dir}" "${setup_sh}") || exit $?
            print_warn "Start the stack after a reboot with: ${command}"
            print_warn "Run the same command after a change of the LAN IP or the UI port in the Admin UI, and setup.sh update by hand: nothing here applies them on a schedule."
            ;;
    esac
    [[ -n "${turn}" ]] || return 0
    env_file=$(runtime_env_file_for_install_dir "${stack_dir}") || exit $?
    if [[ "${turn}" = boot ]]; then
        start_stack_later "${stack_dir}" "${env_file}"
    elif [[ "${HOST_SERVICES_AVAILABLE}" = 1 ]]; then
        start_stack_units
        reconcile_auto_update_timer_state "${env_file}"
        host_unit_enabled "${AUTO_UPDATE_TIMER_UNIT}" || return 0
        unit_name=$(host_unit_name "${AUTO_UPDATE_TIMER_UNIT}") || exit $?
        print_ok "${unit_name} enabled (scheduled automatic updates)"
    fi
}

# What: writes the units of this stack in the current form
# Why: an update can change the text of the units
# From: Issue #1683 | PR #2017
refresh_host_services() {
    local owner="" enabled=0
    own_stack_unit_into owner "$1"
    [[ -n "${owner}" ]] || return 0
    ! host_unit_enabled "${STACK_UNIT}" || enabled=1
    write_lancache_host_services "${owner}"
    [[ "${enabled}" = 0 ]] || host_unit_action "${STACK_UNIT}" enable
}

# What: sets $1 to the dir of the stack unit if it is dir $2
# Why: the unit may belong to another install on this host
# From: Issue #1683 | PR #2044
own_stack_unit_into() {
    local -n _owner_ref="$1"
    local unit_dir
    unit_dir=$(stack_unit_install_dir) || exit $?
    [[ -z "${unit_dir}" || ! "${unit_dir}" -ef "$2" ]] || _owner_ref="${unit_dir}"
}

# What: starts a stopped timer; one that is off is named
# Why: v0.4.0 leaves it off; without it no drift is repaired
# From: Issue #1683 | PR #2044
revive_convergence() {
    local owner="" unit="${CONVERGE_TIMER_UNIT}" command
    own_stack_unit_into owner "$1"
    [[ -n "${owner}" ]] || return 0
    host_unit_enabled "${STACK_UNIT}" || return 0
    host_unit_exists "${unit}" || return 0
    if ! host_unit_enabled "${unit}"; then
        command=$(convergence_on_command) || exit $?
        print_warn "The convergence timer is off, so nothing repairs a stopped container. If you did not turn it off yourself, run: ${command}"
    elif ! host_unit_active "${unit}"; then
        host_unit_action "${unit}" start
        print_ok "The convergence timer runs again"
    fi
}

# What: the command that turns the convergence timer on
# Why: every hint about a timer that is off prints this one
# From: Issue #1683 | PR #2044
convergence_on_command() {
    local enable start
    enable=$(host_unit_command "${CONVERGE_TIMER_UNIT}" enable) || exit $?
    start=$(host_unit_command "${CONVERGE_TIMER_UNIT}" start) || exit $?
    printf '%s && %s\n' "${enable}" "${start}"
}

# What: words that start or stop ($3) dir $2 by setup.sh $1
# Why: hints and units share them; each quotes its own way
# From: Issue #1683 | PR #2044
stack_command_words() {
    local action="up -d"
    [[ "$3" = start ]] || action=down
    printf '%s compose %s %s\n' "$1" "$2" "${action}"
}

# What: the command that starts stack dir $1 by setup.sh $2
# Why: every hint names the same one, with quoted paths
# From: Issue #1683 | PR #2044
stack_start_command() {
    local setup_sh dir
    printf -v setup_sh '%q' "${2:-${SETUP_SH}}"
    printf -v dir '%q' "$1"
    stack_command_words "${setup_sh}" "${dir}" start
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
# From: Issue #1683 | PR #2044
start_stack_later() {
    local install_dir="$1" env_file="$2" unit command
    local -a units=("${STACK_UNITS[@]}")
    if [[ "${HOST_SERVICES_AVAILABLE}" != 1 ]]; then
        command=$(stack_start_command "${install_dir}") || exit $?
        printf "\n  Not started. Start later with: %s\n\n" "${command}"
        return 0
    fi
    enable_stack_units
    reconcile_auto_update_timer_state "${env_file}" enable
    ! host_unit_enabled "${AUTO_UPDATE_TIMER_UNIT}" || units+=("${AUTO_UPDATE_TIMER_UNIT}")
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
}

# What: the install dir the host's stack service runs
# Why: the unit may belong to another install on this host
# From: Issue #1683 | PR #2017
stack_unit_install_dir() {
    local init_file out rc=0 words
    host_unit_exists "${STACK_UNIT}" || return 0
    case "$(host_service_manager)" in
        systemd)
            out=$(systemctl show -p WorkingDirectory --value "${STACK_UNIT}" 2>&1) || rc=$?
            [[ "${rc}" -eq 0 ]] || die "Failed to read the directory of ${STACK_UNIT} (exit ${rc}): ${out}"
            [[ -z "${out}" ]] || printf '%s\n' "${out}"
            ;;
        openrc)
            init_file=$(openrc_init_file "${STACK_UNIT}") || exit $?
            words=$(stack_command_words '.*' '\(.*\)' start) || exit $?
            sed -n "s/^[[:space:]]${words}\$/\\1/"';t found;d;:found;s/\\\(.\)/\1/g;p' "${init_file}" \
                || die "Failed to read ${init_file} (exit $?)."
            ;;
        *) ;;
    esac
}

# What: the setup.sh of the code that stack dir $1 is in
# Why: current may leave the channel dir this run comes from
# From: Issue #1683 | PR #2017
unit_setup_sh() {
    local root
    root=$(stack_code_dir "$1") || exit $?
    [[ "${root}" != "$1" ]] || root="${SCRIPT_DIR}"
    printf '%s/setup.sh\n' "${root}"
}

# What: $1 for a unit: argument, or $2 program or line
# Why: systemd reads %, $ and spaces by the kind of value
# From: Issue #1683 | PR #2017
systemd_word() {
    local word="${1//%/%%}"
    # What: WorkingDirectory= takes the rest of the line
    # Why: quotes would become part of the path
    # From: Issue #1683 | PR #2017
    if [[ "${2:-}" = line ]]; then
        printf '%s\n' "${word}"
        return 0
    fi
    # What: $$ is a dollar sign in arguments only
    # Why: systemd expands no variable in the program path
    # From: Issue #1683 | PR #2017
    [[ "${2:-}" = program ]] || word="${word//\$/\$\$}"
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
    local stack_dir="$1" setup_sh defaults log_dir stop_seconds start_words stop_words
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
    start_words=$(stack_command_words "${setup_sh}" "${stack_dir}" start) || exit $?
    stop_words=$(stack_command_words "${setup_sh}" "${stack_dir}" stop) || exit $?
    # What: "stop" notes when Docker stops along with it
    # Why: the tick then starts the stack again with Docker
    # From: Issue #1683 | PR #2044
    init_file=$(openrc_init_file "${STACK_UNIT}") || exit $?
    write_file_atomically "${init_file}" 0755 <<EOF || exit $?
#!/sbin/openrc-run
description="LanCache-NG"

depend() {
	need ${DOCKER_UNIT%.*}
}

start() {
	ebegin "Starting LanCache-NG"
	${start_words}
	eend \$?
}

start_post() {
	rm -f ${STACK_STOPPED_BY_DOCKER}
}

stop() {
	ebegin "Stopping LanCache-NG"
	if service_stopping ${DOCKER_UNIT%.*}; then
		mkdir -p ${STACK_STOPPED_BY_DOCKER%/*} && : > ${STACK_STOPPED_BY_DOCKER}
	fi
	${stop_words}
	eend \$?
}
EOF
    # What: one init script per job, named by its unit
    # Why: supervise-daemon runs one process per service
    # From: Issue #1683 | PR #1858
    for job in "converge ${CONVERGE_TIMER_UNIT}" "auto-update ${AUTO_UPDATE_TIMER_UNIT}"; do
        init_file=$(openrc_init_file "${job#* }") || exit $?
        name="${init_file##*/}" job="${job%% *}"
        write_file_atomically "${init_file}" 0755 <<EOF || exit $?
#!/sbin/openrc-run
description="LanCache-NG ${job} loop"
supervisor=supervise-daemon
command="${setup_sh}"
command_args="openrc-loop ${job} ${stack_dir}"
output_log="${log_dir}/${name}.log"
error_log="${log_dir}/${name}.log"
retry="TERM/${stop_seconds}/KILL/5"

depend() {
	after ${DOCKER_UNIT%.*}
}
EOF
    done
}

# What: writes the lancache systemd units
# Why: compose needs Docker, so the units start after it
# From: Issue #1683 | PR #1858
write_lancache_systemd_units() {
    local stack_dir="$1" setup_sh unit_dir start_words stop_words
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
    local work_dir
    work_dir=$(systemd_word "${stack_dir}" line) || exit $?
    setup_sh=$(systemd_word "${setup_sh}" program) || exit $?
    stack_dir=$(systemd_word "${stack_dir}") || exit $?
    start_words=$(stack_command_words "${setup_sh}" "${stack_dir}" start) || exit $?
    stop_words=$(stack_command_words "${setup_sh}" "${stack_dir}" stop) || exit $?
    write_file_atomically "${unit_dir}/${STACK_UNIT}" 0644 <<EOF || exit $?
[Unit]
Description=LanCache-NG
After=${docker_unit}
Requires=${docker_unit}

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=${work_dir}
ExecStart=${start_words}
ExecStop=${stop_words}
Restart=on-failure
RestartSec=${restart_seconds}

[Install]
WantedBy=multi-user.target ${docker_unit}
EOF
    # What: one convergence run per start
    # Why: systemd never starts a oneshot that still runs
    # From: Issue #819
    write_file_atomically "${unit_dir}/${CONVERGE_SERVICE_UNIT}" 0644 <<EOF || exit $?
[Unit]
Description=LanCache-NG Convergence Check
After=${docker_unit}

[Service]
Type=oneshot
WorkingDirectory=${work_dir}
ExecStart=${setup_sh} converge-tick ${stack_dir}
EOF
    write_file_atomically "${unit_dir}/${CONVERGE_TIMER_UNIT}" 0644 <<EOF || exit $?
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
    write_file_atomically "${unit_dir}/${AUTO_UPDATE_SERVICE_UNIT}" 0644 <<EOF || exit $?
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
    write_file_atomically "${unit_dir}/${AUTO_UPDATE_TIMER_UNIT}" 0644 <<EOF || exit $?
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
# From: Issue #1683 | PR #2044
yes_no_or_die() {
    local _yn_what="$1" _yn_rc=0
    shift
    "$@" || _yn_rc=$?
    [[ "${_yn_rc}" -le 1 ]] || die "Cannot check ${_yn_what} (exit ${_yn_rc})."
    return "${_yn_rc}"
}

# What: true if the repo $1 has the ref $2; stops on error
# Why: git ends with 1 only for a missing ref
# From: Issue #1683 | PR #2044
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
        # From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2021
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
    # From: Issue #1683 | PR #2044
    for name in "${ORIGIN_BRANCHES}/${ref}" "${ref}"; do
        git_ref_exists "${repo_dir}" "${name}^{commit}" || continue
        commit_of_ref "${repo_dir}" "${name}"
        return 0
    done
    # What: a commit no branch or tag holds is fetched by id
    # Why: LANCACHE_SETUP_GIT_REF may name such a commit
    # From: Issue #1683 | PR #2021
    git -C "${repo_dir}" fetch --quiet origin "${ref}" \
        && git -C "${repo_dir}" rev-parse --verify --quiet "FETCH_HEAD^{commit}" && return 0
    die "Branch, tag or commit '${ref}' is not on origin of ${repo_dir}; check LANCACHE_IMAGE_TAG or LANCACHE_SETUP_GIT_REF."
}

# What: repo root of a deploy/prod dir, links resolved
# Why: compose mounts repo files through ../../
# From: Issue #1683 | PR #1858
deploy_prod_repo_root() {
    local dir
    dir=$(realpath -m -- "$1") || exit $?
    stack_code_dir "${dir}"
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
        [[ -z "${rel}" || ! -e "${repo_root}/${rel#../../}" ]] || printf '%s\n' "${repo_root}/${rel#../../}"
    done <<< "${rels}"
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
            ls -1t -- "${dir}"/*.gz || die "Failed to list the PSL backups in ${dir} (exit $?)."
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
    make_dir "${dir}"
    sum=$(sha256sum "${file}") || die "Failed to hash ${file} (exit $?)."
    gz="${dir}/${name%.*}-${sum%% *}.${name##*.}.gz"
    if [[ ! -s "${gz}" ]]; then
        write_file_atomically "${gz}" 0644 -- gzip -c "${file}" || exit $?
    fi
    touch "${gz}" || die "Failed to mark ${gz} as newest backup (exit $?)."
    list=$(psl_backup_list "${dir}") || exit $?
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
    list=$(psl_backup_list "${dir}") || exit $?
    while IFS= read -r f; do
        [[ -n "${f}" ]] || continue
        gzip -dc "${f}" > "${tmp}" || continue
        psl_file_is_valid "${tmp}" || continue
        write_file_atomically "${dest}" 0644 < "${tmp}" || exit $?
        print_warn "Public Suffix List restored from backup ${f}"
        return 0
    done <<< "${list}"
    return 1
}

# What: path of the PSL below the root of a checkout
# Why: load and removal of old code mean the same file
# From: Issue #1683 | PR #2044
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
    work_path tmp
    if curl "${CURL_LIMITS[@]}" -fsSL --retry 3 -o "${tmp}" "${url}" && psl_file_is_valid "${tmp}"; then
        if [[ -f "${dest}" ]] && cmp -s "${tmp}" "${dest}"; then
            print_ok "Public Suffix List is current"
            return 0
        fi
        if psl_file_is_valid "${dest}"; then
            psl_backup "${dest}"
        fi
        write_file_atomically "${dest}" 0644 < "${tmp}" || exit $?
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
    printf '%s' "$1" | base64 -w 0 | tr '+/' '-_' | tr -d '=' \
        || die "Failed to encode the Admin UI password hash (exit $?)."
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
    # From: Issue #1683 | PR #2044
    die_if_env_local_sets UI_AUTH_PASSWORD_HASH "${env_file}"
    command_available argon2 || die "argon2 is missing, so the Admin UI password cannot be stored. Install it (RHEL and its relatives: from EPEL), then rerun setup.sh."
    args=$(prod_env_default SETUP_ARGON2_ARGS) || exit $?
    read -ra argon_args <<< "${args}" || return $?
    salt=$(secret_generator_output UI_AUTH_PASSWORD_HASH hex32) || exit $?
    phc=$(printf '%s' "${password}" | argon2 "${salt:0:32}" -id -e "${argon_args[@]}") \
        || die "Failed to hash the Admin UI password (exit $?); ${env_file} holds no password hash."
    hash=$(phc_env_form "${phc}") || exit $?
    set_env_key UI_AUTH_PASSWORD_HASH "${hash}" "${env_file}"
}

# What: hash a plaintext UI password, or make one per user
# Why: no plaintext password is ever written (AG-SEC-003)
# From: Issue #1683 | PR #1912
ensure_ui_password_hash() {
    local env_file="$1" password user missing=0 stored
    # What: a plain password in .env.local is only reported
    # Why: no service reads it; setup.sh never writes there
    # From: Issue #1683 | PR #2044
    ! env_raw_assignments UI_AUTH_PASSWORD "${env_file}${OVERRIDE_SUFFIX}" exists only \
        || print_warn "${env_file}${OVERRIDE_SUFFIX} holds the Admin UI password as plain text, which no service reads. Delete that line there; setup.sh never writes that file."
    stored=$(env_raw_assignments UI_AUTH_PASSWORD "${env_file}" nonempty only) || exit $?
    # What: from .env.local only while there is no hash
    # Why: each new hash has another salt; reruns must not
    # From: Issue #1683 | PR #2044
    if env_key_has_usable_secret UI_AUTH_PASSWORD "${env_file}" \
        && { [[ -n "${stored}" ]] || ! env_key_has_usable_secret UI_AUTH_PASSWORD_HASH "${env_file}"; }; then
        password=$(get_env_var UI_AUTH_PASSWORD "${env_file}") || exit $?
        set_ui_password_hash "${env_file}" "${password}" || exit $?
        env_keys_write "${env_file}" UI_AUTH_PASSWORD || exit $?
        print_ok "Admin UI password stored as an Argon2id hash; ${env_file} holds no plain text of it"
        return 0
    fi
    # What: drops an empty or placeholder plaintext key
    # Why: only the hash is kept; the key must not linger
    # From: Issue #1683 | PR #1912
    env_keys_write "${env_file}" UI_AUTH_PASSWORD || exit $?
    ui_password_missing "${env_file}" || missing=$?
    [[ "${missing}" != 2 ]] \
        || print_ok "Admin UI sign-in stays off (ALLOW_INSECURE_UI in ${env_file})"
    [[ "${missing}" = 0 ]] || return 0
    user=$(get_env_var UI_AUTH_USER "${env_file}") || exit $?
    password=$(generate_managed_secret UI_AUTH_PASSWORD ui) || exit $?
    set_ui_password_hash "${env_file}" "${password}" || exit $?
    print_ok "Generated missing Admin UI password because UI_AUTH_USER is set"
    # What: shows the new password once
    # Why: .env holds only the hash; it cannot be read back
    # From: Issue #1683 | PR #2044
    printf "\n"
    print_values "Credentials" "User" "${user}" "Password" "${password}"
    print_warn "Note the password now; only its hash is stored in ${env_file}"
    printf "\n"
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

# What: default of key $1; a data dir lies below root $2
# Why: a copied default would go stale when the SOT changes
# From: Issue #1683 | PR #1912
prod_env_default() {
    local list
    if [[ -n "${2:-}" ]]; then
        list=$(sot_list_keys state_dir_keys) || exit $?
        if list_has "$1" "${list}"; then
            prod_state_dir_for_key "$1" "" "$2"
            return
        fi
    fi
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
    keys=$(sot_list_keys state_dir_keys) || exit $?
    list_items_into words "${keys}"
    for key in "${words[@]}"; do
        dir=$(prod_state_dir_for_key "${key}" "${env_file}" "${state}") || exit $?
        printf '%s=%s\n' "${key}" "${dir}"
    done
}

# What: "svc KEY [TARGET]": legacy config/prod keys
# Why: the containers read them only from the .env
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
    local install_dir="$1" env_file="$2" step="$3" repo_root rows svc key target local_env value current kept
    local -A taken=()
    install_dir_is prod "${install_dir}" || return 0
    repo_root=$(legacy_repo_root "${install_dir}") || exit $?
    rows=$(config_prod_moved_keys) || exit $?
    # What: copy: in the update; drop: after a healthy start
    # Why: a failed update must never lose an operator value
    # From: Issue #1683 | PR #1858
    while read -r svc key target; do
        [[ "${step}" != aside ]] || break
        local_env="${repo_root}/${LEGACY_SETTINGS_DIR}/${svc}${LEGACY_LOCAL_SUFFIX}"
        env_raw_assignments "${key}" "${local_env}" exists only || continue
        if [[ "${step}" = drop ]]; then
            env_keys_write "${local_env}" "${key}" || exit $?
            print_ok "Moved ${key} from ${local_env##*/} into ${env_file##*/}${target:+ as ${target}}"
            continue
        fi
        value=$(get_env_var "${key}" "${local_env}" last only) || exit $?
        if [[ -z "${target}" ]]; then
            # What: names a value that a later file replaces
            # Why: two old files may set one key of the .env
            # From: Issue #1683 | PR #2044
            [[ "${taken["${key}"]-${value}}" = "${value}" ]] \
                || print_warn "Two old files in config/prod set ${key}: ${value} from ${local_env##*/} is used, ${taken["${key}"]} is dropped. Set ${key} in ${env_file} if the other one is right."
            taken["${key}"]="${value}"
            adopt_old_env_value "${key}" "${value}" "${env_file}" "${local_env}" "Change or remove that line" || exit $?
            continue
        fi
        current=$(get_env_var "${target}" "${env_file}") || exit $?
        [[ "${value}" == "${current}" ]] \
            || die "${key}=${value} in ${local_env} differs from ${target}=${current} in ${env_file}; both must be the same address. Set ${target}, remove ${key} from ${local_env}, then rerun setup.sh update."
    done <<< "${rows}"
    [[ "${step}" != copy ]] || return 0
    # What: an emptied legacy <svc>.local.env is deleted
    # Why: AG-SETUP-001: config/prod files must be deleted
    # From: Issue #1683 | PR #1858
    local dir="${repo_root}/${LEGACY_SETTINGS_DIR}" file left joined
    [[ -d "${dir}" ]] || return 0
    for file in "${dir}"/*"${LEGACY_LOCAL_SUFFIX}"; do
        [[ -f "${file}" ]] || continue
        # What: aside: install keeps the file, renamed
        # Why: an update must not undo the new answers
        # From: Issue #1683 | PR #2044
        if [[ "${step}" = aside ]]; then
            move_aside_into kept "${file}" install
            print_warn "Moved the old settings ${file} to ${kept}; this install writes ${env_file} alone."
            continue
        fi
        left=$(env_file_keys "${file}") || exit $?
        if [[ -n "${left}" ]]; then
            joined=$(lines_joined ', ' "${left}") || exit $?
            print_warn "Kept ${file##*/}: it still sets ${joined}, which no container reads. Move them into ${env_file##*/} or delete the file."
            continue
        fi
        # What: the file goes with its lock file
        # Why: only setup.sh writes config/prod; dir can go
        # From: Issue #1683 | PR #2020
        rm -f -- "${file}" "${file}${LOCK_SUFFIX}" || die "Failed to delete ${file} (exit $?)."
        print_ok "Deleted the emptied legacy file ${file##*/}"
    done
    remove_empty_dirs_up "${dir%/*}" "${dir##*/}"
}

# What: ends the use of old settings; $3 aside keeps files
# Why: a rollback restores .env alone and needs them again
# From: Issue #1683 | PR #2044
retire_old_settings() {
    merge_retired_ui_settings "$1" "$2" retire || exit $?
    adopt_moved_config_prod_keys "$1" "$2" "${3:-drop}"
}

# What: the config/prod templates with local edits
# Why: the move of edits and the update check read one list
# From: Issue #1683 | PR #2021
config_prod_edited_files() {
    local repo_root="$1"
    [[ -e "${repo_root}/.git" ]] || return 0
    git -C "${repo_root}" diff --name-only HEAD -- "${LEGACY_SETTINGS_DIR}/*.env" \
        || die "Failed to list edited config/prod files in ${repo_root} (exit $?)."
}

# What: template edits move into <x>.local.env, newest wins
# Why: edits survive (AG-OP-009); checkout stays syncable
# From: Issue #1683 | PR #1858
adopt_config_prod_edits() {
    local repo_root="$1" rel template local_env key raw head_raw head list in_head keys moved
    local -a changed
    list=$(config_prod_edited_files "${repo_root}") || exit $?
    mapfile -t changed <<< "${list}" || exit $?
    for rel in "${changed[@]}"; do
        [[ -n "${rel}" && "${rel}" != *"${LEGACY_LOCAL_SUFFIX}" ]] || continue
        template="${repo_root}/${rel}"
        local_env="${template%.env}${LEGACY_LOCAL_SUFFIX}" moved=""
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
                raw=$(env_raw_assignments "${key}" "${template}" last) || exit $?
                head_raw=$(env_raw_assignments "${key}" /dev/stdin last <<< "${head}") \
                    || die "Cannot read ${key} from HEAD:${rel} (exit $?)."
                if [[ "${raw}" != "${head_raw}" ]] || ! env_raw_assignments "${key}" /dev/stdin exists only <<< "${head}"; then
                    env_keys_write "${local_env}" "${key}=${raw}" || exit $?
                    moved+="${moved:+, }${key}"
                fi
            done <<< "${keys}"
            [[ -n "${moved}" ]] || print_warn "Resetting ${rel}: no value in it differs from the checkout"
        fi
        git -C "${repo_root}" checkout HEAD -- "${rel}" \
            || die "Failed to restore ${rel} after moving its edits to ${local_env##*/}."
        [[ -z "${moved}" ]] || print_ok "Moved ${moved} of ${rel} into ${local_env##*/}"
    done
}

# What: creates dirs $1.. with their parents
# Why: a missing parent must not stop the run
# From: Issue #1683 | PR #2044
make_dir() {
    mkdir -p -- "$@" || die "Failed to create $* (exit $?)."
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

# What: sets a secret only if no usable value exists
# Why: an operator's real secret is never overwritten
# From: Issue #1683 | PR #1858
ensure_secret_env_key() {
    local key="$1" env_file="$2" owner="$3" value
    ! env_key_has_usable_secret "${key}" "${env_file}" || return 0
    # What: no new secret behind one that .env.local sets
    # Why: the placeholder there would stay in force
    # From: Issue #1683 | PR #2044
    die_if_env_local_sets "${key}" "${env_file}"
    value=$(generate_managed_secret "${key}" "${owner}") || exit $?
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
    uint_in_range "${number}" 1 || return 1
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
    list_items_into platforms "${built}"
    list_has "${platform}" "${platforms[@]}" \
        || die "LanCache-NG builds no images for this host's architecture ${arch} (${platform}); images exist for ${built// /, }. Nothing was changed."
    print_ok "Host architecture ${arch} maps to image platform ${platform}"
}

# What: prints the Buildx version, or why there is none
# Why: its error text tells the operator what is wrong
# From: Issue #1683 | PR #2044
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

    single_platform=$(imagetools_inspect 6 "${image}" --format '{{if .Image}}{{.Image.OS}}/{{.Image.Architecture}}{{end}}') \
        || die "Failed to inspect ${image} to verify it publishes a ${platform} image (${single_platform}). Check network access and registry reachability, then rerun setup.sh."

    # What: only os/arch counts as the answer
    # Why: older Buildx ignores the format and prints a text
    # From: Issue #1683 | PR #2044
    if [[ "${single_platform}" =~ ^[a-z0-9]+/[a-z0-9]+$ && "${single_platform}" != "unknown/unknown" ]]; then
        discovered_platforms="${single_platform}"
    else
        inspect_text=$(imagetools_inspect 6 "${image}") \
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
        "${STACK_UNIT}" | "${CONVERGE_TIMER_UNIT}" | "${AUTO_UPDATE_TIMER_UNIT}" | "${DOCKER_UNIT}")
            printf '%s\n' "${1%.*}"
            ;;
        *) ;;
    esac
}

# What: path of the OpenRC init script that stands for $1
# Why: writer and reader agree on one place
# From: Issue #1683 | PR #2044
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
    local unit="$1" manager name out rc=0
    manager=$(host_service_manager) || return $?
    case "${manager}" in
        systemd)
            out=$(systemctl list-unit-files --no-legend "${unit}" 2>&1) || rc=$?
            [[ -n "${out}" ]] || return 1
            [[ "${rc}" -eq 0 ]] || die "Failed to look up the systemd unit ${unit} (exit ${rc}): ${out}"
            ;;
        openrc)
            name=$(openrc_service_for_unit "${unit}") || exit $?
            [[ -n "${name}" ]] && rc-service -e "${name}"
            ;;
        *) return 1 ;;
    esac
}

# What: OpenRC state of unit $1: 0 runs, 3 is stopped
# Why: a fault code must not read as a stopped service
# From: Issue #1683 | PR #2017
openrc_unit_status() {
    local name out rc=0
    host_unit_exists "$1" || return 1
    name=$(openrc_service_for_unit "$1") || return $?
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

# What: start, stop, enable, disable, or on and off: both
# Why: Alpine has OpenRC, most other distros systemd
# From: Issue #1683 | PR #1858
host_unit_action() {
    local unit="$1" action="$2" manager name out rc=0 limit
    local -a words
    # What: on and off act only where the state differs
    # Why: rc-update del fails when there is no entry
    # From: Issue #1683 | PR #2044
    case "${action}" in
        on)
            host_unit_enabled "${unit}" || host_unit_action "${unit}" enable
            host_unit_active "${unit}" || host_unit_action "${unit}" start
            return 0
            ;;
        off)
            ! host_unit_enabled "${unit}" || host_unit_action "${unit}" disable
            ! host_unit_active "${unit}" || host_unit_action "${unit}" stop
            return 0
            ;;
        *) ;;
    esac
    manager=$(host_service_manager) || exit $?
    [[ -n "${manager}" ]] || die "Neither systemd nor OpenRC runs here; cannot ${action} ${unit}."
    # What: a start or stop ends after the SOT stop limit
    # Why: a hung stop must not hold up setup.sh update
    # From: Issue #1683 | PR #1858
    limit=$(prod_env_default OPENRC_STOP_TIMEOUT_SECONDS) || exit $?
    limit=$(( limit + 60 ))
    host_unit_words_into words "${unit}" "${action}"
    name=$(host_unit_name "${unit}") || exit $?
    # What: the service gets neither the lock nor its name
    # Why: a started daemon would hold the lock for good
    # From: Issue #1683 | PR #2044
    out=$(
        [[ -z "${LANCACHE_LOCK_FD:-}" ]] || exec {LANCACHE_LOCK_FD}>&-
        unset LANCACHE_LOCK_FD LANCACHE_LOCKS_HELD
        timeout "${limit}" "${words[@]}" 2>&1
    ) || rc=$?
    [[ "${rc}" -ne 124 ]] || die "Could not ${action} ${name} within ${limit} s: ${out}"
    [[ "${rc}" -eq 0 ]] || die "Failed to ${action} ${name} (exit ${rc}): ${out}"
    [[ -z "${out}" ]] || printf '%s\n' "${out}" >&2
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
# From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2044
host_unit_command() {
    local -a words
    host_unit_words_into words "$1" "$2"
    printf '%s\n' "${words[*]}"
}

# What: exit handler: the timer that older code stopped
# Why: v0.4.0 stops it and leaves the start to this code
# From: Issue #1683 | PR #2017
resume_convergence() {
    [[ "${CONVERGENCE_TIMER_WAS_ENABLED:-0}" != 1 ]] || host_unit_action "${CONVERGE_TIMER_UNIT}" enable
    [[ "${CONVERGENCE_TIMER_WAS_ACTIVE:-0}" != 1 ]] || host_unit_action "${CONVERGE_TIMER_UNIT}" start
    CONVERGENCE_TIMER_WAS_ENABLED=0 CONVERGENCE_TIMER_WAS_ACTIVE=0
    return "${1:-0}"
}

# What: SETTINGS_NEW = copy of .env $1, for the changes
# Why: the one in use changes once, after every check
# From: Issue #1683 | PR #2044
begin_settings_change() {
    SETTINGS_FILE="$1" SETTINGS_NEW="$1" SETTINGS_BEFORE=""
    # What: a first .env is written in place
    # Why: nothing runs with it; its role is read from there
    # From: Issue #1683 | PR #2044
    if [[ ! -f "$1" ]]; then
        SETTINGS_STATE=applied
        return 0
    fi
    [[ "${EXIT_FRAME_PID}" = "${BASHPID}" ]] || on_exit ""
    WORK_PATHS+=("$1".{new,"new${LOCK_SUFFIX}","new${OVERRIDE_SUFFIX}",before,"before${LOCK_SUFFIX}",applied})
    SETTINGS_NEW="$1.new" SETTINGS_BEFORE="$1.before" SETTINGS_STATE=new
    with_lock "$1" copy_with_attributes --content "$1" "${SETTINGS_BEFORE}" "$1 was not changed."
    copy_with_attributes --content "${SETTINGS_BEFORE}" "${SETTINGS_NEW}" "$1 was not changed."
    # What: the copy has the same overrides as the .env
    # Why: every reader looks for <file>.local
    # From: Issue #1683 | PR #2044
    if [[ -e "$1${OVERRIDE_SUFFIX}" ]]; then
        ln -sfn -- "${1##*/}${OVERRIDE_SUFFIX}" "${SETTINGS_NEW}${OVERRIDE_SUFFIX}" || die "Failed to link ${SETTINGS_NEW}${OVERRIDE_SUFFIX} (exit $?)."
    fi
}

# What: the new .env counts; $2.. is the way back of dir $1
# Why: a stop and a failed start both have to use it
# From: Issue #1683 | PR #2044
apply_settings_change() {
    (( $# < 2 )) || roll_back_if_stopped "$@"
    if [[ "${SETTINGS_STATE}" = new ]]; then
        SETTINGS_STATE=applied
        with_lock "${SETTINGS_FILE}" swap_settings "${SETTINGS_BEFORE}" "${SETTINGS_NEW}" || return $?
    fi
    # What: the old .env stays at hand for its way back
    # Why: an update has its backup, others have none
    # From: Issue #1683 | PR #2044
    [[ -n "${2:-}" && "$2" != rollback_stack_update ]] || SETTINGS_STATE=""
    # What: without a way back the new code stays as well
    # Why: old code must not meet the new settings
    # From: Issue #1683 | PR #2044
    [[ -n "${2:-}" ]] || LANCACHE_UPDATE_OLD_SHA=""
}

# What: .env changes since copy $1 go into $2; $2 becomes it
# Why: what the Admin UI saved meanwhile must stay
# From: Issue #1683 | PR #2044
swap_settings() {
    local since="$1" next="$2" i key
    local -A was=() is=()
    local -a missed=()
    if ! yes_no_or_die "${SETTINGS_FILE}" cmp -s -- "${since}" "${SETTINGS_FILE}"; then
        env_file_lines "${since}" must
        for i in "${!_ENV_P_KEY[@]}"; do was["${_ENV_P_KEY[i]}"]="${_ENV_P_ROW[i]}"; done
        env_file_lines "${SETTINGS_FILE}" must
        for i in "${!_ENV_P_KEY[@]}"; do is["${_ENV_P_KEY[i]}"]="${_ENV_P_ROW[i]}"; done
        for key in "${!is[@]}"; do
            [[ "${is["${key}"]}" = "${was["${key}"]:-}" ]] || missed+=("${is["${key}"]}")
        done
        for key in "${!was[@]}"; do
            [[ -n "${is["${key}"]:-}" ]] || missed+=("${key}")
        done
        env_keys_write "${next}" "${missed[@]}"
    fi
    copy_with_attributes --content "${next}" "${SETTINGS_FILE}.applied" "${SETTINGS_FILE} was not changed."
    mv -f -- "${next}" "${SETTINGS_FILE}" || die "Failed to replace ${SETTINGS_FILE} (exit $?)."
}

# What: hands dir $1, its branch $2 and commit $3 on
# Why: exec loses them; put_code_back needs all three
# From: Issue #1683 | PR #2044
export_old_code() {
    export LANCACHE_UPDATE_REPO="$1" LANCACHE_UPDATE_BRANCH="$2" LANCACHE_UPDATE_OLD_SHA="$3"
}

# What: the checkout returns to its revision before the run
# Why: old config on new compose would be a mixed stack
# From: Issue #1683 | PR #1858
put_code_back() {
    [[ -n "${LANCACHE_UPDATE_OLD_SHA:-}" ]] || return 0
    # What: no branch = a detached fixed-tag checkout
    # Why: -B needs a name; --detach restores it
    # From: Issue #1683 | PR #1858
    local -a back=(-B "${LANCACHE_UPDATE_BRANCH:-}")
    [[ -n "${LANCACHE_UPDATE_BRANCH:-}" ]] || back=(--detach)
    git -C "${LANCACHE_UPDATE_REPO}" checkout -q -f "${back[@]}" "${LANCACHE_UPDATE_OLD_SHA}" \
        || { print_error "Failed to return ${LANCACHE_UPDATE_REPO} to ${LANCACHE_UPDATE_OLD_SHA} (exit $?)."; return 1; }
    print_warn "Returned ${LANCACHE_UPDATE_REPO} to ${LANCACHE_UPDATE_OLD_SHA}"
    # What: from here on the old setup.sh runs compose
    # Why: the old compose file needs its own SOT
    # From: Issue #1683 | PR #2044
    LANCACHE_UPDATE_OLD_SHA="" STACK_SETUP_SH="${LANCACHE_UPDATE_REPO}/setup.sh"
}

# What: puts the replaced settings back; new ones go
# Why: what runs and what .env says must stay one state
# From: Issue #1683 | PR #2017
put_settings_back() {
    local by_hand="" kept
    # What: a die in here ends only this subshell
    # Why: the last copy must still be kept and named
    # From: Issue #1683 | PR #2044
    if (
        [[ "${#SETTINGS_ADDED[@]}" -eq 0 ]] || rm -f -- "${SETTINGS_ADDED[@]}" || exit 1
        if [[ "${SETTINGS_STATE}" = applied && -n "${SETTINGS_BEFORE}" ]]; then
            with_lock "${SETTINGS_FILE}" swap_settings "${SETTINGS_FILE}.applied" "${SETTINGS_BEFORE}" || exit 1
        elif [[ "${SETTINGS_STATE}" = applied ]]; then
            rm -f -- "${SETTINGS_FILE}" || exit 1
        fi
        [[ -z "${SETTINGS_OVERRIDE_COPY}" ]] || mv -f -- "${SETTINGS_OVERRIDE_COPY}" "${SETTINGS_FILE}${OVERRIDE_SUFFIX}"
    ); then
        SETTINGS_STATE=""
        return 0
    fi
    # What: the last copy of the old .env is renamed
    # Why: the exit frame deletes the working copies
    # From: Issue #1683 | PR #2017
    if [[ -f "${SETTINGS_BEFORE}" ]] && kept=$(kept_copy_name "${SETTINGS_FILE}" rollback) && mv -- "${SETTINGS_BEFORE}" "${kept}"; then
        SETTINGS_BEFORE="${kept}"
    fi
    # What: names only the copies still there
    # Why: one of the two may be back in its place
    # From: Issue #1683 | PR #2044
    [[ ! -f "${SETTINGS_BEFORE}" ]] || by_hand="${SETTINGS_BEFORE} to ${SETTINGS_FILE}"
    [[ ! -f "${SETTINGS_OVERRIDE_COPY}" ]] || by_hand+="${by_hand:+, }${SETTINGS_OVERRIDE_COPY} to ${SETTINGS_FILE}${OVERRIDE_SUFFIX}"
    print_error "The previous settings could not be put back.${by_hand:+ Copy by hand: ${by_hand}.}"
    return 1
}

# What: names the entry the primary may hold, once
# Why: the primary has no way to take it back from here
# From: Issue #1683 | PR #2044
warn_primary_entry() {
    local again="again"
    [[ -n "${SECONDARY_ENTRY}" ]] || return 0
    # What: settings that stay need --rotate the next time
    # Why: without it the command refuses a known name
    # From: Issue #1683 | PR #2044
    [[ -n "${SETTINGS_STATE}" || "${OPT["--rotate"]:-0}" = 1 ]] || again="again with --rotate"
    print_warn "The primary may already list this secondary (${SECONDARY_ENTRY}). Run the same command ${again} to replace the entry, or remove it in the Admin UI of the primary: DNS, Secondary DNS."
    SECONDARY_ENTRY=""
}

# What: exit handler: incomplete settings give way to old
# Why: the next tick or boot would start a half-done run
# From: Issue #1683 | PR #2017
settings_exit() {
    local undone=1
    [[ "$1" = 0 ]] || warn_primary_entry
    [[ -n "${SETTINGS_STATE}${LANCACHE_UPDATE_OLD_SHA:-}" ]] || return "$1"
    put_code_back || undone=0
    put_settings_back || undone=0
    if [[ "${undone}" = 0 ]]; then
        keep_convergence_paused "The run did not finish."
    elif [[ -n "${SETTINGS_FILE}" ]]; then
        print_warn "The run did not finish; ${SETTINGS_FILE} is as it was before."
    fi
    return "$1"
}

# What: error $1; the convergence timer goes off
# Why: a tick must not race the manual recovery
# From: Issue #1683 | PR #2017
keep_convergence_paused() {
    local unit="${CONVERGE_TIMER_UNIT}" command
    print_error "$1"
    if host_unit_enabled "${unit}" || host_unit_active "${unit}"; then
        host_unit_action "${unit}" off
    elif [[ "${CONVERGENCE_TIMER_WAS_ENABLED:-0}${CONVERGENCE_TIMER_WAS_ACTIVE:-0}" = 00 ]]; then
        return 0
    fi
    command=$(convergence_on_command) || exit $?
    print_error "The convergence timer is off; after recovery run: ${command}"
}

# What: a run that stops early runs command $2...
# Why: each kind of run has something else to bring back
# From: Issue #1683 | PR #2044
roll_back_if_stopped() {
    local env_file
    _UPDATE_ROLLBACK_DIR="$1"
    _UPDATE_ROLLBACK=("${@:2}")
    on_exit rollback_stopped_update
    # What: an update remembers the image pins it began with
    # Why: a restore by v0.4.0 derives them from the tag
    # From: Issue #1683 | PR #2044
    [[ "$2" = rollback_stack_update && -z "${_UPDATE_IMAGE_PINS}" ]] || return 0
    env_file=$(runtime_env_file_for_install_dir "$1") || exit $?
    _UPDATE_IMAGE_PINS=$(lancache_image_refs_in_env "${env_file}") || exit $?
}

# What: exit handler: a stopped run goes its way back
# Why: code, settings and containers must stay one state
# From: Issue #1683 | PR #2017
rollback_stopped_update() {
    # What: 0 reaches this only when a signal ended the run
    # Why: a run that went back is no success
    # From: Issue #1683 | PR #2017
    local exit_code="$1"
    [[ "${exit_code}" != 0 ]] || exit_code=1
    run_rollback "${_UPDATE_ROLLBACK[@]}" \
        || die_convergence_kept_paused "The run stopped before its end, and going back failed too." "${_UPDATE_ROLLBACK_DIR}"
    resume_convergence
    print_error "The run stopped before its end (exit ${exit_code}); the state from before is back."
    print_recovery_help "${_UPDATE_ROLLBACK_DIR}"
    return "${exit_code}"
}

# What: starts stack $1, check $4; a failure ends the run
# Why: every change of a stack has the same start and end
# From: Issue #1683 | PR #2044
start_changed_stack() {
    local rc=0
    apply_stack_update_ordered "$1" "${4:-}" || rc=$?
    finish_gated_change "${rc}" "${@:1:3}"
}

# What: ends the run unless result $1 of stack $2 is 0
# Why: 1: back to the old state; else: stuck, stays paused
# From: Issue #1683 | PR #2044
finish_gated_change() {
    case "$1" in
        0)
            # What: the new state stands; no exit undoes it
            # Why: the end of a good run must not go back
            # From: Issue #1683 | PR #2044
            SETTINGS_STATE="" _UPDATE_ROLLBACK=() LANCACHE_UPDATE_OLD_SHA=""
            [[ "${EXIT_HANDLER}" != rollback_stopped_update ]] || on_exit settings_exit
            ;;
        1)
            # What: the old state gets its timer back
            # Why: an update from v0.3 or v0.4.0 stopped it
            # From: Issue #1683 | PR #2044
            resume_convergence
            die_with_recovery_help "$3" "$2"
            ;;
        *) die_convergence_kept_paused "$4" "$2" ;;
    esac
}

# What: dies; the timer goes off, prints how to resume
# Why: a timer `compose up` must not race manual recovery
# From: Issue #1683 | PR #1858
die_convergence_kept_paused() {
    on_exit ""
    keep_convergence_paused "$1 Manual recovery required."
    print_recovery_help "$2"
    exit 1
}

# What: names the log bundle and where to report a failure
# Why: without the logs nobody can find the cause later
# From: Issue #1683 | PR #2021
print_recovery_help() {
    # What: after a move, the dir the stack came from
    # Why: the way back leaves no settings in the new one
    # From: Issue #1683 | PR #2044
    local dir="${LANCACHE_UPDATE_FROM_INSTALL:-${1:-${DEFAULT_INSTALL_DIR}}}"
    warn_primary_entry
    print_error "Logs for a bug report: sudo ${SETUP_SH} create-logs-for-issue ${dir}"
    print_error "Report the problem with that file at ${LANCACHE_REPO_URL}/issues"
}

# What: dies with message $1, then the recovery help
# Why: a failed run ends with the next step for the operator
# From: Issue #1683 | PR #2021
die_with_recovery_help() {
    print_error "$1"
    print_recovery_help "${2:-}"
    exit 1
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
# From: Issue #1683 | PR #2044
is_fixed_image_tag() {
    is_commit_image_tag "$1" || is_release_tag "$1"
}

# What: a v0.3 sha- tag: less than 40 hex digits
# Why: AG-REL-015 needs 40 hex; the channel picks images
# From: Issue #1683 | PR #2044
is_short_commit_tag() {
    [[ "$1" == "${COMMIT_TAG_PREFIX}"* ]] && ! is_commit_image_tag "$1"
}

# What: validates the image tag before any compose pull
# Why: mutable channels must resolve to one immutable tag
# From: Issue #1683 | PR #1858
validate_lancache_image_tag() {
    is_fixed_image_tag "$1" \
        || die "LANCACHE_IMAGE_TAG '$1' is not ${FIXED_TAG_TEXT}. Set one of these or a channel."
}

# What: SOT release rows of one kind, fields after it
# Why: a host has no yq to read the nested channels
# From: Issue #1683 | PR #1858
lancache_release_rows() {
    local kind="$1" sot="${LANCACHE_SOT}" rows counts n_channel n_release key channel list name
    local -a names=()
    rows=$(sot_values_at release) || exit $?
    rows=$(awk -F'\t' '
        { n = split($1, p, ".") }
        n == 3 && p[1] == "channels" {
            if (!(p[2] in seen)) { seen[p[2]] = 1; print "channel", p[2] }
            if (p[3] == "release_tags" && $2 == "true") print "release", p[2]
            if (p[3] == "ref") print "ref", p[2], $2
            if (p[3] == "source_ref") print "source", p[2], $2
            if (p[3] == "former_names") print "formers", p[2], $2
        }
        n == 2 && p[1] == "retired_channels" { print "retired", p[2], $2 }' <<< "${rows}") \
        || die "Failed to read the release block of ${sot}."
    counts=$(awk '$1 == "channel" { c++ } $1 == "release" { r++ }
        END { print c + 0, r + 0 }' <<< "${rows}") || die "Failed to count the release rows of ${sot}."
    read -r n_channel n_release <<< "${counts}" || return $?
    [[ "${n_channel}" -ge 1 && "${n_release}" -eq 1 ]] \
        || die "${sot} needs release channels and one release_tags channel."
    # What: one row per former name: name, channel
    # Why: the SOT keeps all names of a channel in one list
    # From: Issue #1683 | PR #2044
    while read -r key channel list; do
        [[ "${key}" = formers ]] || continue
        list_items_into names "${list}"
        for name in "${names[@]}"; do rows+=$'\n'"former ${name} ${channel}"; done
    done <<< "${rows}"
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
    local accepted reason
    accepted=$(lancache_channel_words) || exit $?
    list_has "$1" "${accepted}" || reason=$(is_offered_channel "$1") || die "LANCACHE_IMAGE_CHANNEL: ${reason}"
}

# What: the tags at HEAD of checkout $1
# Why: a release checkout is known only by its tag
# From: Issue #1683 | PR #2017
checkout_head_tags() {
    git -C "$1" tag --points-at HEAD || die "Failed to list the tags at HEAD of $1 (exit $?)."
}

# What: true if checkout $1 is the code fixed tag $2 names
# Why: the images of a tag fit only its own code
# From: Issue #1683 | PR #2044
checkout_is_code_of_tag() {
    local head names wanted
    head=$(commit_of_ref "$1" HEAD) || exit $?
    names=$(checkout_head_tags "$1") || exit $?
    wanted=$(lancache_channel_code_ref "" "$2") || exit $?
    list_has "${wanted}" "${head}"$'\n'"${names}"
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
# Why: a channel word moves; a fixed tag names one build
# From: Issue #1683 | PR #2021
lancache_tag_kind() {
    local tag="$1" words
    [[ -n "${tag}" ]] || return 0
    words=$(lancache_channel_words) || exit $?
    if list_has "${tag}" "${words}"; then
        printf 'channel\n'
    # What: misspelled fixed tags count as fixed, too
    # Why: validate names them; as nothing they would pass
    # From: Issue #1683 | PR #2044
    elif is_fixed_image_tag "${tag}" || [[ "${tag}" == "${COMMIT_TAG_PREFIX}"* || "${tag}" == v[0-9]* ]]; then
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
# Why: branches are compared by their short names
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

# What: the code ref to use: the operator's, else channel $1
# Why: a named ref counts for an install and an update
# From: Issue #1683 | PR #2044
code_ref_wanted() {
    if [[ -n "${LANCACHE_SETUP_GIT_REF:-}" ]]; then
        printf '%s\n' "${LANCACHE_SETUP_GIT_REF}"
    else
        lancache_channel_code_ref "$1" "$2"
    fi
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
        printf '%s\n' "${tag#"${COMMIT_TAG_PREFIX}"}"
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
    text=$(lancache_repo_file_text "${PROD_COMPOSE_REL}") || exit $?
    vars=$(sed -nE "s/^ *image: \\$\\{(${IMAGE_REF_PREFIX}([A-Z_]+)):\\?.*\$/\\1 \\2/p" <<< "${text}" \
        | awk '{ print $1, tolower($2) }' | sort -u) \
        || die "Failed to read the first-party image refs from ${PROD_COMPOSE}."
    [[ -n "${vars}" ]] || die "${PROD_COMPOSE} declares no ${IMAGE_REF_PREFIX}* image; cannot pin a channel."
    printf '%s\n' "${vars}"
}

# What: SOT values at path $1, else "subpath<TAB>value"
# Why: the one reader of the SOT YAML; list items end in []
# From: Issue #1683 | PR #2044
sot_values_at() {
    awk -v at="$1" '
        function unq(v) {
            if (v ~ /^\[.*\] *$/) { gsub(/^\[ *| *\] *$/, "", v); gsub(/ *, */, " ", v) }
            sub(/^"/, "", v); sub(/"$/, "", v); return v
        }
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

# What: one value of KEY in a named SOT block
# Why: a missing key stops the run; no silent default
# From: Issue #1683 | PR #1858
lancache_sot_value() {
    local at="$2.$1" value
    value=$(sot_values_at "${at}") || exit $?
    # What: a tab marks rows of a mapping, not one value
    # Why: a caller must not take a subtree for its value
    # From: Issue #1683 | PR #2044
    [[ -n "${value}" && "${value}" != *$'\t'* ]] || die "${LANCACHE_SOT} defines no ${at}."
    printf '%s\n' "${value}"
}

# What: the entries of one SOT block list, one per line
# Why: the installer reads lists too; yq is not on a host
# From: Issue #1683 | PR #1912
lancache_sot_list() {
    lancache_sot_value "$1[]" "$2"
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
        || die "Failed to read the promote lock ${lock_ref} from origin (exit $?). A channel install needs the git checkout's origin; set LANCACHE_IMAGE_TAG to ${FIXED_TAG_TEXT} otherwise."
    [[ -n "${out}" ]]
}

# What: imagetools inspect of $2.., again for $1 seconds
# Why: ghcr.io at times denies an image that is there
# From: Issue #1683 | PR #2044
imagetools_inspect() {
    local limit="$1" inspect_text="" inspect_rc=0 first=""
    shift
    if poll_until "${limit}" 2 _imagetools_round "$@"; then
        inspect_rc=0
        # What: names a try that failed before the good one
        # Why: a repeat must not hide the fault (AG-INT-002)
        # From: Issue #1683 | PR #2044
        [[ -z "${first}" ]] || print_warn "The registry answered for $1 only on a later try; the first answer was: ${first}" >&2
    fi
    printf '%s\n' "${inspect_text}"
    return "${inspect_rc}"
}

# What: one try of imagetools_inspect; text and rc go up
# Why: poll_until takes its check as a command
# From: Issue #1683 | PR #2044
_imagetools_round() {
    inspect_text=$(docker buildx imagetools inspect "$@" 2>&1) || { inspect_rc=$? first="${first:-${inspect_text}}"; return 1; }
}

# What: digest of image $2 into $1; rc 1 not found, 2 fault
# Why: a network fault must not read as a missing image
# From: Issue #1683 | PR #1980
image_digest_into() {
    local -n _digest_ref="$1"
    local _digest_rc=0
    _digest_ref=$(imagetools_inspect "${3:-6}" "$2" --format '{{.Manifest.Digest}}') || _digest_rc=2
    [[ "${_digest_rc}" = 0 || "${_digest_ref}" != *"$2: not found"* ]] || _digest_rc=1
    # What: older Buildx prints a text with a Digest line
    # Why: it ignores the format for a single manifest
    # From: Issue #1683 | PR #2044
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
# Why: pin, digest and platform check must mean one image
# From: Issue #1683 | PR #2044
lancache_image_name() {
    printf '%s/%s/%s:%s\n' "$1" "$2" "$3" "$4"
}

# What: VAR=<image>@<digest> per image, one registry pass
# Why: a channel tag can move between two pulls
# From: Issue #1683 | PR #1858
lancache_channel_ref_pass() {
    local registry="$1" prefix="$2" pointer_channel="$3" vars="$4" var slug ref digest digest_rc
    local release testing other
    release=$(lancache_release_rows release) || exit $?
    testing=$(lancache_other_channels) || exit $?
    testing="${testing%%$'\n'*}"
    # What: another channel than the one that lacks it
    # Why: the hint must not name the same channel again
    # From: Issue #1683 | PR #2044
    other="${testing}"
    [[ "${pointer_channel}" != "${testing}" ]] || other="${release}"
    while read -r var slug; do
        ref=$(lancache_image_name "${registry}" "${prefix}" "${slug}" "${pointer_channel}") || exit $?
        digest_rc=0
        image_digest_into digest "${ref}" || digest_rc=$?
        if [[ "${digest_rc}" != 0 ]]; then
            # What: a missing image is no network fault.
            # Why: not found: the channel lacks this image.
            # From: Issue #1683 | PR #1980
            [[ "${digest_rc}" != 1 ]] \
                || die "The registry does not deliver ${ref} (not found). Run setup.sh again in a few minutes. If it stays so, channel '${pointer_channel}' has no '${slug}' image; this checkout may need another channel, e.g. LANCACHE_IMAGE_CHANNEL=${other} ./setup.sh install."
            if [[ "${pointer_channel}" = "${release}" ]]; then
                print_error "Cannot resolve the '${release}' release channel."
                cat >&2 <<EOF || exit $?

To proceed, choose one of these options:

  1. Check the network access to the registry, then run setup.sh again.

  2. Pin to a specific release version or commit (immutable):
     LANCACHE_IMAGE_TAG=<tag> ./setup.sh install
     <tag>: ${FIXED_TAG_TEXT}

  3. Use the '${testing}' channel (${PRESTABLE_TEXT}):
     LANCACHE_IMAGE_CHANNEL=${testing} ./setup.sh install

For details on release channels and their stability, see:
  docs/combined-release-and-checklist.md

EOF
                die "Cannot resolve the ${release} channel image ${ref} (${digest})."
            fi
            die "Failed to resolve ${ref} to a digest (${digest}). Check registry access or set LANCACHE_IMAGE_TAG to ${FIXED_TAG_TEXT}."
        fi
        printf '%s=%s@%s\n' "${var}" "${ref%:*}" "${digest}"
    done <<< "${vars}"
}

# What: lock-free, twice-identical channel refs, else retry
# Why: a promote between reads must not mix a stack
# From: Issue #1683 | PR #1858
lancache_channel_image_refs() {
    local env_file="$1" channel="$2"
    local registry prefix pointer_channel vars max backoff lock_ref first="" reason=""
    pointer_channel=$(lancache_stack_pointer_channel_for "${channel}") || exit $?
    registry=$(resolve_lancache_image_registry "${env_file}") || exit $?
    prefix=$(resolve_lancache_image_prefix "${env_file}") || exit $?
    vars=$(lancache_image_ref_vars) || exit $?
    max=$(lancache_sot_value install_lock_tries release) || exit $?
    backoff=$(lancache_sot_value install_lock_poll_seconds release) || exit $?
    lock_ref=$(lancache_sot_value promote_lock_ref release) || exit $?
    lock_ref="${lock_ref}/${pointer_channel}"

    require_docker_buildx "resolve LANCACHE_IMAGE_CHANNEL=${channel}"

    print_step "Resolving image channel ${channel}" >&2
    # What: every non-default pointer warns on each run
    # Why: a pre-stable channel can break a stack
    # From: Issue #1683 | PR #1858
    if is_prestable_channel "${channel}"; then
        warn_prestable_channel "${channel}" >&2
    fi
    poll_until "$((max * backoff))" "${backoff}" _channel_refs_round \
        || die "Channel ${channel}: ${reason}; no consistent stack within $((max * backoff)) s."
    printf '%s\n' "${first}"
}

# What: reads the refs twice into first, both lock-free
# Why: only two equal reads belong to one promote
# From: Issue #1683 | PR #2044
_channel_refs_round() {
    local second line
    reason="promote lock ${lock_ref} is held"
    if ! lancache_promote_lock_held "${lock_ref}" \
        && { first=$(lancache_channel_ref_pass "${registry}" "${prefix}" "${pointer_channel}" "${vars}") || exit $?; } \
        && ! lancache_promote_lock_held "${lock_ref}" \
        && { second=$(lancache_channel_ref_pass "${registry}" "${prefix}" "${pointer_channel}" "${vars}") || exit $?; } \
        && ! lancache_promote_lock_held "${lock_ref}"; then
        [[ "${first}" != "${second}" ]] || return 0
        reason="digests changed between two reads:"
        while IFS= read -r line; do
            list_has "${line}" "${first}" || reason+=" ${line}"
        done <<< "${second}"
    fi
    print_warn "Channel ${channel}: ${reason}; checked every ${backoff} s." >&2
    return 1
}

# What: short fingerprint of a set of image pins, or empty
# Why: auto-update compares stack states, not channel words
# From: Issue #1683 | PR #1858
lancache_image_refs_fingerprint() {
    local refs="$1" sum
    [[ -n "${refs}" ]] || return 0
    sum=$(sort <<< "${refs}" | sha256sum) || die "Failed to fingerprint the image pins (exit $?)."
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
# From: Issue #1683 | PR #2044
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
    local repo="$1" code="$2" name="$3" newest="" rows ref json text revs rev
    rows=$(channel_pin_rows) || exit $?
    while IFS= read -r ref; do
        ref="${ref#*=}"
        json=$(imagetools_inspect 6 "${ref}" --format '{{json .Image}}') \
            || die "Failed to read the labels of ${ref} (exit $?): ${json}"
        # What: shows a text before the JSON, as a warning
        # Why: imagetools_inspect joins both outputs
        # From: Issue #1683 | PR #2044
        text="${json%%\{*}"
        json="${json#"${text}"}"
        [[ -z "${json}" || -z "${text}" ]] || print_warn "${ref}: ${text}" >&2
        # What: only JSON output is searched for labels
        # Why: older Buildx prints text despite --format
        # From: Issue #1683 | PR #2020
        revs=""
        if [[ "${json}" == "{"* ]]; then
            revs=$(json_value '[.. | objects | .Labels? | objects | .["'"${IMAGE_COMMIT_LABEL}"'"] // empty] | unique[]' "${json}") \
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
    local repo="$1" tip newest rows ref commit commits fits digest digest_rc max tag_ref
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
            tag_ref="${ref%@*}:${COMMIT_TAG_PREFIX}${commit}"
            image_digest_into digest "${tag_ref}" 0 || digest_rc=$?
            [[ "${digest_rc}" != 2 ]] || die "Failed to read ${tag_ref} (${digest})."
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
# From: Issue #1683 | PR #2021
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
    local row
    env_file_lines "$1" must
    for row in "${_ENV_P_ROW[@]}"; do
        [[ "${row}" != "${IMAGE_REF_PREFIX}"* ]] || printf '%s\n' "${row}"
    done
}

# What: replaces all image pins in an env file
# Why: a stale channel pin must never shadow a chosen tag
# From: Issue #1683 | PR #1858
write_lancache_image_refs() {
    local env_file="$1" refs="$2" vars names var line want
    local -a pins=()
    vars=$(lancache_image_ref_vars) || exit $?
    names=$(cut -d' ' -f1 <<< "${vars}") || exit $?
    while IFS= read -r line; do
        [[ -n "${line}" ]] || continue
        list_has "${line%%=*}" "${names}" \
            || die "${line%%=*} is no first-party image pin of ${PROD_COMPOSE}; ${env_file} was not changed."
        validate_env_value "${line%%=*}" "${line#*=}"
    done <<< "${refs}"
    while read -r var _; do
        want=$(row_value "${var}" = "${refs}") || want=""
        pins+=("${var}${want:+=${want}}")
    done <<< "${vars}"
    env_keys_write "${env_file}" "${pins[@]}"
}

# What: pointer for a channel word, else a checked fixed tag
# Why: a malformed tag would fail only at the pull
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
    local tags tag="" line
    # What: only a checkout that holds the stack counts
    # Why: a lone setup.sh may lie in any git repository
    # From: Issue #1683 | PR #2044
    if [[ -e "${SCRIPT_DIR}/.git" && -f "${PROD_COMPOSE}" ]]; then
        require_usable_checkout "${SCRIPT_DIR}"
        tags=$(checkout_head_tags "${SCRIPT_DIR}") || exit $?
        while IFS= read -r line; do
            is_release_tag "${line}" && tag+="${tag:+ }${line}"
        done <<< "${tags}"
        tags=$(lines_joined ' ' "${tags}") || exit $?
        [[ -n "${tag}" || -z "${tags}" ]] || die "Invalid release tag from git checkout: ${tags}"
        [[ "${tag}" != *" "* ]] || die "Several release tags point at HEAD: ${tag}"
    elif is_release_tag "${LANCACHE_ARCHIVE_REF}"; then
        # What: the tag git wrote into this source archive
        # Why: the version is the tag; no SOT copy of it
        # From: Issue #1683 | PR #1858
        tag="${LANCACHE_ARCHIVE_REF}"
    fi
    printf '%s\n' "${tag}"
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
# From: Issue #1683 | PR #2044
stack_image_tag() {
    local tag
    tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "${1:-}") || exit $?
    [[ -n "${LANCACHE_IMAGE_TAG:-}" ]] || ! is_short_commit_tag "${tag}" || return 0
    printf '%s\n' "${tag}"
}

# What: brings env file $2 of stack $1 to the current state
# Why: an old .env must work with the new compose file
# From: Issue #1683 | PR #1858
migrate_env_for_update() (
    # What: archived: keeps a valid tag as it is
    # Why: restore must not re-resolve a rolled-back tag
    # From: Issue #1683 | PR #1858
    local install_dir="$1" env_file="$2" mode="${3:-update}" dhcp_enabled dhcp_mode
    local cache_dir stored_dhcp_mode dhcp_mode_default cache_max_gb cache_max_size cache_gb ui_password ui_password_hash ui_user
    local compose_profiles dhcp_key dhcp_value dhcp_why ui_bind_ip ui_bind_row stored_ip_http
    local state_default in_effect existing_path
    local -A held=()
    local -a ip_keys=(IP_HTTP) relay_keys=(DHCP_RELAY_LOCAL_ADDR UPSTREAM_DHCP_IP)
    local -a proxy_keys=(DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY DHCP_PROXY_INTERFACE
        DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME
        DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS
        DHCP_PROXY_PXE_BOOT_FILENAME_UEFI)
    local state_keys state_key state_sub state_sub_dir legacy_path secret_rows secret_key
    local state_dir legacy_ca_root
    local legacy_cache_http legacy_cache_https existing_image_tag pdns_default pdns_dir
    local required_keys required_key required_value
    local -a required_key_list=() required_rows=() profile_list=() dhcp_rule=()
    local lancache_image_registry lancache_image_prefix lancache_image_channel lancache_image_tag

    require_env_file "${install_dir}" "${env_file}"
    note_env_overrides "${env_file}"

    print_step "Checking runtime .env"

    env_key_or_old_name "${env_file}" move || exit $?
    # What: the second LAN IP only with HTTPS mode on
    # Why: HTTPS is optional; HTTP mode runs on one IP
    # From: Issue #1683 | PR #1858
    ! https_mode_is_on "${env_file}" || ip_keys+=(IP_HTTPS)
    require_settings held "${env_file}" "${ip_keys[@]}"

    # What: resolves and checks the image tag first
    # Why: a platform failure leaves other keys untouched
    # From: Issue #1683 | PR #1858
    lancache_image_registry=$(resolve_lancache_image_registry "${env_file}") || exit $?
    lancache_image_prefix=$(resolve_lancache_image_prefix "${env_file}") || exit $?
    lancache_image_channel=$(resolve_lancache_image_channel "${env_file}") || exit $?
    existing_image_tag=$(get_env_var LANCACHE_IMAGE_TAG "${env_file}" last only) || exit $?
    # What: a short v0.3 sha- pin leaves .env, not the run
    # Why: the channel picks the images from here on
    # From: Issue #1683 | PR #1997
    if is_short_commit_tag "${existing_image_tag}"; then
        env_keys_write "${env_file}" LANCACHE_IMAGE_TAG || exit $?
        print_warn "Dropped the short image pin LANCACHE_IMAGE_TAG=${existing_image_tag}; the channel picks the images."
        existing_image_tag=""
    fi
    local lancache_image_refs="" keep_image_refs=0 archived_refs
    archived_refs=$(lancache_image_refs_in_env "${env_file}") || exit $?
    local stack_channels
    stack_channels=$(lancache_release_rows channel) || exit $?
    if [[ "${mode}" = archived* && -n "${existing_image_tag}" && -n "${archived_refs}" ]] \
        && { is_fixed_image_tag "${existing_image_tag}" || list_has "${existing_image_tag}" "${stack_channels}"; }; then
        # What: a restore keeps the archived tag and pins
        # Why: the stack ran these pins, whatever its tag is
        # From: Issue #1683 | PR #2044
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
    if [[ "${mode}" != archived* ]]; then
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
    # What: a secondary runs only the DNS service
    # Why: cache, DHCP and Admin UI belong to the primary
    # From: Issue #1683 | PR #2044
    if env_is_secondary "${env_file}"; then
        ensure_secret_env_key SNMP_COMMUNITY "${env_file}" stack || exit $?
        set_compose_profiles "${install_dir}" "${env_file}" || exit $?
        print_ok ".env is complete for a secondary"
        exit 0
    fi
    [[ "${mode}" = new ]] || adopt_moved_config_prod_keys "${install_dir}" "${env_file}" copy || exit $?
    # What: drops the keys that no container reads
    # Why: after the adopt, which copies one of them in
    # From: Issue #1683 | PR #2020
    env_keys_write "${env_file}" NATS_DNS_REPLICA_USER NATS_DNS_REPLICA_PASSWORD \
        NATS_UI_PASSWORD NATS_DNS_WRITER_PASSWORD NATS_CALLOUT_PASSWORD \
        NATS_SYS_PASSWORD NATS_BIND_IP NATS_ADVERTISE_URL NATS_DATA_DIR \
        NATS_CONF_DIR NETDATA_ALARM_TOKEN CACHEHAMSTER_URLS LOGGING_ENABLED
    # What: config/prod may bring back SSL_ENABLED
    # Why: the adopted old name moves like any other
    # From: Issue #1683 | PR #1912
    env_key_or_old_name "${env_file}" move || exit $?
    # What: old ui settings merge once names and pins exist
    # Why: the merge asks compose, which needs a full .env
    # From: Issue #1683 | PR #2017
    [[ ! "${mode}" =~ ^(update|archived)$ ]] || merge_retired_ui_settings "${install_dir}" "${env_file}" merge

    require_settings held "${env_file}" UI_SESSION_TTL_SECONDS

    # What: an install without the key gets auto-update off
    # Why: the user never agreed; a SOT change must not
    # From: Issue #1683 | PR #1912
    env_key_fill AUTO_UPDATE_ENABLED "${env_file}" empty "0" || exit $?

    state_dir=$(install_state_root "${install_dir}" "${env_file}") || exit $?
    env_key_fill LANCACHE_STATE_DIR "${env_file}" empty "${state_dir}" || exit $?

    # What: the two old cache keys become CACHE_DIR
    # Why: one cache dir; two paths need a choice by hand
    # From: Issue #1683 | PR #1858
    cache_dir=$(get_env_var CACHE_DIR "${env_file}" last only) || exit $?
    legacy_cache_http=$(get_env_var CACHE_DIR_STANDARD "${env_file}" last only) || exit $?
    legacy_cache_https=$(get_env_var CACHE_DIR_SSL "${env_file}" last only) || exit $?
    if [[ -z "${cache_dir}" && -n "${legacy_cache_http}${legacy_cache_https}" ]]; then
        [[ -z "${legacy_cache_http}" || -z "${legacy_cache_https}" || "${legacy_cache_http}" = "${legacy_cache_https}" ]] \
            || die "CACHE_DIR_STANDARD and CACHE_DIR_SSL point to different paths in ${env_file}. Set CACHE_DIR to one shared cache directory before rerunning setup.sh update. The update will not keep two cache directories."
        set_env_key CACHE_DIR "${legacy_cache_http:-${legacy_cache_https}}" "${env_file}" || exit $?
    fi
    env_keys_write "${env_file}" CACHE_DIR_STANDARD CACHE_DIR_SSL

    # What: PDNS_DIR names a legacy pdns-standard with data
    # Why: moving the key must not move the zone data.
    # From: Issue #1683 | PR #1912
    pdns_default=$(prod_state_dir_for_key PDNS_DIR "" "${state_dir}") || exit $?
    pdns_dir=$(get_env_var PDNS_DIR "${env_file}" nonempty only) || exit $?
    if [[ "${mode}" != new && -z "${pdns_dir}" && ! -d "${pdns_default}" ]] \
        && legacy_dir_holds_data "${state_dir}/${LEGACY_PDNS_SUBDIR}"; then
        set_env_key PDNS_DIR "${state_dir}/${LEGACY_PDNS_SUBDIR}" "${env_file}" || exit $?
    fi

    # What: derives state dirs from the legacy root
    # Why: an old install keeps its data where it is
    # From: Issue #1683 | PR #1858
    state_keys=$(sot_list_keys state_dir_keys) || exit $?
    while IFS= read -r state_key; do
        state_sub=$(prod_state_subdir "${state_key}") || exit $?
        state_default=$(prod_state_dir_for_key "${state_key}" "" "${state_dir}" plain) || exit $?
        # What: a set path stays while flat data outranks it
        # Why: else the other directory would count
        # From: Issue #1683 | PR #2017
        in_effect=$(prod_state_dir_for_key "${state_key}" "" "${state_dir}") || exit $?
        existing_path=$(get_env_var "${state_key}" "${env_file}" nonempty only) || exit $?
        [[ "${in_effect}" = "${state_default}" ]] || ! is_absolute_path "${existing_path}" || continue
        state_sub_dir="${state_default}"
        if [[ "${mode}" != new ]] && list_has "${state_sub}" "${LEGACY_STATE_CHILDREN[@]}"; then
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
        # From: Issue #1683 | PR #2044
        cache_gb=$(env_or_sot_default CACHE_MAX_GB "${env_file}") || exit $?
        print_warn "CACHE_MAX_SIZE=${cache_max_size} is no whole number of GiB, so no container uses it. The cache size is now ${cache_gb} GiB. Set CACHE_MAX_GB to another size if needed."
    fi
    drop_invalid_number CACHE_MEM_MB "${env_file}" || exit $?
    # What: kept cache days below 1 are removed
    # Why: 0 empties the cache; the setting needs >= 1
    # From: Issue #1683 | PR #2020
    drop_invalid_number CACHE_VALID_DAYS "${env_file}" || exit $?
    # What: names the networks of strict without a list
    # Why: strict stays as chosen; empty = SOT networks
    # From: Issue #563 | PR #2020
    local proxy_mode proxy_cidrs unread_options
    proxy_mode=$(get_env_var PROXY_SECURITY_MODE "${env_file}") || exit $?
    proxy_cidrs=$(get_env_var PROXY_ALLOWED_CLIENT_CIDRS "${env_file}") || exit $?
    if [[ "${proxy_mode}" = "strict" && -z "${proxy_cidrs}" ]]; then
        proxy_cidrs=$(prod_env_default PROXY_ALLOWED_CLIENT_CIDRS) || exit $?
        print_warn "PROXY_SECURITY_MODE=strict is kept. PROXY_ALLOWED_CLIENT_CIDRS is empty, so the proxy serves the default networks: ${proxy_cidrs}"
    fi
    # What: reports DHCP options that no service reads
    # Why: the operator has to enter them in the Admin UI
    # From: Issue #1683 | PR #2044
    unread_options=$(get_env_var DHCP_PROXY_CUSTOM_OPTIONS "${env_file}") || exit $?
    [[ -z "${unread_options}" ]] \
        || print_warn "DHCP_PROXY_CUSTOM_OPTIONS=${unread_options} has no effect: no service reads this key. Enter the options on the Admin UI DHCP page, then delete the key."
    # What: an empty UI_BIND_IP goes like a copy of IP_HTTP
    # Why: compose derives both; another address stays set
    # From: Issue #1683 | PR #2017
    ui_bind_ip=$(get_env_var UI_BIND_IP "${env_file}" last only) || exit $?
    stored_ip_http=$(get_env_var IP_HTTP "${env_file}" last only) || exit $?
    ui_bind_row=$(env_row_unless_default UI_BIND_IP "${ui_bind_ip:-${stored_ip_http}}" "${stored_ip_http}") || exit $?
    [[ "${ui_bind_row}" = *=* ]] || env_keys_write "${env_file}" "${ui_bind_row}" || exit $?

    compose_profiles=$(get_env_var COMPOSE_PROFILES "${env_file}" last only) || exit $?
    dhcp_enabled=$(get_env_var DHCP_ENABLED "${env_file}" last only) || exit $?
    dhcp_enabled=$(bool_word DHCP_ENABLED "${dhcp_enabled}") || exit $?
    stored_dhcp_mode=$(get_env_var DHCP_MODE "${env_file}" last only) || exit $?
    dhcp_mode=$(dhcp_mode_normalized "${stored_dhcp_mode}") || exit $?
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

    [[ -z "${stored_dhcp_mode}" || "${stored_dhcp_mode}" = "${dhcp_mode}" ]] \
        || print_ok "DHCP_MODE=${stored_dhcp_mode} is now ${dhcp_mode} in ${env_file}"

    dhcp_mode_default=$(prod_env_default DHCP_MODE) || exit $?
    set_env_key_unless_default DHCP_MODE "${dhcp_mode}" "${dhcp_mode_default}" "${env_file}" || exit $?
    # What: drops the 1.x Kea switch after it was read
    # Why: DHCP_MODE owns the choice; nothing reads the key
    # From: Issue #1683 | PR #1912
    env_keys_write "${env_file}" DHCP_ENABLED || exit $?
    # What: the checks see what compose sees
    # Why: .env.local may hold the mode or an address
    # From: Issue #1683 | PR #2044
    dhcp_mode=$(env_or_sot_default DHCP_MODE "${env_file}") || exit $?
    case "${dhcp_mode}" in
        dnsmasq-proxy) require_settings held "${env_file}" "${proxy_keys[@]}" ;;
        dnsmasq-relay) require_settings held "${env_file}" "${relay_keys[@]}" ;;
        kea)
            # What: Kea without a card is only named here
            # Why: it could answer beside another server
            # From: Issue #1683 | PR #2044
            dhcp_value=$(get_env_var DHCP_PROXY_INTERFACE "${env_file}") || exit $?
            [[ -n "${dhcp_value}" ]] \
                || print_warn "DHCP_MODE=kea, but no network card is set: Kea answers no client. Choose the card on the DHCP page of the Admin UI, and switch off any other DHCP server in that LAN."
            ;;
        *) ;;
    esac

    # What: .env gets its own values back, one line per key
    # Why: a value of .env.local must not move into .env
    # From: Issue #1683 | PR #2044
    for dhcp_key in "${proxy_keys[@]}" "${relay_keys[@]}"; do
        dhcp_value=$(get_env_var "${dhcp_key}" "${env_file}" last only) || exit $?
        # What: no dnsmasq mode: a broken address is emptied
        # Why: Kea and "off" need none; a later switch would
        # From: Issue #1683 | PR #2044
        setting_rule_into dhcp_rule held "${dhcp_key}"
        case "${dhcp_mode}:${dhcp_rule[0]}" in
            dnsmasq-*) ;;
            *:is_valid_ipv4 | *:is_dnsmasq_subnet_start)
                held["${dhcp_key}"]="${dhcp_value}"
                if [[ -n "${dhcp_value}" ]] && ! setting_passes held "${dhcp_key}" dhcp_why; then
                    print_warn "${dhcp_key}: ${dhcp_why}; removed, DHCP_MODE=${dhcp_mode} does not use it."
                    dhcp_value=""
                fi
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
        required_value=$(get_env_var "${required_key}" "${env_file}") || exit $?
        required_rows+=("${required_key}=${required_value}")
    done
    die_if_any_empty "${env_file} has no value, and the update did not fill it" "${required_rows[@]}"

    print_ok ".env is complete for the current deploy/prod template"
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
        package=$(package_name_for_tool "${tool}") || exit $?
        list_has "${package}" "${packages[@]}" || packages+=("${package}")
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
# From: Issue #1683 | PR #2021
tool_usable() {
    local cmd_path real_path
    command_available "$1" || return 1
    cmd_path=$(command -v "$1") || exit $?
    real_path=$(readlink -f "${cmd_path}") || die "Failed to follow ${cmd_path} (exit $?); cannot tell if it is a BusyBox applet."
    [[ "${real_path}" != */busybox ]]
}

# What: lists the paths a config or full backup includes
# Why: the cache is huge and can be fetched again
# From: Issue #1683 | PR #1858
backup_manifest() {
    local install_dir="$1" mode="$2"
    local env_file state_dir keys key dir sub copy settings legacy_dir
    local -a files=()
    settings=$(stack_settings_dir "${install_dir}") || exit $?
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    state_dir=$(install_state_root "${install_dir}" "${env_file}") || exit $?

    # What: lists the operator files, also the absent ones
    # Why: restore then knows which files the stack had
    # From: Issue #1683 | PR #2017
    settings_files_into files "${settings}" "${env_file}"
    for copy in "${files[@]}"; do
        printf '%s\n' "${settings}/${copy}"
    done
    printf '%s\n' "${install_dir}/docker-compose.yml"
    # What: the CA and the helper scripts of a v0.3 stack
    # Why: its compose mounts them from its own dir
    # From: Issue #1683 | PR #2044
    ! install_dir_is v0.3 "${install_dir}" || printf '%s\n' "${install_dir}/certs" "${install_dir}/scripts"
    deploy_prod_repo_input_paths "${install_dir}"
    # What: every compose state dir but cache and logs
    # Why: cache: full mode only; logs are no rollback state
    # From: Issue #1683 | PR #1858
    keys=$(sot_list_keys state_dir_keys) || exit $?
    while IFS= read -r key; do
        case "${mode}:${key}" in
            full:CACHE_DIR) ;;
            *:CACHE_DIR | *:SYSLOG_NG_LOG_DIR) continue ;;
            *) ;;
        esac
        dir=$(prod_state_dir_for_key "${key}" "${env_file}" "${state_dir}") || exit $?
        [[ ! -d "${dir}" ]] || printf '%s\n' "${dir}"
        sub=$(prod_state_subdir "${key}") || exit $?
        legacy_dir=$(legacy_state_path "${sub}") || exit $?
        [[ ! -d "${legacy_dir}" ]] || printf '%s\n' "${legacy_dir}"
    done <<< "${keys}"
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

# What: stack dir $3 and its .env into variables $1 and $2
# Why: a wrong dir must stop before any step uses it
# From: Issue #1683 | PR #2044
open_stack() {
    local -n _os_dir="$1" _os_env="$2"
    local name access=""
    _os_dir=$(resolve_stack_dir "$3") || exit $?
    shift 3
    [[ -f "${_os_dir}/docker-compose.yml" ]] || die_no_stack_found "${_os_dir}"
    hand_to_stack_code "${_os_dir}"
    # What: primary: dies on a secondary or an old install
    # Why: primary-only commands would rewrite a secondary
    # From: Issue #1683 | PR #2017
    if list_has primary "$@"; then
        ! install_dir_is v0.3 "${_os_dir}" || list_has v0.3 "$@" \
            || die "${_os_dir} runs a stack of v0.3. Bring it to the current version first: setup.sh update ${_os_dir}. Nothing was changed."
        if install_dir_is secondary "${_os_dir}"; then
            name=$(secondary_name_of "${_os_dir}") || name="<name>"
            die "${_os_dir} is a secondary DNS node; setup.sh ${setup_command} runs only on a primary. Change a secondary with: setup.sh secondary --name ${name} --rotate (asks for a new token). Nothing was changed."
        fi
    fi
    ! list_has write "$@" || access="write"
    _os_env=$(runtime_env_file_for_install_dir "${_os_dir}" "${access}") || exit $?
    list_has noenv "$@" || require_env_file "${_os_dir}" "${_os_env}"
}

# What: the setup.sh beside stack $1 runs this command
# Why: its compose file needs the SOT of its own code
# From: Issue #1683 | PR #2044
hand_to_stack_code() {
    local repo
    is_prod_stack_path "$1" || return 0
    repo=$(deploy_prod_repo_root "$1") || exit $?
    [[ ! "${repo}" -ef "${SCRIPT_DIR}" ]] || return 0
    setup_sh_defines "${repo}/setup.sh" cmd_compose || return 0
    # What: an update to a named ref is done by this run
    # Why: the code there may not know such a ref
    # From: Issue #1683 | PR #2044
    if [[ "${setup_command}" = update && -n "${LANCACHE_SETUP_GIT_REF:-}" ]]; then
        STACK_SETUP_SH="${repo}/setup.sh" LOCK_REPO="${repo}"
        return 0
    fi
    print_ok "Continuing with ${repo}/setup.sh, the code of this stack" >&2
    exec_setup_sh "${repo}/setup.sh" "nothing was changed." "${COMMAND_LINE[@]}"
}

# What: dies unless env file $2 of stack dir $1 exists
# Why: without it the stack has no settings to run with
# From: Issue #1683 | PR #2044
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
    local install_dir="$1" wait="${2:-0}" env_file rc=0 command
    local -a flags=(-d)
    compose_stack_available "${install_dir}" "Starting the stack" || return 0
    print_step "Starting stack"
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    [[ "${wait}" != 1 ]] || flags+=(--wait-healthy)
    stack_up "${install_dir}" "${env_file}" "${flags[@]}" || rc=$?
    if [[ "${rc}" -eq 3 || ( "${wait}" != 1 && "${rc}" -ne 0 ) ]]; then
        command=$(stack_start_command "${install_dir}") || exit $?
        print_warn "docker compose up failed (exit ${rc}); start it with: ${command}"
    fi
    return "${rc}"
}

# What: container ids of stack $1, env $2; $3.. go to ps
# Why: a failed list must not read as "no containers"
# From: Issue #1683 | PR #2044
stack_container_ids() {
    stack_compose "$1" "$2" ps "${@:3}" -q || die "Failed to list the containers of $1${3:+ (${*:3})} (exit $?)."
}

# What: notes whether the stack ran, then stops it
# Why: files of a running stack can be torn mid-copy
# From: Issue #1683 | PR #1858
stop_stack_noting_state() {
    local install_dir="$1" env_file running lacks="" dirs="$1" rows dir
    if ! command_available docker; then
        print_skip "Stopping the stack: docker is not available"
        return 0
    fi
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    [[ -e "${env_file}" ]] || lacks=".env"
    [[ -f "${install_dir}/docker-compose.yml" ]] || lacks="docker-compose.yml"
    # What: without one of both the containers of the dir go
    # Why: compose needs them; the restore brings new ones
    # From: Issue #1683 | PR #2044
    if [[ -n "${lacks}" ]]; then
        stack_stopped=1
        # What: also dirs that containers of project $2 name
        # Why: after a channel change dhcp keeps the old one
        # From: Issue #1683 | PR #2044
        if [[ -n "${2:-}" ]]; then
            rows=$(container_compose_dirs "label=${COMPOSE_PROJECT_LABEL}=$2") || exit $?
            rows=$(cut -d'|' -f2 <<< "${rows}") || exit $?
            dirs+=$'\n'"${rows}"
        fi
        while IFS= read -r dir; do
            [[ -n "${dir}" ]] || continue
            running=$(containers_of_dir "${dir}" status=running) || exit $?
            if [[ -n "${running}" ]]; then
                stack_was_running=1
                print_step "Removing the containers of ${dir}; ${install_dir} has no ${lacks}"
            fi
            remove_containers_of_dir "${dir}" || exit $?
        done <<< "${dirs}"
        return 0
    fi
    running=$(stack_container_ids "${install_dir}" "${env_file}") || exit $?
    [[ -z "${running}" ]] || stack_was_running=1
    stack_stopped=1
    print_step "Stopping stack for consistent backup/restore"
    stack_compose "${install_dir}" "${env_file}" stop \
        || die "Failed to stop the stack in ${install_dir} (exit $?); nothing was copied."
}

# What: runs docker compose config as a dry-run check
# Why: catches invalid config before containers restart
# From: Issue #1683 | PR #1858
validate_compose_config() {
    local install_dir="$1" env_file="${2:-}"
    print_step "Validating Docker Compose configuration"
    [[ -n "${env_file}" ]] || env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    stack_compose "${install_dir}" "${env_file}" config --quiet \
        || die "Docker Compose configuration is not valid. The stack was not pulled or restarted."
    print_ok "Docker Compose configuration is valid"
}

# What: the named volumes that carry project label $1
# Why: compose marks its volumes only with this label
# From: Issue #1683 | PR #2017
compose_project_volumes() {
    local -a filters=(--filter "label=${COMPOSE_PROJECT_LABEL}=$1")
    # What: optional key $2 picks one volume by its label
    # Why: an old volume can outlive its key in compose
    # From: Issue #1683 | PR #1858
    [[ -z "${2:-}" ]] || filters+=(--filter "label=${COMPOSE_VOLUME_LABEL}=$2")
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

# What: copies $1 to $2, all attributes; $3 ends the error
# Why: every kept copy has the owner, mode and time of $1
# From: Issue #1683 | PR #2017
copy_with_attributes() {
    local parent left checked=0
    local -a copy exact=()
    if [[ "$1" = --checked ]]; then
        checked=1
        shift
    fi
    # What: --exact: what dir $2 had else goes to this dir
    # Why: a left -wal file breaks a database put back
    # From: Issue #1683 | PR #2044
    if [[ "$1" = --exact ]]; then
        exact=(--delete --backup --backup-dir="$2")
        shift 2
    fi
    # What: --content copies one file, through any link
    # Why: a kept copy must hold the content, not a link
    # From: Issue #1683 | PR #2017
    if [[ "$1" = --content ]]; then
        shift
        copy=(cp -p -- "$1" "$2")
    elif [[ -d "$1" ]]; then
        make_dir "$2"
        copy=(rsync -aH --numeric-ids "${exact[@]}" "$1/" "$2/")
    else
        parent=$(dirname "$2") || exit $?
        make_dir "${parent}"
        copy=(rsync -aH --numeric-ids "$1" "$2")
    fi
    # What: only root enters a dir that --exact fills
    # Why: it can hold the CA key and databases
    # From: Issue #1683 | PR #2044
    ( (( ${#exact[@]} == 0 )) || umask 077; "${copy[@]}" ) || die "Failed to copy $1 to $2 (exit $?).${3:+ $3}"
    # What: --checked: rsync compares both sides by checksum
    # Why: exit 0 does not tell what the disk holds
    # From: Issue #1683 | PR #2044
    [[ "${checked}" = 1 ]] || return 0
    left=$("${copy[@]}" --checksum --dry-run --itemize-changes --delete) \
        || die "Failed to compare $1 with its copy $2 (exit $?).${3:+ $3}"
    [[ -z "${left}" ]] || die "The copy $2 differs from $1:"$'\n'"${left}${3:+$'\n'$3}"
}

# What: archives the named volumes, but never the cache
# Why: the manifest decides about the cache folder
# From: Issue #1683 | PR #1858
backup_compose_volumes() {
    local install_dir="$1" volume_root="$2" mode="$3" volume env_file cache_volume volumes dir
    compose_stack_available "${install_dir}" "Archiving the Docker volumes" || return 0
    make_dir "${volume_root}"
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    # What: a secondary has no cache volume to leave out
    # Why: its role profile renders neither proxy nor cache
    # From: Issue #1683 | PR #2017
    cache_volume=""
    if ! install_dir_is secondary "${install_dir}"; then
        cache_volume=$(compose_config_value "${install_dir}" "${env_file}" --cache) || exit $?
    fi
    volumes=$(compose_volume_names "${install_dir}") || exit $?
    while IFS= read -r volume; do
        [[ -n "${volume}" ]] || continue
        # What: the cache volume only names the cache folder
        # Why: a full backup holds that folder already
        # From: Issue #1683 | PR #2044
        if [[ "${volume}" = "${cache_volume}" ]]; then
            [[ "${mode}" = full ]] || print_skip "Cache volume ${volume}: a ${mode} backup leaves it out"
            [[ "${mode}" != full ]] || print_ok "Cache volume ${volume}: saved as its folder"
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

# What: the volume archives in dir $1, sorted; $2 for errors
# Why: the check must read what the restore will unpack
# From: Issue #1683 | PR #2044
volume_archives() {
    local archives
    [[ -d "$1" ]] || return 0
    archives=$(find "$1" -maxdepth 1 -type f -name '*.tar') \
        || die "Failed to list the volume archives in $1 (exit $?).${2:+ $2}"
    sort <<< "${archives}"
}

# What: wipes each volume and replaces it from its archive
# Why: skipping would restore an incomplete stack
# From: Issue #1683 | PR #1858
restore_compose_volumes() {
    local install_dir="$1" volume_root="$2" project="$3" volume archive archives dir
    local -a labels
    if [[ ! -d "${volume_root}" ]]; then
        print_skip "Restoring Docker volumes: the backup holds no ${VOLUME_ARCHIVE_DIR} directory"
        return 0
    fi
    compose_stack_available "${install_dir}" \
        || die "Backup contains Docker volume payloads, but ${install_dir} has no docker-compose.yml or Docker is not available. Check the restored files and Docker, then restore again."
    archives=$(volume_archives "${volume_root}") || exit $?
    while IFS= read -r archive; do
        [[ -n "${archive}" ]] || continue
        volume="$(basename "${archive}" .tar)" || exit $?
        [[ -n "${volume}" ]] || continue
        print_ok "Restoring Docker volume: ${volume}"
        # What: a new volume gets the labels of compose
        # Why: compose and setup.sh find volumes by them
        # From: Issue #1683 | PR #2044
        labels=(--label "${COMPOSE_PROJECT_LABEL}=${project}")
        [[ "${volume}" != "${project}"_* ]] || labels+=(--label "${COMPOSE_VOLUME_LABEL}=${volume#"${project}"_}")
        docker volume create "${labels[@]}" "${volume}" \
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
    a=$(stack_code_dir "${a}") || exit $?
    b=$(stack_code_dir "${b}") || exit $?
    is_channel_layout_repo "${a}" && is_channel_layout_repo "${b}"
}

# What: "id|compose dir" of each container filters select
# Why: compose records the install dir only in this label
# From: Issue #1683 | PR #2017
container_compose_dirs() {
    local filter
    local -a filters=()
    for filter in "$@"; do filters+=(--filter "${filter}"); done
    docker ps -a "${filters[@]}" \
        --format "{{.ID}}|{{.Label \"${COMPOSE_PROJECT_LABEL}.working_dir\"}}" \
        || die "Failed to list the containers with $* (exit $?)."
}

# What: the containers compose made from dir $1; $2.. filter
# Why: no .env is needed to find them
# From: Issue #1683 | PR #2044
containers_of_dir() {
    container_compose_dirs "label=${COMPOSE_PROJECT_LABEL}.working_dir=$1" "${@:2}"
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
    local action="$1" install_dir="$2" project="$3" container working_dir containers unit_dir stop=""
    containers=$(container_compose_dirs "label=${COMPOSE_PROJECT_LABEL}=${project}") || exit $?
    while IFS='|' read -r container working_dir; do
        [[ -n "${container}" ]] || continue
        [[ -n "${working_dir}" ]] \
            || die "Refusing to ${action}: container ${container} of compose project '${project}' has no working directory label, so its install cannot be attributed. Remove it with 'docker rm -f ${container}', then ${action} again."
        working_dir=$(realpath -m "${working_dir}") || exit $?
        # What: root, latest and nightly are one install
        # Why: their stack and data are one; a label may lag
        # From: Issue #1683 | PR #1858
        is_same_channel_install "${working_dir}" "${install_dir}" && continue
        if [[ "${working_dir}" != "${install_dir}" ]]; then
            # What: its host service is stopped first
            # Why: else the next converge tick starts it
            # From: Issue #1683 | PR #2044
            unit_dir=$(stack_unit_install_dir) || exit $?
            if [[ -n "${unit_dir}" && "${unit_dir}" -ef "${working_dir}" ]]; then
                stop=$(host_unit_command "${STACK_UNIT}" stop) || exit $?
            fi
            die "Refusing to ${action} ${install_dir}: compose project '${project}' has containers at ${working_dir}. Both installs share the same Docker-managed volumes because the compose project name is not per-install-dir. Use ${working_dir} instead, or remove its containers first; the volumes stay: (${stop:+${stop} && }cd / && docker compose -p ${project} down)"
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

# What: per container its build commit, image and image ID
# Why: informational only; failures warn, never restore
# From: Issue #1683 | PR #1858
record_image_revisions() {
    local install_dir="$1" output="$2" env_file ids revisions
    local -a containers
    compose_stack_available "${install_dir}" "Recording the image revisions" || return 0
    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    if ! ids=$(stack_container_ids "${install_dir}" "${env_file}" --all); then
        print_warn "The backup does not record the image revisions."
        return 0
    fi
    if [[ -z "${ids}" ]]; then
        print_skip "Recording the image revisions: the stack has no container"
        return 0
    fi
    list_items_into containers "${ids}"
    if ! revisions=$(docker inspect --format \
        "{{.Name}} {{or (index .Config.Labels \"${IMAGE_COMMIT_LABEL}\") \"-\"}} {{.Config.Image}} {{.Image}}" \
        "${containers[@]}"); then
        print_warn "docker inspect failed; the backup does not record the image revisions."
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

# What: archive of dir $1, name $2, time $3, packer $4
# Why: a rollback finds the archive by the same form
# From: Issue #1683 | PR #2044
archive_path() {
    local ext="${4:-}"
    [[ -n "${ext}" ]] || ext=$(archive_compressor best) || exit $?
    printf '%s/%s-%s.tar.%s\n' "$1" "$2" "$3" "${ext}"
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
    local command
    [[ "${stack_stopped}" = 1 ]] || return 0
    if [[ "${stack_was_running}" = 1 ]]; then
        ( compose_stack_start "$1" "$2" )
        return
    fi
    # What: a stack that was off stays off, and is named
    # Why: a bare success reads as if it ran again
    # From: Issue #1683 | PR #2044
    [[ "${inside_update}" != 1 ]] || return 0
    command=$(stack_start_command "$1") || exit $?
    print_warn "The stack was not running before, so it was not started. Start it with: ${command}"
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
    [[ "${complete}" != 1 || "${inside_update}" = 1 ]] || wait=1
    restart_noted_stack "${install_dir}" "${wait}" || start_rc=$?
    # What: the archive stays; the run ends with an error
    # Why: the stack ran before and does not run well now
    # From: Issue #1683 | PR #2044
    if [[ "${wait}" = 1 && "${start_rc}" != 0 ]]; then
        print_error "The backup is complete, but the stack ${START_FAILED_TEXT}; see: ${SETUP_SH} debug ${install_dir}"
        status=1
    fi
    rm -rf "${unpacked}" || print_error "Failed to remove the unfinished backup ${unpacked} (exit $?)."
    return "${status}"
}

# What: restarts the stack or keeps it stopped
# Why: a failed restore must not start a partial stack
# From: Issue #1683 | PR #2017
restore_cleanup() {
    local status="$1" complete="$2" command
    if [[ "${stack_stopped}" = "1" ]]; then
        if [[ "${complete}" = 1 ]]; then
            if ! restart_noted_stack "${install_dir}" 1; then
                print_error "Files restored, but the stack ${START_FAILED_TEXT}; see: ${SETUP_SH} debug ${install_dir}"
                status=1
            fi
        else
            # What: failure keeps the stack stopped
            # Why: no start on a partial restore
            # From: Issue #1683 | PR #1858
            print_warn "Restore failed; leaving the stack stopped at ${install_dir} for manual recovery."
            command=$(stack_start_command "${install_dir}") || exit $?
            print_warn "Investigate the error above, then run: ${command}"
            print_recovery_help "${install_dir}"
        fi
    fi
    # What: names a timer that was off before
    # Why: a restore that broke off may have left it so
    # From: Issue #1683 | PR #2044
    [[ "${files_change}" = 0 || "${inside_update}" = 1 ]] || host_unit_enabled "${CONVERGE_TIMER_UNIT}" \
        || revive_convergence "${install_dir}"
    # What: a restore that broke off turns the timer off
    # Why: a converge run would start the partial stack
    # From: Issue #1683 | PR #2017
    [[ "${complete}" = 1 || "${files_change}" = 0 ]] \
        || keep_convergence_paused "The restore did not finish."
    return "${status}"
}

# What: config or full backup; the body is a subshell
# Why: its EXIT trap reads the state; nothing leaks out
# From: Issue #1683 | PR #1858
cmd_backup() (
    mode="config"
    [[ "${OPT["last"]:-}" != --full ]] || mode="full"
    backup_root="${OPT["--dest"]:-${BACKUP_ROOT}}"
    # What: true when an outer run holds the lock already
    # Why: a backup inside an update leaves its steps to it
    # From: Issue #1683 | PR #2017
    inside_update=0
    ! holds_lock "${RUN_LOCK}" backup || inside_update=1
    with_lock "${RUN_LOCK}"
    open_stack install_dir env_file "${1:-}"
    backup_root=$(realpath -m "${backup_root}") || exit $?

    stack_stopped=0
    stack_was_running=0
    stamp=$(utc_stamp) || exit $?
    unpacked="${backup_root}/${stamp}"
    # What: backup packs with the best present compressor
    # Why: zstd -T0 uses all cores; gzip uses only one
    # From: Issue #1683 | PR #1997
    archive=$(archive_path "${backup_root}" "${BACKUP_NAME}-${mode}" "${stamp}") || exit $?
    make_dir "${backup_root}"
    umask 077 || exit $?
    on_exit backup_cleanup
    make_dir "${unpacked}/rootfs"

    print_step "Creating ${mode} backup"
    manifest=$(backup_manifest "${install_dir}" "${mode}") || exit $?
    sort -u <<< "${manifest}" > "${unpacked}/manifest.txt" \
        || die "Failed to write ${unpacked}/manifest.txt (exit $?)."
    while IFS= read -r path; do
        [[ -e "${path}" ]] || continue
        if path_is_inside "${backup_root}" "${path}"; then
            die "Backup destination must not be inside included path: ${path}"
        fi
    done < "${unpacked}/manifest.txt" || exit $?

    record_image_revisions "${install_dir}" "${unpacked}/image-revisions.txt"
    # What: a lone backup only stops its own install
    # Why: in an update or migration, the update has checked
    # From: Issue #1683 | PR #2020
    if [[ "${inside_update}" != 1 ]] && compose_stack_available "${install_dir}"; then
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
        copy_with_attributes "${path}" "${unpacked}/rootfs/${rel}"
        print_ok "Included: ${path}"
    done < "${unpacked}/manifest.txt" || exit $?
    backup_compose_volumes "${install_dir}" "${unpacked}/${VOLUME_ARCHIVE_DIR}" "${mode}"

    cat > "${unpacked}/README.txt" <<EOF || die "Failed to write ${unpacked}/README.txt."
LanCache-NG backup created at ${stamp} UTC
Mode: ${mode}
${BACKUP_DIR_LINE}: ${install_dir}

Config backups include text/configuration, Docker named volumes, and runtime databases needed for update rollback.
Config backups leave the cache out, since it can be very large.
Full backups additionally include the cache directory, which can be very large.
Restore with: ./setup.sh restore ${archive} ${install_dir}
EOF
    write_compressed_tar "${archive}" "${backup_root}" "${stamp}" || exit $?
    print_ok "Backup written: ${archive}"
    EXIT_COMPLETE=1
)

# What: name for a kept copy of $1, with purpose $2 and time
# Why: a second run must not write over the first copy
# From: Issue #1683 | PR #2044
kept_copy_name() {
    local stamp
    stamp=$(utc_stamp) || exit $?
    printf '%s.pre-%s-%s\n' "$1" "$2" "${stamp}"
}

# What: moves $2 to its kept_copy_name; name goes to ref $1
# Why: nothing an operator wrote is deleted or replaced
# From: Issue #1683 | PR #2044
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
        if [[ "${f}" != ".env${OVERRIDE_SUFFIX}" ]] && ! list_has "${recorded}/${f}" "${paths}"; then
            print_warn "This backup does not record compose overrides; ${dir}/${f} stays in use. Remove it if it does not belong to the restored stack."
            continue
        fi
        move_aside_into stale_target "${dir}/${f}" restore
        print_warn "The backup has no ${f}, so the ${f} that was here is now ${stale_target}; only the restored settings count."
    done
}

# What: checks an unpacked backup; changes only $1
# Why: a bad backup must not stop a running stack
# From: Issue #1683 | PR #2017
check_unpacked_backup() {
    local work="$1" backup_dir="$2" archived_dir="$3" env_file="$4" archive archives f messages
    local rehearsal="${work}/check/${PROD_STACK_REL}" compose="${archived_dir}/docker-compose.yml"
    local unchanged="Nothing was stopped or changed."
    [[ -r "${backup_dir}/manifest.txt" ]] || die "The backup has no manifest.txt. ${unchanged}"
    [[ -f "${env_file}" ]] || die "The backup has no .env of its stack. ${unchanged}"
    archives=$(volume_archives "${backup_dir}/${VOLUME_ARCHIVE_DIR}" "${unchanged}") || exit $?
    if [[ -n "${archives}" ]]; then
        command_available docker || die "The backup holds Docker volumes, but Docker is not available here. ${unchanged}"
        while IFS= read -r archive; do
            tar -tf "${archive}" > /dev/null \
                || die "The volume archive ${archive##*/} in the backup is damaged (exit $?). ${unchanged}"
        done <<< "${archives}"
    fi
    # What: only deploy/prod is migrated, here and later
    # Why: a secondary stays one; update moves a v0.3 stack
    # From: Issue #1683 | PR #2044
    install_dir_is prod "${archived_dir}" || return 0
    # What: the migration runs on a copy of the settings
    # Why: its checks are the ones the restore ends with
    # From: Issue #1683 | PR #2017
    make_dir "${rehearsal}"
    for f in "${CHANNEL_STACK_FILES[@]}"; do
        [[ ! -f "${archived_dir}/${f}" ]] || copy_with_attributes --content "${archived_dir}/${f}" "${rehearsal}/${f}" "${unchanged}"
    done
    [[ ! -f "${compose}" ]] || copy_with_attributes --content "${compose}" "${rehearsal}/docker-compose.yml" "${unchanged}"
    # What: the messages appear only when the check fails
    # Why: the restore itself prints the same warnings again
    # From: Issue #1683 | PR #2017
    messages=$(
        exec 2>&1
        env_file=$(runtime_env_file_for_install_dir "${rehearsal}" write) || exit $?
        migrate_env_for_update "${rehearsal}" "${env_file}" archived-trial || exit $?
        ! compose_stack_available "${rehearsal}" || validate_compose_config "${rehearsal}"
    ) || die "The settings in the backup do not give a valid stack; these messages name a test copy of its .env:"$'\n'"${messages}"$'\n'"${unchanged}"
}

# What: restores a backup archive; the body is a subshell
# Why: its EXIT trap reads the state; nothing leaks out
# From: Issue #1683 | PR #1858
cmd_restore() (
    archive="${1:-}"
    given_dir=""
    [[ -z "${2:-}" ]] || given_dir=$(realpath -m -- "$2") || exit $?
    install_dir=$(resolve_stack_dir "${given_dir}") || exit $?
    if [[ -z "${archive}" ]]; then
        print_command_help restore >&2 || exit $?
        die "Required argument missing: the backup archive"
    fi
    [[ -f "${archive}" ]] || die "Backup archive not found: ${archive}"
    # What: true when an update goes back with this restore
    # Why: it starts the stack and its timer itself
    # From: Issue #1683 | PR #2044
    inside_update=0
    ! holds_lock "${RUN_LOCK}" restore || inside_update=1
    with_lock "${RUN_LOCK}"

    stack_stopped=0
    stack_was_running=0
    files_change=0
    # What: notes if this host has the units already
    # Why: they tell later whether this host ran a stack
    # From: Issue #1683 | PR #2044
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
    archived_install=$(realpath -m -s -- "${archived_install}") || exit $?
    archived_here=$(realpath -m -- "${archived_install}") || exit $?
    # What: a prod stack goes back into a deploy/prod only
    # Why: update takes a stack in the root for a v0.3 one
    # From: Issue #1683 | PR #2044
    archived_code=$(stack_code_dir "${archived_install}") || exit $?
    if is_prod_stack_path "${archived_install}" && ! is_prod_stack_path "${install_dir}"; then
        if [[ -z "${2:-}" ]] && is_channel_layout_repo "${SCRIPT_DIR}"; then
            install_dir="${PROD_STACK_DIR}"
        else
            die "The backup is of a stack in ${archived_install}, and ${install_dir} is no place for one. Put the code in ${archived_code}, for example with git clone, then run its setup.sh restore with this archive and ${archived_install}. Nothing was changed."
        fi
    fi
    rel_install="${archived_install#/}"
    # What: a v0.3 stack goes back into its own dir
    # Why: deploy/prod is not its form; update moves it on
    # From: Issue #1683 | PR #2044
    if install_dir_is v0.3 "${root}/${rel_install}"; then
        install_dir="${given_dir:-${archived_install}}"
        ! is_prod_stack_path "${install_dir}" \
            || die "The backup is of a v0.3 stack, and ${install_dir} is no place for one. Restore it into ${archived_install}, then run setup.sh update. Nothing was changed."
    fi
    # What: the real path, also when current led to it
    # Why: one dir with two names reads as another install
    # From: Issue #1683 | PR #2044
    install_dir=$(realpath -m -- "${install_dir}") || exit $?
    hand_to_stack_code "${install_dir}"
    archived_repo_root=""
    new_repo_root=""
    if install_dir_is prod "${archived_install}" && install_dir_is prod "${install_dir}"; then
        archived_repo_root=$(deploy_prod_repo_root "${archived_install}") || exit $?
        new_repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
    fi

    # What: a v0.4.0 archive's lone .env.local becomes .env
    # Why: restore then puts back .env, the settings file
    # From: Issue #1683 | PR #2017
    archived_env=$(runtime_env_file_for_install_dir "${root}/${rel_install}" write) || exit $?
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
    # From: Issue #1683 | PR #2044
    archived_settings=$(stack_settings_dir "${root}/${rel_install}") || exit $?
    if [[ "${archived_settings}" != "${root}/${rel_install}" ]]; then
        new_settings=$(secondary_settings_dir "${install_dir}") || exit $?
        [[ "${new_settings}" != "${install_dir}" ]] \
            || die "The backup keeps its settings in ${archived_settings#"${root}"}, and a stack in ${install_dir} does not read them. Put the code in ${archived_code}, then restore into ${archived_install}. Nothing was changed."
    fi
    keep_tracked_env "${root}/${rel_install}" "${install_dir}"

    files_change=1

    # What: records whether the stack was running
    # Why: restore restarts only a stack that was running
    # From: Issue #1683 | PR #1858
    stop_stack_noting_state "${install_dir}" "${archived_project}"

    print_step "Restoring backup"
    # What: cache dirs of the backup, also those of v0.3
    # Why: paths as in the manifest, not the unpacked ones
    # From: Issue #1683 | PR #2044
    cache_dir=$(prod_state_dir_for_key CACHE_DIR "${archived_env}") || exit $?
    cache_name=$(prod_state_subdir CACHE_DIR) || exit $?
    legacy_cache=$(legacy_state_path "${cache_name}") || exit $?
    caches=("${cache_dir#"${root}"}" "${legacy_cache}")
    for key in CACHE_DIR_STANDARD CACHE_DIR_SSL; do
        value=$(get_env_var "${key}" "${archived_env}") || exit $?
        [[ -z "${value}" ]] || caches+=("${value}")
    done
    # What: dirs first, then the files of the stack dir
    # Why: the other order writes over what must be kept
    # From: Issue #1683 | PR #2044
    while IFS= read -r path; do
        rel="${path#/}"
        [[ -e "${root}/${rel}" && "${path}" != "${archived_install}" ]] || continue
        target="/${rel}"
        in_repo=0
        if [[ "${path}" = "${archived_install}"/* ]]; then
            [[ -d "${root}/${rel}" ]] || continue
            target="${install_dir}${path#"${archived_install}"}"
        elif [[ -n "${archived_repo_root}" && "${path}" = "${archived_repo_root}"/* ]]; then
            in_repo=1
            target="${new_repo_root}${path#"${archived_repo_root}"}"
        fi
        holds_cache=0
        for dir in "${caches[@]}"; do
            ! path_is_inside "${dir}" "${path}" && ! path_is_inside "${path}" "${dir}" || holds_cache=1
        done
        # What: a state dir becomes the one of the backup
        # Why: cached files stay valid; git owns the code
        # From: Issue #1683 | PR #2044
        if [[ ! -d "${root}/${rel}" || ! -d "${target}" || "${in_repo}${holds_cache}" != 00 ]]; then
            copy_with_attributes "${root}/${rel}" "${target}"
            continue
        fi
        kept=$(kept_copy_name "${target}" restore) || exit $?
        copy_with_attributes --exact "${kept}" "${root}/${rel}" "${target}"
        [[ ! -d "${kept}" ]] || print_ok "Files of ${target} that differ from the backup, or are not in it, are now in ${kept}."
    done < "${backup_dir}/manifest.txt" || exit $?
    if [[ -d "${root}/${rel_install}" ]]; then
        copy_with_attributes "${root}/${rel_install}" "${install_dir}"
        # What: moves stale operator files aside first
        # Why: the rewrite must not treat one as archived
        # From: Issue #1683 | PR #1858
        restore_move_unarchived_files_aside "${root}/${rel_install}" "${install_dir}" "${archived_install}" "${backup_dir}/manifest.txt"
        if [[ "${archived_install}" != "${install_dir}" ]]; then
            restored_env=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
            [[ "${restored_env%/*}" = "${install_dir}" ]] || restored_env="${install_dir}/.env"
            # What: the old path in a setting becomes new
            # Why: a literal match; a path may hold any sign
            # From: Issue #1683 | PR #1858
            if [[ -f "${restored_env}" ]]; then
                env_file_lines "${restored_env}" must
                moved_rows=()
                for row in "${_ENV_P_ROW[@]}"; do
                    [[ "${row}" != *"${archived_install}"* ]] \
                        || moved_rows+=("${row//"${archived_install}"/"${install_dir}"}")
                done
                env_keys_write "${restored_env}" "${moved_rows[@]}"
            fi
            # What: a path in .env.local is only reported
            # Why: that file is the operator's
            # From: Issue #1683 | PR #2017
            if [[ -f "${install_dir}/.env${OVERRIDE_SUFFIX}" && "${restored_env}" != *"${OVERRIDE_SUFFIX}" ]] \
                && yes_no_or_die "${install_dir}/.env${OVERRIDE_SUFFIX}" grep -qF -- "${archived_install}" "${install_dir}/.env${OVERRIDE_SUFFIX}"; then
                print_warn "${install_dir}/.env${OVERRIDE_SUFFIX} still names the old path ${archived_install}; change it there, setup.sh never writes that file."
            fi
        fi
    fi
    restore_compose_volumes "${install_dir}" "${backup_dir}/${VOLUME_ARCHIVE_DIR}" "${archived_project}"
    # What: creates the cache dir when the host has none
    # Why: a config backup leaves it out; a mount needs it
    # From: Issue #1683 | PR #2044
    if install_dir_is prod "${install_dir}"; then
        restored_env=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
        cache_dir=$(prod_state_dir_for_key CACHE_DIR "${restored_env}") || exit $?
        make_dir "${cache_dir}"
    fi
    print_ok "Files restored from ${archive}"

    # What: runs migration and config check in a subshell
    # Why: a die must not skip the stack_stopped reset
    # From: Issue #1683 | PR #1858
    if ! (
        # What: each step's failure ends the subshell
        # Why: the config check must not hide a failed step
        # From: Issue #1683 | PR #1858
        if install_dir_is prod "${install_dir}"; then
            env_file=$(runtime_env_file_for_install_dir "${install_dir}" write) || exit $?
            begin_settings_change "${env_file}"
            migrate_env_for_update "${install_dir}" "${SETTINGS_NEW}" archived || exit $?
            apply_settings_change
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

    ! install_dir_is v0.3 "${install_dir}" \
        || print_ok "This is a stack of v0.3; bring it to the current version with: setup.sh update ${install_dir}"

    # What: a host without units gets them, as install does
    # Why: a restored host must start its stack after a boot
    # From: Issue #1683 | PR #2044
    if [[ "${had_units}" = 0 && "${stack_was_running}" = 0 ]] && ! install_dir_is v0.3 "${install_dir}" && compose_stack_available "${install_dir}"; then
        # What: current names the restored channel dir
        # Why: the documented commands start through current
        # From: Issue #1683 | PR #2044
        repo_root=$(stack_code_dir "${install_dir}") || exit $?
        link=$(channel_active_link) || exit $?
        if [[ ! -e "${link}" && ! -L "${link}" ]] && is_channel_layout_repo "${repo_root}" \
            && ! is_channel_root_dir "${repo_root}"; then
            set_active_channel_dir "${repo_root}"
        fi
        write_lancache_host_services "${install_dir}" boot
        # What: the start command is named already
        # Why: the exit handler would name another one
        # From: Issue #1683 | PR #2044
        stack_stopped=0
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
    local command="$1" rel_rows rel_names sec_rule arch_raw arch_exts active

    case "${command}" in
        install)
            rel_rows=$(lancache_release_rows channel) || return $?
            rel_names=$(lines_joined ' ' "${rel_rows}") || return $?
            active=$(channel_active_link) || return $?
            cat <<EOF
Usage: ./setup.sh install [<channel>]

Runs the guided LanCache-NG installer. The optional channel word
(one of: ${rel_names}) skips the channel prompt.
setup.sh does nothing without a command, so the curl | bash one-liner
passes it: ... | sudo bash -s -- install [<channel>]

The code of the chosen channel goes to its own directory,
${DEFAULT_INSTALL_DIR}/<channel>, at the commit its images fit; the
link ${active} names the running one. Set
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
install, secondary and update run this step on their own; every command that
changes the host first installs the programs, install and update also argon2
for the Admin UI password.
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

LANCACHE_SETUP_GIT_REF=<branch, tag or commit> updates to that code instead of
the channel's. A branch stays until the branch of the channel is named; after
a tag or a commit the next update follows the channel again.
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
set a new user name and password under General, Sign-in. If .env${OVERRIDE_SUFFIX} sets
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
terminal it uses them; only --name and the token are needed again. Other
values in that .env stay. A run that stops early, or a new state that does not
start, goes back to the code and settings from before; a secondary that was
not healthy before stays on the new state. A primary on another channel than
the chosen one stops the run before this host changes.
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
the cache), plus image revision metadata. Full backups also include the
cache directory and can be very large.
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
A state directory gets exactly the files of the backup. What it held otherwise
is moved to <directory>.pre-restore-<time>; cached files stay in place.
On a new host, first put the code of the old channel dir in place and run its
setup.sh; without [install-dir] the backup then goes into its ${PROD_STACK_REL}.

Same-host limitation: the Docker Compose project name comes from the
compose file ("lancache-ng" for every primary), not from install-dir, so two
primary installs on the same host share the same named Docker volumes.
Restoring into a different [install-dir] refuses to proceed if a stack
elsewhere on this host uses that project name, or if volumes of that project
are still there, even without containers. Restore into the original directory,
or remove those volumes first if you no longer need them.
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
  kea, dhcp          Rolls back Kea's DHCP config via lancache-ng in the dhcp
                     container (config-test -> config-set -> config-write,
                     the running config is saved first), reading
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

# What: stack dir, .env and services the health gate is for
# Why: a gate must not judge the containers of another stack
# From: Issue #1683 | PR #2044
set_health_context() {
    _UPDATE_STACK_DIR="$1"
    _UPDATE_ENV_FILE="$2"
    _UPDATE_SERVICES=("${@:3}")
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

    container_id=$(service_container_id "${service}") || { printf 'starting\n'; return 0; }
    [[ -n "${container_id}" ]] || { printf 'starting\n'; return 0; }

    # What: Docker's own verdict wins when a check exists
    # Why: unhealthy comes after start_period and retries
    # From: Issue #1683 | PR #2021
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
# From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2021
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
    local container_id="$1" ip="$2" port="$3" binding bindings
    bindings=$(docker port "${container_id}" "${port}/tcp") || return 1
    while IFS= read -r binding; do
        [[ "${binding##*:}" = "${port}" ]] || continue
        ! bind_covers_ip "${binding%:*}" "${ip}" || return 0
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
# From: Issue #1683 | PR #2044
_probe_ips_into() {
    local -n _pi_ref="$1"
    local label="$2" svc="$3" list
    _pi_ref=()
    if ! list_has "${svc}" "${stack_svcs[@]}"; then
        print_skip "${label} probe: ${svc} is not part of this check"
        return 0
    fi
    if ! list_has "${svc}" "${probe[@]}"; then
        print_skip "${label} probe: ${svc} is in SERVICES_STOPPED"
        return 0
    fi
    list=$(service_published_ips "${_UPDATE_STACK_DIR}" "${_UPDATE_ENV_FILE}" "${svc}" "$4" "$5") || return 1
    list_items_into _pi_ref "${list}"
    (( ${#_pi_ref[@]} > 0 )) \
        || { print_error "Functional check failed: ${svc} publishes port $5 on no host IP"; return 1; }
}

# What: functional checks: proxy /healthz and DNS query
# Why: healthy alone does not prove a real answer
# From: Issue #1683 | PR #1858
verify_stack_functional_health() {
    local test_fqdn resolved proxy_svc dns_svc port ip
    local -a ips=()
    local -a probe=() stack_svcs=()

    # What: only services that should run are probed
    # Why: a service the user stopped must not fail the gate
    # From: Issue #1683 | PR #2021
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
    for ip in "${ips[@]}"; do
        _verify_healthz_endpoint "${proxy_svc}" "${ip}" || return 1
    done

    # What: dig an exact, non-wildcard cdn-domains.txt host
    # Why: wildcard-only RPZ entries never match their apex
    # From: Issue #1149 | PR #1150
    test_fqdn=$(prod_env_default SETUP_DNS_PROBE_NAME) || exit $?
    port=$(prod_env_default DNS_PORT) || exit $?
    _probe_ips_into ips DNS "${dns_svc}" udp "${port}" || return 1
    if (( ${#ips[@]} > 0 )); then
        if ! command_available dig; then
            print_error "Functional check failed: the DNS resolution probe requires 'dig', which is not installed"
            return 1
        fi
        for ip in "${ips[@]}"; do
            if ! resolved=$(dns_short_answer "${ip}" "" A "${test_fqdn}"); then
                print_error "Functional check failed: DNS did not resolve ${test_fqdn} via ${ip}: ${resolved}"
                return 1
            fi
        done
    fi

    return 0
}

# What: records the health before a change of services $3..
# Why: a service broken before must not block the update
# From: Issue #1683 | PR #1858
capture_stack_health_baseline() {
    local -a services=("${@:3}")
    local svc container_id sample healthy_streak samples interval wait rc
    set_health_context "$@"
    (( ${#services[@]} > 0 )) || stack_services_into services "$1" "$2" \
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
        # From: Issue #1683 | PR #2044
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
    # From: Issue #1683 | PR #2021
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
    local -a judged=()
    regressed_services=()
    pre_existing_unhealthy_services=()
    failed_services=()
    for svc in "${services[@]}"; do
        # What: an unreadable state counts as starting
        # Why: the next round asks Docker again
        # From: Issue #1683 | PR #2044
        state=$(service_container_state "${svc}") || state=starting
        [[ "${state}" != healthy ]] || { judged+=("${svc}"); continue; }
        baseline="${_UPDATE_HEALTH_BASELINE[${svc}]-1}"
        if [[ "${baseline}" = "1" ]]; then
            all_healthy=0
            regressed_services+=("${svc}")
            [[ "${state}" != failed ]] || failed_services+=("${svc}")
        else
            pre_existing_unhealthy_services+=("${svc}")
        fi
    done
    # What: the probe asks only services that are healthy
    # Why: one that was broken before would fail it again
    # From: Issue #1683 | PR #2044
    if [[ "${all_healthy}" = "1" ]] && { (( ${#judged[@]} == 0 )) || verify_stack_functional_health "${judged[@]}"; }; then
        if (( ${#pre_existing_unhealthy_services[@]} > 0 )); then
            print_warn "Proceeding despite service(s) unhealthy before this update started too (not a regression this update caused, so not blocking it): ${pre_existing_unhealthy_services[*]}"
        fi
        return 0
    fi
    # What: a service Docker marks failed ends the wait
    # Why: waiting on keeps a broken stack running
    # From: Issue #1683 | PR #2021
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

# What: restores the newest pre-update config backup
# Why: the stack must run again as before the update
# From: Issue #1683 | PR #1858
rollback_stack_update() {
    local install_dir="$1"
    local backup_root="${BACKUP_ROOT}"
    local latest_backup="" backups sorted_backups pattern code="${SCRIPT_DIR}" f from_v03=0 old_dir=""
    local -a pins=()

    if [[ -d "${backup_root}" ]]; then
        pattern=$(archive_path "${backup_root}" "${BACKUP_NAME}-config" '*' '*') || exit $?
        # What: skips .partial files of older setup.sh
        # Why: an unfinished archive cannot be restored
        # From: Issue #1683 | PR #2017
        if ! backups=$(find "${backup_root}" -maxdepth 1 -name "${pattern##*/}" ! -name '*.partial' -print); then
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
        ! update_is_from_v03 || from_v03=1
        # What: the new containers go before the restore
        # Why: old code takes them for another install
        # From: Issue #1683 | PR #2020
        remove_containers_of_dir "${install_dir}" || return 1
        [[ "${from_v03}" = 1 ]] || is_channel_root_dir "${LANCACHE_UPDATE_SWITCHED_FROM}" \
            || old_dir="${LANCACHE_UPDATE_SWITCHED_FROM}"
        # What: the setter's die ends only this subshell
        # Why: the caller still prints how to recover
        # From: Issue #1683 | PR #2017
        ( set_active_channel_dir "${old_dir}" ) || return 1
        print_warn "The stack is the one in ${LANCACHE_UPDATE_SWITCHED_FROM} again"
        # What: the copied stack files leave the new dir
        # Why: one copy of credentials; a switch recopies
        # From: Issue #1683 | PR #1858
        remove_stack_settings "${LANCACHE_UPDATE_REPO}/${PROD_STACK_REL}" || return 1
        install_dir="${LANCACHE_UPDATE_FROM_INSTALL}"
        # What: this code brings a v0.3 stack back itself
        # Why: its dir has an old setup.sh or none at all
        # From: Issue #1683 | PR #2044
        code="${LANCACHE_UPDATE_REPO}"
        [[ "${from_v03}" = 1 ]] || code="${LANCACHE_UPDATE_SWITCHED_FROM}"
    elif [[ -n "${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        put_code_back || return 1
        # What: a renamed .env.local gets its name back
        # Why: the old restore would leave .env beside it
        # From: Issue #1683 | PR #2044
        [[ "${_UPDATE_ENV_RENAMED}" = 0 ]] || mv -f -- "${install_dir}/.env" "${install_dir}/.env${OVERRIDE_SUFFIX}" \
            || { print_error "Failed to rename ${install_dir}/.env back to .env${OVERRIDE_SUFFIX} (exit $?)."; return 1; }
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
        if [[ -n "${old_dir}" ]]; then
            local old_channel="${old_dir##*/}"
            f=$(runtime_env_file_for_install_dir "${install_dir}") || return 1
            [[ ! -f "${f}" ]] || set_env_key LANCACHE_IMAGE_CHANNEL "${old_channel}" "${f}" \
                || { print_error "Failed to set LANCACHE_IMAGE_CHANNEL in ${f} (exit $?)."; return 1; }
            print_warn "LANCACHE_IMAGE_CHANNEL is ${old_channel} again; set it anew and run update to retry the switch"
        fi
        # What: the stack gets the image pins it ran with
        # Why: restore of v0.4.0 derives them from the tag
        # From: Issue #1683 | PR #2044
        if [[ -n "${_UPDATE_IMAGE_PINS}" ]]; then
            f=$(runtime_env_file_for_install_dir "${install_dir}") || return 1
            mapfile -t pins <<< "${_UPDATE_IMAGE_PINS}"
            ( env_keys_write "${f}" "${pins[@]}" ) \
                || { print_error "Failed to write the previous image pins back into ${f} (exit $?)."; return 1; }
        fi
        # What: the old stack starts and must become healthy
        # Why: after a channel switch restore starts nothing
        # From: Issue #1683 | PR #2044
        local STACK_SETUP_SH="${code}/setup.sh" command
        if ! ( compose_stack_start "${install_dir}" 1 ); then
            command=$(stack_start_command "${install_dir}" "${code}/setup.sh") || return 1
            print_error "Rollback restored the files, but the stack ${START_FAILED_TEXT}; start it with: ${command}"
            return 1
        fi
        [[ "${from_v03}" = 0 ]] || ! host_unit_enabled "${AUTO_UPDATE_TIMER_UNIT}" \
            || host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" start
        print_ok "Rollback completed; stack restored to its pre-update state."
        return 0
    fi
    print_error "Rollback itself failed; inspect ${latest_backup} and ${install_dir} directly."
    return 1
}

# What: runs rollback $@; an abort in it is no way back
# Why: the timer must not start a half rolled back stack
# From: Issue #1683 | PR #2017
run_rollback() {
    # What: the way back is forgotten before it runs
    # Why: its own start may fail; it must not begin again
    # From: Issue #1683 | PR #2044
    _UPDATE_ROLLBACK=()
    on_exit rollback_aborted
    "$@" || return $?
    on_exit ""
}

# What: exit handler while a rollback runs
# Why: only the operator can say what is left to do
# From: Issue #1683 | PR #2017
rollback_aborted() {
    # What: settings not yet back go back now, or are kept
    # Why: the exit frame deletes the last working copy
    # From: Issue #1683 | PR #2044
    if [[ -n "${SETTINGS_STATE}" ]] && put_settings_back; then
        print_warn "${SETTINGS_FILE} is as it was before."
    fi
    keep_convergence_paused "The rollback did not finish. Manual recovery required."
    return "$1"
}

# What: UI first, then the rest, check $2; else way back
# Why: the ui writes the configs the others wait for
# From: Issue #1683 | PR #2020
apply_stack_update_ordered() {
    local install_dir="$1" check="${2:-}"
    local -a all_services=("${_UPDATE_SERVICES[@]}") other_services
    local svc wait_services wait_ui ui_svc has_ui=0 start=${SECONDS} spare=0

    # What: the Admin UI is made anew on every change
    # Why: it reads the .env at start; up -d may keep it
    # From: Issue #1683 | PR #2044
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    wait_services=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    wait_ui=$(prod_env_default SETUP_HEALTH_WAIT_UI_SECONDS) || exit $?
    (( ${#all_services[@]} > 0 )) || stack_services_into all_services "${install_dir}" "${_UPDATE_ENV_FILE}" \
        || die "Cannot list the services of ${install_dir} (exit $?); nothing was started."
    # What: the Admin UI, if this role has one, goes first
    # Why: it writes the configs; time it spares goes on
    # From: Issue #1683 | PR #2044
    other_services=()
    for svc in "${all_services[@]}"; do
        [[ "${svc}" != "${ui_svc}" ]] || has_ui=1
        [[ "${svc}" = "${ui_svc}" ]] || other_services+=("${svc}")
    done
    # What: fails closed if no other service exists
    # Why: empty args would make compose start every service
    # From: Issue #1683 | PR #2020
    (( ${#other_services[@]} + ${#_UPDATE_SERVICES[@]} > 0 )) \
        || die "Only the Admin UI is in this compose configuration; nothing was started."
    # What: from here on only an update from v0.3 is undone
    # Why: else the next tick finishes it; v0.3 has its own
    # From: Issue #1683 | PR #2017
    [[ "${_UPDATE_ROLLBACK[0]:-}" != rollback_stack_update ]] || update_is_from_v03 || on_exit resume_convergence

    # What: old services stop with the second step
    # Why: DNS answers on until the new configs are written
    # From: Issue #1683 | PR #2020
    if { [[ "${has_ui}" = 0 ]] || {
            stack_update_step "Starting Admin UI (first)" "Failed to start the Admin UI." \
                stack_up "${install_dir}" "${_UPDATE_ENV_FILE}" -d --force-recreate "${ui_svc}" \
            && stack_update_step "Verifying the Admin UI is healthy" "Admin UI did not become healthy in time." \
                wait_for_stack_health "${wait_ui}" "${ui_svc}"; }; } \
        && spare=$((wait_ui - SECONDS + start)) \
        && { (( ${#other_services[@]} == 0 )) || {
            stack_update_step "Starting the other services" "Failed to start the other services." \
                stack_up "${install_dir}" "${_UPDATE_ENV_FILE}" -d --remove-orphans "${other_services[@]}" \
            && stack_update_step "Verifying the whole stack is healthy" "The stack did not become healthy in time." \
                wait_for_stack_health "$((wait_services + (spare > 0 ? spare : 0)))" "${all_services[@]}"; }; } \
        && { [[ -z "${check}" ]] \
            || stack_update_step "Checking the change" "The change does not work." "${check}" "${install_dir}" "${_UPDATE_ENV_FILE}"; }; then
        print_ok "Health check passed: no service got worse"
        return 0
    fi
    if (( ${#_UPDATE_ROLLBACK[@]} == 0 )); then
        print_warn "See: ${SETUP_SH} debug ${install_dir}, or docker logs <container>"
        return 1
    fi
    # What: 1 = rolled back, 2 = the rollback failed too
    # Why: callers must not claim a rollback that failed
    # From: Issue #1683 | PR #1858
    run_rollback "${_UPDATE_ROLLBACK[@]}" || return 2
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
    yes_no_or_die "the branch of $1" git -C "$1" symbolic-ref --quiet --short HEAD || return 0
}

# What: clones the code into dir $1, from local repo $2
# Why: a local source works without a second download
# From: Issue #1683 | PR #2017
clone_code() {
    local dir="$1" source="${2:-}" url="${LANCACHE_REPO_URL}.git"
    if [[ -z "${source}" ]]; then
        git clone "${url}" "${dir}" || die "Failed to clone ${url} into ${dir} (exit $?)."
        return 0
    fi
    # What: own objects; origin names the project again
    # Why: an update follows origin, not the first source
    # From: Issue #1683 | PR #2017
    { git clone --no-hardlinks "${source}" "${dir}" && git -C "${dir}" remote remove origin && git -C "${dir}" remote add origin "${url}"; } \
        || die "Failed to clone ${source} into ${dir} (exit $?)."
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
# From: Issue #1683 | PR #2044
commit_of_ref() {
    git -C "$1" rev-parse --verify "$2^{commit}" || die "Failed to read $2 of $1 (exit $?)."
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
    # Why: the operator chose it; a ref named now is newer
    # From: Issue #1683 | PR #1858
    if [[ -n "${branch}" && -z "${LANCACHE_SETUP_GIT_REF:-}" ]]; then
        print_warn "Checkout ${repo_dir} is on ${branch}, no channel branch; repository not updated." >&2
        return 0
    fi
    target=$(code_ref_wanted "${channel}" "${tag}") || exit $?
    # What: config/prod edits do not hold the code back
    # Why: the update moves them before it moves the code
    # From: Issue #1683 | PR #2020
    changes=$(git_tracked_changes "${repo_dir}" ":!${LEGACY_SETTINGS_DIR}/*.env") || exit $?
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

# What: link to the running channel dir; $1: another root
# Why: units and default commands follow it on a switch
# From: Issue #1683 | PR #1858
channel_active_link() {
    printf '%s/%s\n' "${1-${DEFAULT_INSTALL_DIR}}" "${CHANNEL_LINK_NAME}"
}

# What: stack dir of the active channel; $1: another root
# Why: units name it, so a channel switch needs no rewrite
# From: Issue #1683 | PR #2017
channel_active_stack() {
    local link
    link=$(channel_active_link "$@") || exit $?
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
        make_dir "${dir%/*}"
        clone_code "${dir}"
    fi
    sync_repo_to_code_ref "${dir}" "${target}" "${channel}"
}

# What: points <state root>/current at one channel dir
# Why: one place says which channel's code runs
# From: Issue #1683 | PR #1858
set_active_channel_dir() {
    local dir="$1" link
    link=$(channel_active_link) || exit $?
    # What: an empty $1 means: no channel dir is active
    # Why: a stack from before the channels has no link
    # From: Issue #1683 | PR #2044
    if [[ -z "${dir}" ]]; then
        rm -f -- "${link}" || die "Failed to remove ${link} (exit $?)."
        return 0
    fi
    ln -sfn "${dir##*/}" "${link}" || die "Failed to point ${link} at ${dir} (exit $?)."
    write_top_setup_sh || exit $?
}

# What: turns current to the new code before the start
# Why: a tick would start a stack without its settings
# From: Issue #1683 | PR #2044
turn_current_when_ready() {
    if [[ -n "${CHANNEL_CODE_DIR}" && "${CHANNEL_CODE_IN_PLACE}" = 0 ]]; then
        set_active_channel_dir "${CHANNEL_CODE_DIR}"
    elif [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]]; then
        set_active_channel_dir "${LANCACHE_UPDATE_REPO}"
    fi
}

# What: <state root>/setup.sh starts current/setup.sh
# Why: older code does not find its SOT through a link
# From: Issue #1683 | PR #2044
write_top_setup_sh() {
    local top="${DEFAULT_INSTALL_DIR}/setup.sh" link
    link=$(channel_active_link) || exit $?
    [[ -L "${link}" && ( -L "${top}" || ! -e "${top}" ) ]] || return 0
    write_file_atomically "${top}" 0755 <<EOF || return 1
#!/bin/bash
exec "${link}/setup.sh" "\$@"
EOF
}

# What: dies when channel, image tag and code ref disagree
# Why: code and images come from one choice, not from two
# From: Issue #1683 | PR #2017
require_one_code_choice() {
    local channel="$1" ref="$2" tag="${LANCACHE_IMAGE_TAG:-}" kind wanted code_ref
    kind=$(lancache_tag_kind "${tag}") || exit $?
    wanted=$(lancache_stack_pointer_channel_for "${channel}") || exit $?
    if [[ "${kind}" = channel ]]; then
        tag=$(lancache_stack_pointer_channel_for "${tag}") || exit $?
        [[ "${tag}" = "${wanted}" ]] \
            || die "LANCACHE_IMAGE_TAG names channel ${tag}, but the chosen channel is ${wanted}. Set only LANCACHE_IMAGE_CHANNEL. Nothing was changed."
    fi
    [[ -n "${ref}" ]] || return 0
    if [[ "${kind}" = fixed ]]; then
        code_ref=$(lancache_channel_code_ref "${channel}" "${tag}") || exit $?
        [[ "${ref}" = "${code_ref}" ]] \
            || die "LANCACHE_SETUP_GIT_REF=${ref} and LANCACHE_IMAGE_TAG=${tag} name different code. Leave LANCACHE_SETUP_GIT_REF unset: the image tag already picks its code. Nothing was changed."
        return 0
    fi
    code_ref=$(lancache_channel_code_ref "${channel}" "") || exit $?
    if is_channel_branch "${ref}" "${code_ref}"; then
        die "LANCACHE_SETUP_GIT_REF=${ref} is the branch of another channel than ${wanted} (${code_ref}). Choose the channel of that branch. Nothing was changed."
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
    [[ ! -e "$1/.git" ]] || { commit_of_ref "$1" HEAD; return; }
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
    head=$(commit_of_ref "${SCRIPT_DIR}" HEAD) || exit $?
    if [[ "${kind}" = fixed ]]; then
        checkout_is_code_of_tag "${SCRIPT_DIR}" "${tag}" \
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
# Why: an update moves only code of that layout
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
    make_dir "${dir%/*}"
    if [[ -e "${SCRIPT_DIR}/.git" ]]; then
        clone_code "${dir}" "${SCRIPT_DIR}"
        return 0
    fi
    # What: the archive is copied beside, then renamed
    # Why: a stopped copy must not look like a full install
    # From: Issue #1683 | PR #2017
    rm -rf -- "${dir}.part" || die "Failed to remove ${dir}.part (exit $?)."
    cp -R -- "${SCRIPT_DIR}" "${dir}.part" || die "Failed to copy ${SCRIPT_DIR} to ${dir}.part (exit $?)."
    mv -- "${dir}.part" "${dir}" || die "Failed to rename ${dir}.part to ${dir} (exit $?)."
}

# What: puts the channel's code in place
# Why: an install must run the code its images belong to
# From: Issue #1683 | PR #2017
channel_code_checkout() {
    local channel="$1" target dir ref tag="${LANCACHE_IMAGE_TAG:-}"
    CHANNEL_CODE_DIR="" CHANNEL_CODE_OLD="" CHANNEL_CODE_BRANCH="" CHANNEL_CODE_IN_PLACE=0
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
        target=$(code_ref_wanted "${channel}" "${tag}") || exit $?
        if [[ -e "${dir}/.git" ]]; then
            CHANNEL_CODE_OLD=$(commit_of_ref "${dir}" HEAD) || exit $?
            CHANNEL_CODE_BRANCH=$(checkout_branch_name "${dir}") || exit $?
        fi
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
    CHANNEL_CODE_DIR="${dir}"
}

# What: install runs from the chosen channel's dir
# Why: compose files and images from one ref at once
# From: Issue #1683 | PR #1858
install_repo_follow_channel() {
    local channel="$1" dir old new link
    shift
    channel_code_checkout "${channel}"
    [[ "${CHANNEL_CODE_IN_PLACE}" = 0 ]] || return 0
    dir="${CHANNEL_CODE_DIR}" old="${CHANNEL_CODE_OLD}"
    new=$(code_version "${dir}") || exit $?
    # What: running from that dir at its HEAD goes on here
    # Why: a second start of the same code changes nothing
    # From: Issue #1683 | PR #1858
    if [[ "${SCRIPT_DIR}" -ef "${dir}" && "${new}" = "${old}" ]]; then
        print_ok "Code of channel ${channel} is at ${new}"
        return 0
    fi
    # What: hands on the commit this dir had before
    # Why: a run that stops later goes back to that code
    # From: Issue #1683 | PR #2044
    if [[ "${1:-}" != update && -n "${old}" && "${new}" != "${old}" && -z "${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        export_old_code "${dir}" "${CHANNEL_CODE_BRANCH}" "${old}"
    fi
    # What: code without that step does not get a v0.3 stack
    # Why: it would start the new stack without the old data
    # From: Issue #1683 | PR #2044
    [[ "${1:-}" != update ]] || is_prod_stack_path "${2:-}" || setup_sh_defines "${dir}/setup.sh" take_over_v03_data \
        || die "The code of channel ${channel} is too old to take over a v0.3 stack. Name the other channel in LANCACHE_IMAGE_CHANNEL, or wait for its next release. The stack in $2 was not changed."
    print_ok "Continuing with ${dir}/setup.sh (${new})"
    # What: the new setup.sh keeps the chosen channel
    # Why: its channel prompt is then skipped, not repeated
    # From: Issue #1683 | PR #1858
    export LANCACHE_IMAGE_CHANNEL="${channel}"
    # What: older code runs as a child, told to stay there
    # Why: it takes the newest code, which comes back here
    # From: Issue #1683 | PR #2044
    if [[ -z "${LANCACHE_SETUP_GIT_REF:-}" && ( -z "${LANCACHE_IMAGE_TAG:-}" || "${1:-}" != update ) ]] \
        && ! setup_sh_defines "${dir}/setup.sh" channel_follows_images; then
        OLDER_CODE_BRANCH=$(checkout_branch_name "${dir}") || exit $?
        OLDER_CODE_SETTINGS=$(settings_checksum "${dir}") || exit $?
        link=$(channel_active_link) || exit $?
        [[ ! -L "${link}" ]] || OLDER_CODE_CURRENT=$(readlink -- "${link}") || exit $?
        on_exit older_code_exit
        LANCACHE_SETUP_GIT_REF="${new}" bash "${dir}/setup.sh" "$@"
        exit $?
    fi
    exec_setup_sh "${dir}/setup.sh" "nothing was installed yet." "$@"
}

# What: a checksum per .env file of the stack in code dir $1
# Why: equal before and after a run: it installed nothing
# From: Issue #1683 | PR #2044
settings_checksum() {
    find "$1/${PROD_STACK_REL}" -maxdepth 1 -name '.env*' -exec cksum {} + \
        || die "Failed to read the settings files in $1/${PROD_STACK_REL} (exit $?)."
}

# What: exit handler while older code runs an install
# Why: it turns current first and names a branch by commit
# From: Issue #1683 | PR #2044
older_code_exit() {
    local dir="${CHANNEL_CODE_DIR}" settings commit
    settings=$(settings_checksum "${dir}") || return 1
    commit=$(commit_of_ref "${dir}" HEAD) || return 1
    if [[ "$1" != 0 && "${settings}" = "${OLDER_CODE_SETTINGS}" ]]; then
        # What: nothing was installed: current as it was
        # Why: the units of the stack that runs follow it
        # From: Issue #1683 | PR #2044
        set_active_channel_dir "${OLDER_CODE_CURRENT}"
    else
        LANCACHE_UPDATE_OLD_SHA=""
    fi
    # What: back to its channel branch; with a tag to none
    # Why: no update moves a branch named by a commit
    # From: Issue #1683 | PR #2044
    git -C "${dir}" checkout -q "${OLDER_CODE_BRANCH:---detach}" \
        || { print_error "${dir} did not go back to ${OLDER_CODE_BRANCH:+branch }${OLDER_CODE_BRANCH:-no branch} (exit $?); setup.sh update needs it there."; return 1; }
    ! git_ref_exists "${dir}" "refs/heads/${commit}" || git -C "${dir}" branch -q -D "${commit}" \
        || { print_error "The branch ${commit} in ${dir} could not be removed (exit $?)."; return 1; }
    settings_exit "$1"
}

# What: removes the settings files of the stack dir $1
# Why: an override that the stack dir $2 lacks stays
# From: Issue #1683 | PR #2002
remove_stack_settings() {
    local dir="$1" active="${2:-}" settings="" f
    [[ -z "${active}" ]] || settings=$(stack_settings_dir "${active}") || return $?
    for f in "${CHANNEL_STACK_FILES[@]}" ".env${LOCK_SUFFIX}"; do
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
    # From: Issue #1683 | PR #2044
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

# What: copies the settings of stack $1, .env $3, to dir $2
# Why: the new code must start with the running settings
# From: Issue #1683 | PR #2017
copy_stack_settings() {
    local from="$1" to="$2" env_file="$3" f
    local -a files=()
    # What: a .env that is a template stays behind
    # Why: beside it, .env.local would win forever
    # From: Issue #1683 | PR #2020
    settings_files_into files "${from}" "${env_file}"
    for f in "${files[@]}"; do
        [[ -f "${from}/${f}" ]] || continue
        SETTINGS_ADDED+=("${to}/${f}")
        with_lock "${env_file}" copy_with_attributes --content "${from}/${f}" "${to}/${f}"
    done
}

# What: true while an update moves a v0.3 stack
# Why: its way back and its timers differ
# From: Issue #1683 | PR #2044
update_is_from_v03() {
    [[ -n "${LANCACHE_UPDATE_FROM_INSTALL:-}" ]] && install_dir_is v0.3 "${LANCACHE_UPDATE_FROM_INSTALL}"
}

# What: fits .env $2, copied from v0.3 stack $1, to prod
# Why: its data stays in the old dir; its ui kept domains
# From: Issue #1683 | PR #2044
adopt_v03_settings() {
    local old_dir="$1" env_file="$2" keys key value volume name raw line
    local -a domains=()
    # What: a fixed tag of v0.3 is dropped
    # Why: this code does not run those images
    # From: Issue #1683 | PR #2044
    value=$(get_env_var LANCACHE_IMAGE_TAG "${env_file}" last only) || exit $?
    if is_fixed_image_tag "${value}"; then
        env_keys_write "${env_file}" LANCACHE_IMAGE_TAG || exit $?
        print_warn "Dropped the image tag ${value} of the v0.3 stack; the channel picks the images."
    fi
    env_key_fill LANCACHE_STATE_DIR "${env_file}" empty "${old_dir}" || exit $?
    keys=$(lancache_sot_list quickstart_path_keys runtime) || exit $?
    while IFS= read -r key; do
        value=$(get_env_var "${key}" "${env_file}" last only) || exit $?
        if [[ -n "${value}" ]] && ! is_absolute_path "${value}"; then
            value=$(realpath -m -- "${old_dir}/${value}") || exit $?
            set_env_key "${key}" "${value}" "${env_file}" || exit $?
        fi
    done <<< "${keys}"
    # What: own cache domains go to the .env
    # Why: v0.3 kept them in a file no service reads now
    # From: Issue #1683 | PR #2044
    volume=$(compose_config_value "${old_dir}" "${old_dir}/.env" --volume ui-data) || exit $?
    docker_volume_exists "${volume}" "the stack was not changed." || return 0
    name=$(prod_env_default CDN_DOMAINS_FILE) || exit $?
    raw=$(volume_file "${volume}" "${name##*/}") \
        || die "Failed to read the own domains from Docker volume ${volume} (exit $?); the stack was not changed."
    while IFS= read -r line; do
        if [[ -z "${line}" || "${line}" = \#* ]] || list_has "${line}" "${domains[@]}"; then
            continue
        elif [[ "${line#.}" = *.* ]] && is_valid_dns_name "${line#.}"; then
            domains+=("${line}")
        else
            print_warn "Own domain '${line}' of the old Admin UI is no valid name; it was not taken over."
        fi
    done <<< "${raw}"
    (( ${#domains[@]} > 0 )) || return 0
    set_env_key CDN_CUSTOM_DOMAINS "${domains[*]}" "${env_file}" || exit $?
    print_ok "Took over own cache domains: ${domains[*]}"
}

# What: removes the containers of v0.3 stack $1, copies data
# Why: today's stack has three of its volumes as dirs
# From: Issue #1683 | PR #2044
take_over_v03_data() {
    local old_dir="$1" env_file="$2" rows volume key dir row held aside
    local -a copies=()
    rows=$(lancache_sot_list quickstart_volume_keys runtime) || exit $?
    while read -r volume key; do
        volume=$(compose_config_value "${old_dir}" "${old_dir}/.env" --volume "${volume}") || exit $?
        dir=$(prod_state_dir_for_key "${key}" "${env_file}") || exit $?
        copies+=("${volume}|${dir}")
    done <<< "${rows}"
    print_step "Taking over the data of the v0.3 stack in ${old_dir}"
    ! host_unit_active "${AUTO_UPDATE_TIMER_UNIT}" \
        || host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" stop
    remove_containers_of_dir "${old_dir}" || exit $?
    for row in "${copies[@]}"; do
        volume="${row%%|*}" dir="${row#*|}" held=""
        docker_volume_exists "${volume}" "its data was not copied." || continue
        [[ ! -d "${dir}" ]] || held=$(dir_first_entry "${dir}") || die "Cannot read ${dir} (exit $?)."
        if [[ -n "${held}" ]]; then
            move_aside_into aside "${dir}" update
            print_warn "${dir} held other data; it is now ${aside}"
        fi
        row=$(volume_dir "${volume}") || exit $?
        copy_with_attributes --checked "${row}" "${dir}" "The Docker volume ${volume} is unchanged."
        print_ok "Copied ${volume} to ${dir}"
    done
}

# What: removes the files that make dir $1 a v0.3 stack
# Why: while they are there, an update starts from them
# From: Issue #1683 | PR #2044
retire_v03_stack() {
    local old_dir="$1" bundle copy unit_dir
    bundle=$(lancache_sot_list quickstart_bundle_copies runtime) || exit $?
    rm -f -- "${old_dir:?}/docker-compose.yml" "${old_dir:?}/.env" "${old_dir:?}/.env${LOCK_SUFFIX}" || die "Failed to remove the old stack files in ${old_dir} (exit $?)."
    unit_dir=$(channel_active_stack) || exit $?
    write_lancache_host_services "${unit_dir}" start
    # What: helper scripts go, but not those git tracks
    # Why: the old checkout is removed as a whole later
    # From: Issue #1683 | PR #2044
    while IFS= read -r copy; do
        [[ -f "${old_dir}/${copy}" ]] || continue
        ! git_tracks_file "${old_dir}" "${copy}" || continue
        rm -f -- "${old_dir:?}/${copy:?}" || die "Failed to remove ${old_dir}/${copy} (exit $?)."
        remove_empty_dirs_up "${old_dir}" "${copy%/*}"
    done <<< "${bundle}"
    remove_empty_dirs_up "${old_dir}" certs
    print_ok "The stack now runs from ${unit_dir}; the Docker volumes of v0.3 were kept"
}

# What: update moves the stack to another channel's dir
# Why: a channel change runs the code of the new channel
# From: Issue #1683 | PR #1858
switch_channel_dir_and_resume() {
    local install_dir="$1" repo_dir="$2" channel="$3" target="$4" dir old=""
    dir=$(channel_code_dir "${channel}") || exit $?
    [[ ! -e "${dir}/.git" ]] || old=$(commit_of_ref "${dir}" HEAD) || exit $?
    print_step "Moving the stack to ${dir} (channel ${channel})"
    # What: old copies of the stack files leave first
    # Why: the running stack owns them; a copy is redone
    # From: Issue #1683 | PR #1858
    remove_stack_settings "${dir}/${PROD_STACK_REL}" || exit $?
    # What: the code this run came from is in place already
    # Why: a v0.3 stack is moved by the code of its channel
    # From: Issue #1683 | PR #2044
    [[ "${SCRIPT_DIR}" -ef "${dir}" ]] || ensure_channel_checkout "${dir}" "${target}"
    copy_stack_settings "${install_dir}" "${dir}/${PROD_STACK_REL}" "${_UPDATE_ENV_FILE}"
    # What: the copied .env names the new channel
    # Why: else the next update moves the stack back
    # From: Issue #1683 | PR #1858
    set_env_key LANCACHE_IMAGE_CHANNEL "${channel}" "${dir}/${PROD_STACK_REL}/${_UPDATE_ENV_FILE##*/}" || exit $?
    ! install_dir_is v0.3 "${install_dir}" || adopt_v03_settings "${install_dir}" "${dir}/${PROD_STACK_REL}/.env"
    print_ok "Stack settings copied to ${dir}; continuing with its setup.sh"
    # What: the switch is undone by the link, not by git
    # Why: the old dir keeps its code; rollback starts it
    # From: Issue #1683 | PR #1858
    export LANCACHE_UPDATE_SWITCHED_FROM="${repo_dir}" LANCACHE_UPDATE_FROM_INSTALL="${install_dir}"
    export_update_resume_state "${dir}" "" "" "${dir}/${PROD_STACK_REL}"
    [[ -n "${old}" ]] || print_ok "New channel dir ${dir}"
    # What: turns current for code that cannot do it itself
    # Why: v0.4.0 expects its caller to turn the link
    # From: Issue #1683 | PR #2017
    setup_sh_defines "${dir}/setup.sh" turn_current_when_ready || set_active_channel_dir "${dir}"
    hand_update_over "${dir}/setup.sh" "${dir}/${PROD_STACK_REL}"
}

# What: how an update moves the code: switch, move or stay
# Why: the "nothing to do" check and the move share it
# From: Issue #1683 | PR #2021
update_code_plan() {
    local -n _plan_action="$1" _plan_repo="$2" _plan_channel="$3" _plan_target="$4"
    local install_dir="$5" tag branch dir commit head
    _plan_action=stay _plan_repo="${install_dir}" _plan_target=""
    if install_dir_is prod "${install_dir}"; then
        _plan_repo=$(deploy_prod_repo_root "${install_dir}") || exit $?
    fi
    _plan_channel=$(resolve_lancache_image_channel "${_UPDATE_ENV_FILE}") || exit $?
    require_one_code_choice "${_plan_channel}" ""
    if install_dir_is v0.3 "${install_dir}"; then
        # What: own compose files of the operator stop it
        # Why: they name services that no longer exist
        # From: Issue #1683 | PR #2044
        for dir in "${CHANNEL_STACK_FILES[@]}"; do
            [[ "${dir}" = .env || ! -e "${install_dir}/${dir}" ]] \
                || die "${install_dir}/${dir} belongs to the v0.3 stack; its services have other names now. Move it away and run the update again; what is still needed goes into the new stack dir afterwards. Nothing was changed."
        done
        # What: a lost mount source of the old stack, too
        # Why: the way back could not start that stack again
        # From: Issue #1683 | PR #2044
        head=$(compose_config_value "${install_dir}" "${_UPDATE_ENV_FILE}" '.services[].volumes[]? | select(.type == "bind") | .source') || exit $?
        while IFS= read -r dir; do
            [[ "${dir}" != "${install_dir}"/* || -e "${dir}" ]] \
                || die "${dir} is missing; without it the v0.3 stack could not start again if the update fails. Put it back, for example with: git -C ${install_dir} checkout v0.3.2 -- ${dir#"${install_dir}"/}. Nothing was changed."
        done <<< "${head}"
        _plan_action=switch
        return 0
    fi
    require_usable_checkout "${_plan_repo}"
    tag=$(stack_image_tag "${_UPDATE_ENV_FILE}") || exit $?
    # What: a fixed tag of the stack must name the same code
    # Why: a stored channel word is no choice for this run
    # From: Issue #1683 | PR #2044
    if [[ -n "${LANCACHE_SETUP_GIT_REF:-}" ]] && is_fixed_image_tag "${tag}"; then
        LANCACHE_IMAGE_TAG="${tag}" require_one_code_choice "${_plan_channel}" "${LANCACHE_SETUP_GIT_REF}"
    fi
    # What: another channel's dir or the old root moves
    # Why: each channel runs the code of its own dir
    # From: Issue #1683 | PR #1858
    if [[ -e "${_plan_repo}/.git" ]] && is_channel_layout_repo "${_plan_repo}"; then
        branch=$(checkout_own_branch "${_plan_repo}") || exit $?
        dir=$(channel_code_dir "${_plan_channel}") || exit $?
        if [[ ( -z "${branch}" || -n "${LANCACHE_SETUP_GIT_REF:-}" ) && ! "${_plan_repo}" -ef "${dir}" ]]; then
            _plan_target=$(code_ref_wanted "${_plan_channel}" "${tag}") || exit $?
            # What: the pins are read with this stack's .env
            # Why: only that .env names an own registry
            # From: Issue #1683 | PR #2044
            pin_channel_stack "${_plan_repo}" "${_plan_target}" "${_UPDATE_ENV_FILE}"
            _plan_action=switch
            return 0
        fi
    fi
    _plan_target=$(channel_checkout_target "${_plan_repo}" "${_plan_channel}" "${tag}") || exit $?
    if [[ -z "${_plan_target}" ]]; then
        # What: staying code is updated by its own setup.sh
        # Why: other setup.sh code does not fit its compose
        # From: Issue #1683 | PR #2020
        [[ ! -f "${_plan_repo}/setup.sh" ]] || yes_no_or_die "${_plan_repo}/setup.sh" cmp -s -- "${SCRIPT_DIR}/setup.sh" "${_plan_repo}/setup.sh" \
            || die "The code in ${_plan_repo} stays as it is, and ${SETUP_SH} is another version. Clear the reason above and rerun, or run ${_plan_repo}/setup.sh update ${install_dir}. The stack was not changed."
        return 0
    fi
    pin_channel_stack "${_plan_repo}" "${_plan_target}" "${_UPDATE_ENV_FILE}"
    commit=$(channel_ref_commit "${_plan_repo}" "${_plan_target}") || exit $?
    head=$(commit_of_ref "${_plan_repo}" HEAD) || exit $?
    if [[ "${commit}" = "${head}" ]]; then
        # What: that code is there; its setup.sh goes on
        # Why: only it checks new settings with its compose
        # From: Issue #1683 | PR #2044
        [[ -z "${STACK_SETUP_SH:-}" ]] || exec_setup_sh "${STACK_SETUP_SH}" "nothing was changed." "${COMMAND_LINE[@]}"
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
    env_file=$(runtime_env_file_for_install_dir "$1" write) || exit $?
    complete_env_and_pull "$1" "${env_file}" "nothing was changed." trial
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
        copy_stack_settings "${install_dir}" "${new}/${PROD_STACK_REL}" "${_UPDATE_ENV_FILE}"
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
    old=$(commit_of_ref "${repo_dir}" HEAD) || exit $?
    print_step "Updating repo to ${target} (channel ${channel})"
    sync_repo_to_code_ref "${repo_dir}" "${target}" "" "${_UPDATE_TESTED_COMMIT}"
    new=$(commit_of_ref "${repo_dir}" HEAD) || exit $?
    if [[ "${new}" = "${old}" ]]; then
        print_ok "Repository already at ${new}"
        return 0
    fi
    print_ok "Repository moved ${old} -> ${new}; continuing with its setup.sh"
    export_update_resume_state "${repo_dir}" "${branch}" "${old}" "${install_dir}"
    hand_update_over "${repo_dir}/setup.sh" "${install_dir}"
}

# What: setup.sh $1 finishes the update of stack $2
# Why: older code cannot bring back a stack of this code
# From: Issue #1683 | PR #2044
hand_update_over() {
    local script="$1" install_dir="$2" rc=0
    ! setup_sh_defines "${script}" with_lock || exec_setup_sh "${script}" "the state from before comes back." update "${install_dir}"
    # What: older code runs as a child; this run waits
    # Why: it resumes the timer and knows the way back
    # From: Issue #1683 | PR #2044
    bash "${script}" update "${install_dir}" || rc=$?
    if [[ "${rc}" != 0 ]]; then
        print_warn "The older code in ${script%/*} did not take over the stack (exit ${rc}); this run brings the old state back."
        rc=1
        run_rollback "${_UPDATE_ROLLBACK[@]}" || rc=2
    fi
    [[ "${rc}" = 2 ]] || resume_convergence
    finish_gated_change "${rc}" "${install_dir}" "The older code did not take over the stack; the state from before is back." \
        "The older code did not take over the stack, and going back failed too."
    exit 0
}

# What: hands the update state of stack $4 to the next code
# Why: update_resume_handoff reads exactly these values
# From: Issue #1683 | PR #1858
export_update_resume_state() {
    local repo="$1" baseline="" svc
    export_old_code "${repo}" "$2" "$3"
    # What: every stop from here on brings the old code back
    # Why: a tick would start new code on the old settings
    # From: Issue #1683 | PR #2044
    roll_back_if_stopped "$4" rollback_stack_update "$4"
    for svc in "${!_UPDATE_HEALTH_BASELINE[@]}"; do baseline+="${svc}=${_UPDATE_HEALTH_BASELINE[${svc}]} "; done
    # What: for code without this lock the timer stops here
    # Why: its tick would start containers mid-update
    # From: Issue #1683 | PR #2044
    CONVERGENCE_TIMER_WAS_ACTIVE=0 CONVERGENCE_TIMER_WAS_ENABLED=0
    if { update_is_from_v03 || ! setup_sh_defines "${repo}/setup.sh" with_lock; } && host_unit_active "${CONVERGE_TIMER_UNIT}"; then
        # What: stopped, but still enabled for the next boot
        # Why: v0.4.0 loses both values; it would stay off
        # From: Issue #1683 | PR #2044
        CONVERGENCE_TIMER_WAS_ACTIVE=1
        host_unit_action "${CONVERGE_TIMER_UNIT}" stop
    fi
    # What: SERVICE_WAS_ACTIVE is for an older setup.sh only
    # Why: v0.4.0 stops when its caller does not hand it on
    # From: Issue #1683 | PR #2044
    export LANCACHE_UPDATE_RESUMED=1 LANCACHE_UPDATE_BASELINE="${baseline}" LANCACHE_BACKUP_ROOT="${BACKUP_ROOT}" \
        CONVERGENCE_TIMER_WAS_ACTIVE CONVERGENCE_TIMER_WAS_ENABLED CONVERGENCE_SERVICE_WAS_ACTIVE=0
}

# What: goes on in another setup.sh; a failed exec dies
# Why: bash ends at a failed exec without execfail
# From: Issue #1683 | PR #1912
exec_setup_sh() {
    local script="$1" failed="$2" rc
    shift 2
    [[ -x "${script}" ]] || chmod +x "${script}" || die "Failed to make ${script} executable (exit $?)."
    remove_work_paths
    shopt -s execfail
    exec "${script}" "$@"
    rc=$?
    die "Failed to start ${script} (exit ${rc}); ${failed}"
}

# What: takes the health baseline over after exec
# Why: the gates must compare with the state before
# From: Issue #1683 | PR #1858
update_resume_handoff() {
    local pair
    local -a pairs=()
    [[ -n "${LANCACHE_UPDATE_REPO:-}" ]] \
        || die "LANCACHE_UPDATE_RESUMED is set without the state of the update; rerun setup.sh update without it."
    _UPDATE_HEALTH_BASELINE=()
    list_items_into pairs "${LANCACHE_UPDATE_BASELINE:-}"
    for pair in "${pairs[@]}"; do
        _UPDATE_HEALTH_BASELINE["${pair%%=*}"]="${pair#*=}"
    done
    print_ok "Continuing the update with ${LANCACHE_UPDATE_REPO}/setup.sh"
}

# What: names each container that differs from compose
# Why: a missing, changed or sick container is update work
# From: Issue #1683 | PR #2021
stack_container_drift() {
    local install_dir="$1" env_file="$2" hashes svc want have id
    local -a all=() wanted=()
    # What: a failed lookup is printed as a difference
    # Why: the update then runs and meets the cause itself
    # From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2021
update_pending_reasons() {
    local install_dir="$1" code_action="$2" edited tag want have repo_root plain
    if install_dir_is v0.3 "${install_dir}"; then
        printf 'the stack is from v0.3\n'
        return 0
    fi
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
    # From: Issue #1683 | PR #2044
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
    local install_dir="$1" env_file joined repo_root tag channel
    # What: the same host check and tools as an install
    # Why: an old host may lack what the new code needs
    # From: Issue #1683 | PR #2044
    ensure_stack_requirements_installed
    cd "${install_dir}" || exit $?
    [[ -e "${install_dir}/.env" ]] || _UPDATE_ENV_RENAMED=1
    env_file=$(runtime_env_file_for_install_dir "${install_dir}" write) || exit $?
    set_health_context "${install_dir}" "${env_file}"
    # What: new key names join before the first compose call
    # Why: after git pull the new compose needs them at once
    # From: Issue #1683 | PR #1912
    install_dir_is v0.3 "${install_dir}" || env_key_or_old_name "${_UPDATE_ENV_FILE}" add || exit $?
    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" = 1 ]]; then
        update_resume_handoff
        # What: a kept image tag must name the code now here
        # Why: v0.4.0 moves its code on and keeps the images
        # From: Issue #1683 | PR #2044
        tag=$(stack_image_tag "${_UPDATE_ENV_FILE}") || exit $?
        if is_fixed_image_tag "${tag}" && ! checkout_is_code_of_tag "${LANCACHE_UPDATE_REPO}" "${tag}"; then
            channel=$(resolve_lancache_image_channel "${_UPDATE_ENV_FILE}") || exit $?
            die "LANCACHE_IMAGE_TAG=${tag} keeps the images of ${tag}, and the newer code does not run with them. To update, set LANCACHE_IMAGE_TAG=${channel} in the .env or .env${OVERRIDE_SUFFIX} in ${install_dir}, then run setup.sh update again."
        fi
    else
        # What: an update without work keeps the stack up
        # Why: the backup would stop it for nothing
        # From: Issue #1683 | PR #2021
        local plan_action plan_repo plan_channel plan_target pending project
        # What: the dir must be the one the project uses
        # Why: the backup would stop another install's stack
        # From: Issue #1683 | PR #2020
        project=$(compose_config_value "${install_dir}" "${_UPDATE_ENV_FILE}" --project) || exit $?
        guard_project_is_own update "${install_dir}" "${project}"
        update_code_plan plan_action plan_repo plan_channel plan_target "${install_dir}"
        pending=$(update_pending_reasons "${install_dir}" "${plan_action}") || exit $?
        if [[ -z "${pending}" ]]; then
            # What: old key names leave on a no-op
            # Why: no code move or rollback needs them
            # From: Issue #1683 | PR #1912
            env_key_or_old_name "${_UPDATE_ENV_FILE}" move || exit $?
            revive_convergence "${install_dir}"
            print_ok "Nothing to update: code, image pins and containers are current; the stack keeps running."
            return 0
        fi
        joined=$(lines_joined '; ' "${pending}") || exit $?
        print_ok "Update needed: ${joined}"
        # What: health baseline before sync, backup, restart
        # Why: a later restart bakes regressions into it
        # From: Issue #1391
        print_step "Capturing pre-update health baseline"
        capture_stack_health_baseline "${install_dir}" "${_UPDATE_ENV_FILE}"
    fi

    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]]; then
        [[ "${plan_action}" != move ]] || ! install_dir_is prod "${install_dir}" \
            || prepare_code_move "${install_dir}" "${plan_repo}" "${plan_target}"
        print_step "Creating pre-update rollback backup"
        if ! ( cmd_backup "${install_dir}" ); then
            die "Pre-update rollback backup failed; no update step ran."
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

    # What: the new settings arise beside the ones in use
    # Why: a failed check or pull leaves the stack running
    # From: Issue #1683 | PR #2044
    begin_settings_change "${_UPDATE_ENV_FILE}"
    complete_env_and_pull "${install_dir}" "${SETTINGS_NEW}" "then rerun setup.sh update."
    apply_settings_change "${install_dir}" rollback_stack_update "${install_dir}"

    ! update_is_from_v03 || take_over_v03_data "${LANCACHE_UPDATE_FROM_INSTALL}" "${_UPDATE_ENV_FILE}"
    turn_current_when_ready
    start_changed_stack "${install_dir}" \
        "Update failed its post-update health gate and was rolled back to the pre-update backup. Investigate before retrying." \
        "The update failed its health gate, and the rollback to the pre-update backup failed too."
    ! update_is_from_v03 || retire_v03_stack "${LANCACHE_UPDATE_FROM_INSTALL}"
    retire_old_settings "${install_dir}" "${_UPDATE_ENV_FILE}" || exit $?

    local legacy_ca_root
    legacy_ca_root=$(legacy_repo_root "${install_dir}") || exit $?
    migrate_legacy_ca "${legacy_ca_root}/certs" "${_UPDATE_ENV_FILE}" 1
    # What: the root keeps no code once a channel dir runs
    # Why: a channel switch leaves it behind
    # From: Issue #1683 | PR #2002
    if [[ -e "${DEFAULT_INSTALL_DIR}/.git" && ! "${install_dir}" -ef "${DEFAULT_INSTALL_DIR}/${PROD_STACK_REL}" ]]; then
        migrate_legacy_ca "${DEFAULT_INSTALL_DIR}/certs" "${_UPDATE_ENV_FILE}" 1
        write_lancache_host_services "${install_dir}"
        remove_root_checkout "${DEFAULT_INSTALL_DIR}" "${install_dir}"
    fi
    write_top_setup_sh || print_warn "The stack is updated; use ${SETUP_SH} for now."
    refresh_host_services "${install_dir}"
    resume_convergence
    revive_convergence "${install_dir}"
    print_ok "Stack updated"
}

# What: manual update with backup and health gate
# Why: a failed health check rolls back to the backup
# From: Issue #1683 | PR #1858
cmd_update() {
    local install_dir env_file channel="" tag dir=""
    open_stack install_dir env_file "${1:-}" primary v0.3
    with_lock "${RUN_LOCK}"
    if [[ -z "${STACK_SETUP_SH:-}" ]] && { [[ ! -f "${PROD_COMPOSE}" ]] || install_dir_is v0.3 "${install_dir}"; }; then
        channel=$(resolve_lancache_image_channel "${env_file}") || exit $?
        dir=$(channel_code_dir "${channel}") || exit $?
    fi
    # What: a lone setup.sh first fetches its channel code
    # Why: it has no compose file; v0.3 moves in that dir
    # From: Issue #1683 | PR #2044
    if [[ -n "${channel}" && ! "${SCRIPT_DIR}" -ef "${dir}" ]]; then
        # What: the tag of a v0.3 stack does not count
        # Why: it names code that cannot do this update
        # From: Issue #1683 | PR #2044
        tag=""
        ! is_prod_stack_path "${install_dir}" || tag=$(stack_image_tag "${env_file}") || exit $?
        if is_fixed_image_tag "${tag}"; then
            export LANCACHE_IMAGE_TAG="${tag}"
        fi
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
    open_stack install_dir env_file "$1" noenv
    shift
    local -a up_args=()
    # What: a bare "up" goes through stack_up
    # Why: a service the operator names is started as asked
    # From: Issue #1683 | PR #2021
    if [[ "${1:-}" = "up" ]]; then
        shift
        while [[ $# -gt 0 ]]; do
            case "$1" in
                # What: up options take their value by "="
                # Why: "30" in "--timeout 30" is no service
                # From: Issue #1683 | PR #2044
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
        # What: a start takes the lock only if it is free
        # Why: the holder may wait for this very start
        # From: Issue #1683 | PR #2017
        (( EUID != 0 )) || with_lock --try "${RUN_LOCK}" \
            || print_ok "The start goes on beside it."
        stack_up "${install_dir}" "${env_file}" "${up_args[@]}"
        return
    fi
    stack_compose "${install_dir}" "${env_file}" "$@" || exit $?
}

# What: completes $2 (from: $4), checks it, gets its images
# Why: all this runs before the old stack is touched
# From: Issue #1683 | PR #2044
complete_env_and_pull() {
    local install_dir="$1" env_file="$2" hint="$3" from="${4:-update}" primary=1 repo_root
    migrate_env_for_update "${install_dir}" "${env_file}" "${from}" || exit $?
    [[ "${from}" != new ]] || print_ok ".env written: ${env_file}"
    ! env_is_secondary "${env_file}" || primary=0
    if [[ "${from}" != trial && "${primary}" = 1 ]]; then
        repo_root=$(deploy_prod_repo_root "${install_dir}") || exit $?
        ensure_public_suffix_list "${repo_root}"
    fi
    validate_compose_config "${install_dir}" "${env_file}"
    print_step "Pulling images"
    stack_compose "${install_dir}" "${env_file}" pull \
        || die "Failed to pull the images (exit $?). Check network access and GHCR authentication; ${hint}"
    # What: a trial copy and a secondary get no password
    # Why: it is shown once; a secondary has no Admin UI
    # From: Issue #1683 | PR #2044
    [[ "${from}" != trial && "${primary}" = 1 ]] || return 0
    ensure_ui_password_hash "${env_file}"
    validate_compose_config "${install_dir}" "${env_file}"
}

# What: compose up; unwanted services are only created
# Why: no start undoes a stop by the user or by DHCP off
# From: Issue #1683 | PR #2021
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
    # From: Issue #1683 | PR #2021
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
    printf '%s/%s.stamp\n' "${log_dir}" "${AUTO_UPDATE_TIMER_UNIT%.*}"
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
    local OPENRC_LOOP_STOP=0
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
            "${SETUP_SH}" converge-tick "${stack_dir}" || rc=$?
        else
            "${SETUP_SH}" auto-update "${stack_dir}" || rc=$?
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
    local install_dir env_file auto_update_enabled current_channel current_tag="" deployed_tag="" decision
    local fixed_tag kind
    open_stack install_dir env_file "${1:-}" primary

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
        with_lock "${RUN_LOCK}"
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
    local install_dir="$1" env_file="$2" mode="$3" volume name raw seen row key value count=0
    local -a ui_rows=()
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
        env_file_lines /dev/stdin <<< "${raw}" || die "Cannot read the old Admin UI settings ${name}: ${_ENV_P_ERROR}."
        ui_rows=("${_ENV_P_ROW[@]}")
        for row in "${ui_rows[@]}"; do
            key="${row%%=*}" value="${row#*=}"
            list_has "${row}" "${seen}" && continue
            # What: old ui key names and the raw PHC hash
            # Why: the .env holds UI_AUTH_* and bars "$"
            # From: Issue #1683 | PR #2017
            case "${key}" in
                UI_USER) key=UI_AUTH_USER ;;
                UI_PASSWORD_HASH)
                    key=UI_AUTH_PASSWORD_HASH
                    if [[ "${value}" == '$'* ]]; then
                        value=$(phc_env_form "${value}") || exit $?
                    fi
                    ;;
                *) ;;
            esac
            adopt_old_env_value "${key}" "${value}" "${env_file}" "the old Admin UI settings ${name}" \
                "Change it in the Admin UI of the running version" || exit $?
            count=$((count + 1))
        done
        [[ "${count}" -eq 0 ]] || print_ok "Merged ${count} Admin UI setting(s) from ${name} into ${env_file}"
        return 0
    fi
    # What: "retire": the copy marks this state as merged
    # Why: a run that failed later must be able to repeat it
    # From: Issue #1683 | PR #2017
    local dir
    dir=$(volume_dir "${volume}") || exit $?
    cmp -s "${dir}/${name}" "${dir}/${name}.merged" || copy_with_attributes --content "${dir}/${name}" "${dir}/${name}.merged"
}

# What: sets key $1 to $2 from old file $4 in env file $3
# Why: old files allow characters that the .env bars
# From: Issue #1683 | PR #2017
adopt_old_env_value() {
    env_value_is_safe "$2" \
        || die "$1 in $4 holds a character the .env cannot keep (${ENV_UNSAFE_CHARS_TEXT}). $5, then rerun setup.sh update."
    set_env_key "$1" "$2" "$3"
}

# What: syncs the auto-update timer with .env $1; $2: for on
# Why: the .env decides; "enable" alone waits for the boot
# From: Issue #1683 | PR #1858
reconcile_auto_update_timer_state() {
    local env_file="$1" desired unit="${AUTO_UPDATE_TIMER_UNIT}" unit_name action=off
    if ! host_unit_exists "${unit}"; then
        unit_name=$(host_unit_name "${unit}") || exit $?
        print_skip "Syncing the auto-update timer: ${unit_name} is not installed"
        return 0
    fi
    desired=$(env_flag AUTO_UPDATE_ENABLED "${env_file}") || exit $?
    [[ "${desired}" != 1 ]] || action="${2:-on}"
    host_unit_action "${unit}" "${action}"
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
    local stack_dir="${1:-}" rc=0 unit_name unit_cmd
    # What: a tick beside a running setup.sh does nothing
    # Why: the next tick repairs what is left
    # From: Issue #1683 | PR #2017
    with_lock --try "${RUN_LOCK}" || return 0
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
    local install_dir env_file

    install_dir=$(resolve_stack_dir "${1:-}") || exit $?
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

# What: who listens on the ports of stack $1; empty: nobody
# Why: a foreign program there keeps a container down
# From: Issue #1683 | PR #2044
stack_port_listeners() {
    local listeners
    local -a binds=()
    stack_binds_into binds "$1" "$2"
    port_holders_into listeners "" "" "${binds[@]}"
    printf '%s' "${listeners:-    no program listens on them$'\n'}"
}

# What: shows the state of stack $1 with .env $2
# Why: debug and the log bundle must see the same facts
# From: Issue #1683 | PR #2044
show_stack_state() {
    local install_dir="$1" env_file="$2" log_lines="$3" cache_dir addrs svc
    local -a services=()
    print_step "Container status"
    stack_compose "${install_dir}" "${env_file}" ps || print_error "docker compose ps failed (exit $?)."
    # What: logs of every service the compose files define
    # Why: a fixed list misses profile services
    # From: Issue #1683 | PR #1858
    if (( log_lines > 0 )); then
        print_step "Logs (last ${log_lines} lines per service)"
        stack_services_into services "${install_dir}" "${env_file}" \
            || print_error "Cannot list the compose services of ${install_dir} (exit $?)."
        for svc in "${services[@]}"; do
            printf '\n%s--- %s ---%s\n' "${BOLD}" "${svc}" "${RESET}"
            stack_compose "${install_dir}" "${env_file}" logs --tail="${log_lines}" "${svc}" 2>&1 \
                || print_error "Logs of ${svc} failed (exit $?)."
        done
    fi
    print_step "Disk space and cache usage"
    df -h || print_error "df failed (exit $?)."
    if ! cache_dir=$(prod_state_dir_for_key CACHE_DIR "${env_file}"); then
        print_error "Cannot resolve the cache directory."
    elif [[ -d "${cache_dir}" ]]; then
        du -sh "${cache_dir}" || print_error "Failed to measure ${cache_dir} (exit $?)."
    else
        print_warn "Directory not found: ${cache_dir}"
    fi
    print_step "Network (LAN IPs)"
    if addrs=$(host_ipv4_addresses lan); then
        print_host_addresses "${addrs}"
    else
        print_host_addresses_failed "$?"
    fi
    print_step "Ports of the stack"
    ( stack_port_listeners "${install_dir}" "${env_file}" ) || print_error "Cannot check the ports (exit $?)."
    # What: the gate's functional probe, in a subshell
    # Why: it shows the cause an update would stop on
    # From: Issue #1683 | PR #1858
    print_step "Health checks"
    set_health_context "${install_dir}" "${env_file}"
    if ( verify_stack_functional_health ); then
        print_ok "The functional probe of the health gate passes"
    else
        print_warn "The functional probe of the health gate fails; see above."
    fi
}

# What: read-only diagnostics that never repair
# Why: they run when the stack state is unknown
# From: Issue #1683 | PR #1858
cmd_debug() {
    local install_dir env_file log_lines
    open_stack install_dir env_file "${1:-}" noenv
    log_lines=$(prod_env_default SETUP_STATUS_LOG_LINES) || exit $?
    show_stack_state "${install_dir}" "${env_file}" "${log_lines}"
}

# What: path of the SOT dir $1 below the SOT dir $2
# Why: the host has the same tree under another root
# From: Issue #1683 | PR #2044
sot_dir_below() {
    local dir base
    dir=$(prod_env_default "$1") || exit $?
    base=$(prod_env_default "$2") || exit $?
    [[ "${dir}" == "${base}"/* ]] || die "$1 (${dir}) is not below $2 (${base})."
    printf '%s\n' "${dir#"${base}"/}"
}

# What: "KEY generator" rows of one owner, or a key's kind
# Why: only the SOT says which generator a secret needs
# From: Issue #1683 | PR #1912
managed_secret_rows() {
    local owner="$1" key="${2:-}" rows
    rows=$(lancache_sot_list managed_secrets runtime) || exit $?
    awk -v o="${owner}" -v k="${key}" '$3 == o && (k == "" || $1 == k) { print $1, $2 }' <<< "${rows}"
}

# What: true for a managed secret or a secret-shaped key
# Why: no secret may show in a bundle or an error text
# From: Issue #762 | PR #2017
env_key_is_secret() {
    local key="$1" managed
    managed=$(sot_list_keys managed_secrets) || exit $?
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
    local key env_file value keys i _ENV_P_FILE_ONLY=1

    keys=$(sot_list_keys managed_secrets) || exit $?
    while IFS= read -r key; do
        [[ -n "${key}" ]] && key_set["${key}"]=1
    done <<< "${keys}"
    # What: every form a secret can take in the bundle
    # Why: value and raw text of each statement differ
    # From: Issue #1683 | PR #2044
    for env_file in "${env_files[@]}"; do
        [[ -f "${env_file}" ]] || continue
        # What: also an unreadable file gives its secrets
        # Why: container logs may hold them
        # From: Issue #1683 | PR #2044
        env_file_lines "${env_file}" \
            || print_warn "${env_file} is withheld from the bundle: setup.sh cannot read it (${_ENV_P_ERROR})." >&2
        for i in "${!_ENV_P_KEY[@]}"; do
            key="${_ENV_P_KEY[i]}"
            env_key_is_secret "${key}" || continue
            key_set["${key}"]=1
            value="${_ENV_P_RAW[i]}"
            ! _env_line_value "${i}" || forms+=("${_ENV_P_VALUE}")
            forms+=("${value}" "${value%% \#*}")
            value="${value#[\"\']}"
            forms+=("${value%[\"\']}" "${value%%[\"\']*}")
        done
    done
    for key in "${!key_set[@]}"; do
        _ENV_P_FILE_ONLY=""
        ! _env_process_value "${key}" || forms+=("${_ENV_P_PROC}")
    done

    # What: a value also shows with $ written as $$
    # Why: compose config escapes $ that way
    # From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2044
output_with_exit() {
    local text rc=0
    text=$("$@" 2>&1) || rc=$?
    [[ "${rc}" -eq 0 ]] || text+="${text:+$'\n'}(exit ${rc})"
    printf '%s\n' "${text}"
}

# What: the versions of Docker and Compose, one line each
# Why: install and the log bundle show the same two lines
# From: Issue #1683 | PR #2044
docker_versions() {
    output_with_exit docker --version
    output_with_exit compose_v2_version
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
    local src="$1" i n
    local -a hidden=()
    if [[ ! -f "${src}" ]]; then
        print_skip "Redacting ${src}: the file does not exist; its copy stays empty"
        return 0
    fi
    # What: an unreadable file is left out of the bundle
    # Why: no line of it can be known to hold no secret
    # From: Issue #1683 | PR #2044
    if ! env_file_lines "${src}"; then
        printf '# %s withheld: setup.sh cannot read it (%s)\n' "${src##*/}" "${_ENV_P_ERROR}"
        return 0
    fi
    for i in "${!_ENV_P_KEY[@]}"; do
        ! env_key_is_secret "${_ENV_P_KEY[i]}" || hidden[_ENV_P_LINE[i]]="${_ENV_P_KEY[i]}"
    done
    for n in "${!_ENV_P_TEXT[@]}"; do
        if [[ -n "${hidden[n + 1]:-}" ]]; then
            printf '%s=[REDACTED]\n' "${hidden[n + 1]}"
        else
            printf '%s\n' "${_ENV_P_TEXT[n]}"
        fi
    done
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
    local install_dir env_file dest_root dest
    open_stack install_dir env_file "${1:-}" noenv
    dest_root=$(realpath -m "${OPT["--dest"]:-${BACKUP_ROOT}}") || exit $?

    local -a env_files
    env_files_into env_files "${env_file}"

    local stamp archive kern_ver upt_ver os_name os_ver_id os_ver_num
    stamp=$(utc_stamp) || exit $?
    dest="${dest_root}/.create-logs-for-issue-${stamp}"
    umask 077 || exit $?

    # What: the exit frame removes the workspace as well
    # Why: it holds secrets and must not outlive this run
    # From: Issue #1683 | PR #2017
    on_exit ""
    WORK_PATHS+=("${dest}")
    make_dir "${dest_root}" "${dest}/logs" "${dest}/env" "${dest}/known-good-snapshots"
    work_path secrets_file
    chmod 600 "${secrets_file}" || die "Failed to restrict ${secrets_file} (exit $?)."

    print_step "Collecting diagnostic bundle for issue report"

    logbundle_collect_secret_values "${env_files[@]}" > "${secrets_file}" \
        || die "Cannot collect the secret values to redact (exit $?); no log bundle was written."

    # What: writes Docker, Compose, kernel and distro facts
    # Why: the fuller version strings help triage
    # From: Issue #1683 | PR #1858
    {
        printf 'Generated: %s UTC\n' "${stamp}"
        printf 'Install directory: %s\n' "${install_dir}"
        docker_versions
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
        # What: uptime, memory and processes of the host
        # Why: load and memory help to triage a report
        # From: Issue #1683 | PR #1980
        upt_ver=$(output_with_exit uptime) || exit $?
        printf '\nUptime: %s\n' "${upt_ver}"
        printf '\nMemory:\n'
        output_with_exit free -m
        # What: program names only, no command lines
        # Why: foreign secrets in there would become public
        # From: Issue #1683 | PR #2044
        printf '\nProcesses (by memory):\n'
        output_with_exit ps -eo user,pid,pcpu,pmem,rss,stat,etime,comm --sort=-rss
    } | logbundle_redact_stream "${secrets_file}" > "${dest}/host-facts.txt" || exit $?

    print_step "Container status and configuration"
    logbundle_capture "${secrets_file}" "${dest}/stack-state.txt" show_stack_state "${install_dir}" "${env_file}" 0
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
    kea_dir=$(prod_state_dir_for_key KEA_DATA_DIR "${env_file}") || exit $?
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
  host-facts.txt              Docker/Compose versions, kernel, uptime, memory, processes
  stack-state.txt              containers, disk, cache, LAN IPs, ports of the stack, health (as setup.sh debug)
  compose-config.txt           docker compose config (resolved)
  logs/<service>.log           docker compose logs --tail=${log_lines} per service
  env/.env, env/.env${OVERRIDE_SUFFIX}      configuration, with secrets redacted
  known-good-snapshots/        directory listings only (no file content)

Every credential-shaped value (API keys, TSIG keys, passwords, tokens) has
been replaced with [REDACTED] everywhere it could appear in this bundle.
Review the contents before attaching this archive to a GitHub issue --
automatic upload is intentionally not part of this tool.
EOF

    archive=$(archive_path "${dest_root}" lancache-ng-issue-logs "${stamp}") || exit $?
    write_compressed_tar "${archive}" "${dest_root}" "${dest##*/}" || exit $?

    print_ok "Diagnostic bundle written: ${archive}"
    printf '\n%sAttach this file to your GitHub issue:%s %s\n\n' "${BOLD}" "${RESET}" "${archive}"
)

# What: rolls the stack, Kea or a zone back to a state
# Why: works when the Admin UI is unreachable
# From: Issue #1683 | PR #1858
cmd_reset_to_last_known_good_config() {
    local service="${1:-}" install_dir="" snapshot_id="" zone="" assume_yes="${OPT["--yes"]:-0}"
    local -a rest=("${@:2}")
    # What: users name a service either way
    # Why: one name from here on; pdns is dns, dhcp is kea
    # From: Issue #1683 | PR #1912
    case "${service}" in
        pdns) service=dns ;;
        dhcp) service=kea ;;
        *) ;;
    esac
    # What: the next word: a path, or a dir with a stack
    # Why: a zone may be named like a dir that lies here
    # From: Issue #1683 | PR #2044
    local here=""
    [[ -z "${rest[0]:-}" || ! -d "${rest[0]}" ]] || here=$(resolve_stack_dir "${rest[0]}") || exit $?
    if [[ "${rest[0]:-}" == */* || -f "${here:-/dev/null}/docker-compose.yml" ]]; then
        install_dir="${rest[0]}"
        rest=("${rest[@]:1}")
    fi
    # What: then zone and snapshot (DNS) or snapshot (Kea)
    # Why: DNS snapshots are per zone; Kea has one file
    # From: Issue #1683 | PR #2017
    if [[ "${service}" = dns ]]; then
        zone="${rest[0]:-}" snapshot_id="${rest[1]:-}"
    else
        snapshot_id="${rest[0]:-}"
    fi

    case "${service}" in
        stack | kea | dns) ;;
        *)
            print_command_help reset-to-last-known-good-config >&2 || exit $?
            [[ -n "${service}" ]] || die "reset-to-last-known-good-config needs a service."
            die "Unknown service '${service}' for reset-to-last-known-good-config."
            ;;
    esac

    # What: each service names its list and its command
    # Why: choose, ask, roll back and report are the same
    # From: Issue #1683 | PR #2044
    local env_file ui_svc dhcp_svc what entries body kea_host any_ip unread="Unrecognized snapshot list from the ui"
    local -a run=()
    open_stack install_dir env_file "${install_dir}" primary
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    case "${service}" in
        stack)
            what="the whole stack" run=("${ui_svc}" lancache-ng system snapshot restore)
            body=$(stack_exec "${install_dir}" "${env_file}" "${ui_svc}" lancache-ng system snapshot list) || exit $?
            entries=$(json_value '.answer.snapshots[] | "\(.id) \(.created_unix)"' "${body}") \
                || die "${unread}: ${body}"
            ;;
        kea)
            # What: Kea is called inside the dhcp container
            # Why: needs no ui; 0.0.0.0 is no target
            # From: Issue #1683 | PR #2044
            dhcp_svc=$(prod_env_default DHCP_SERVICE) || exit $?
            kea_host=$(env_or_sot_default KEA_CTRL_ADDRESS "${env_file}") || exit $?
            any_ip=$(prod_env_default ANY_BIND_IP) || exit $?
            [[ "${kea_host}" != "${any_ip}" ]] || kea_host=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
            what="Kea" run=(-e "DHCP_API_HOST=${kea_host}" "${dhcp_svc}" lancache-ng dhcp kea-rollback)
            entries=$(kea_snapshots "${env_file}") || exit $?
            ;;
        *)
            body=$(stack_exec "${install_dir}" "${env_file}" "${ui_svc}" lancache-ui zone-snapshots) || exit $?
            if [[ -z "${zone}" ]]; then
                entries=$(json_value '.zones | to_entries[] | select(.value | length > 0) | .key' "${body}") \
                    || die "${unread}: ${body}"
                [[ -n "${entries}" ]] || entries=none
                print_step "Zones with known-good snapshots"
                printf '  %s\n' "${entries//$'\n'/$'\n'  }"
                die "A zone is required for the dns/pdns target (PowerDNS tracks snapshots per zone, unlike Kea's single config file). See: ./setup.sh reset-to-last-known-good-config --help"
            fi
            # What: the ui lists a zone with a final dot
            # Why: dns_name_normalized cuts that dot off
            # From: Issue #1683 | PR #1858
            zone=$(dns_name_normalized "${zone}") || exit $?
            zone+=.
            what="the zone ${zone}" run=("${ui_svc}" lancache-ui zone-rollback "${zone}")
            entries=$(json_value ".zones[\$zone][]? | \"\(.id) \(.created_unix)\"" "${body}" --arg zone "${zone}") \
                || die "${unread}: ${body}"
            ;;
    esac
    choose_snapshot snapshot_id "${entries}" "${what}"
    confirm_unless_yes "${assume_yes}" "Roll ${what} back to snapshot ${snapshot_id} now? This applies immediately."
    with_lock "${RUN_LOCK}"
    print_step "Rolling ${what} back to snapshot ${snapshot_id}"
    body=$(stack_exec "${install_dir}" "${env_file}" "${run[@]}" "${snapshot_id}") || exit $?
    json_value '.answer.report[]?' "${body}" | sed 's/^/  /' || exit $?
    entries=$(json_value '.restored // .answer.ok // ""' "${body}") || die "Unrecognized rollback answer: ${body}"
    [[ -n "${entries}" ]] || die "The rollback of ${what} is not complete; run it again: ${body}"
    print_ok "${what^} rolled back to known-good snapshot ${snapshot_id}."
    [[ "${service}" != dns ]] || print_ok "PowerDNS sends NOTIFY; secondaries pull the zone by AXFR."
}

# What: Kea snapshots as "id seconds", newest first
# Why: kea-snapshots of the program needs the ui
# From: Issue #1683 | PR #2044
kea_snapshots() {
    local root dir file entry id entries=""
    root=$(prod_state_dir_for_key KEA_DATA_DIR "$1") || exit $?
    dir=$(sot_dir_below KEA_CONFIG_SNAPSHOT_DIR KEA_DATA_DIR) || exit $?
    file=$(prod_env_default KEA_CONFIG_SNAPSHOT_FILE) || exit $?
    for entry in "${root}/${dir}"/*/; do
        id="${entry%/}" id="${id##*/}"
        # What: a finished snapshot only; ids sort by age
        # Why: 10#, as zero-padded ids would parse as octal
        # From: Issue #1683 | PR #1858
        [[ "${id}" =~ ^[0-9]+$ && -f "${entry}${file}" ]] || continue
        entries="${id} $((10#${id} / 1000000000))${entries:+$'\n'}${entries}"
    done
    printf '%s' "${entries}"
}

# What: posts $4 to $2 at URL $3; every failure ends the run
# Why: the text must say if the link or the request failed
# From: Issue #1683 | PR #2044
http_post_or_die() {
    local -n _post_out="$1"
    local who="$2" url="$3" out code
    # What: body on stdin; 600 s for a reply
    # Why: argv shows secrets; a save in the UI takes time
    # From: Issue #1683 | PR #2044
    out=$(printf '%s' "$4" | curl "${CURL_LIMITS[@]}" --speed-time 600 -sS -w '\n%{http_code}' \
        -H "Content-Type: application/json" --data-binary @- "${url}") \
        || die "Failed to connect to ${who} at ${url}. $5"
    code="${out##*$'\n'}"
    _post_out="${out%$'\n'*}"
    [[ "${code}" =~ ^[0-9]{3}$ ]] || die "Unrecognized response from ${who} at ${url}."
    [[ "${code}" == 2* ]] || die "${who^} rejected the request with HTTP ${code}. $6 Response: ${_post_out}"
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

# What: lists snapshots "id seconds" $2 of $3, newest first
# Why: the operator must see what a rollback can go to
# From: Issue #1683 | PR #2044
choose_snapshot() {
    local -n _snapshot_ref="$1"
    local what="$3" idx id when
    local -a entries=()
    [[ -n "$2" ]] || die "No known-good snapshot of ${what} found."
    mapfile -t entries <<< "$2" || exit $?
    print_step "Known-good snapshots of ${what} (oldest first)"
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
    list_has "${_snapshot_ref}" "${entries[@]%% *}" || die "Snapshot '${_snapshot_ref}' of ${what} not found."
}

# What: asks $2 unless --yes was given ($1); no ends the run
# Why: nothing changes without an explicit yes
# From: Issue #1683 | PR #1985
confirm_unless_yes() {
    [[ "$1" != 1 ]] || return 0
    confirm "$2" "N" || die "Cancelled; nothing was changed."
}

# What: runs "exec" words $3.. in a container; last line
# Why: rollbacks are commands of the program in there
# From: Issue #1683 | PR #1858
stack_exec() (
    local install_dir="$1" env_file="$2" out rc=0
    shift 2
    out=$(stack_compose "${install_dir}" "${env_file}" exec -T "$@" 2>&1) || rc=$?
    [[ ${rc} -eq 0 ]] || die "$* failed in its container (exit ${rc}): ${out}"
    # What: the answer is the last line; others go to stderr
    # Why: a warning of compose must not vanish
    # From: Issue #1683 | PR #2044
    [[ "${out}" != *$'\n'* ]] || printf '%s\n' "${out%$'\n'*}" >&2
    printf '%s\n' "${out##*$'\n'}"
)

# What: rows $4.. or the old .env back, then a healthy stack
# Why: a change that fails a check must not stay active
# From: Issue #1683 | PR #2017
rollback_env_keys() {
    local install_dir="$1" env_file="$2" what="$3"
    put_code_back || return 1
    if (( $# > 3 )); then
        ( env_keys_write "${env_file}" "${@:4}" ) \
            || { print_error "Failed to write the previous ${what} back into ${env_file} (exit $?)."; return 1; }
    else
        put_settings_back || return 1
        # What: the .env that counts now, maybe elsewhere
        # Why: --rotate moves an old one out of deploy/prod
        # From: Issue #1683 | PR #2044
        _UPDATE_ENV_FILE=$(runtime_env_file_for_install_dir "${install_dir}") || return 1
    fi
    # What: the same start as on the way there
    # Why: up -d alone leaves the ui on the dropped values
    # From: Issue #1683 | PR #2044
    apply_stack_update_ordered "${install_dir}" \
        || { print_error "The stack with the previous ${what} ${START_FAILED_TEXT}."; return 1; }
    print_warn "Back to the previous ${what}"
}

# What: asks before a changed setting is applied
# Why: a no ends the run without an error
# From: Issue #1683 | PR #2044
confirm_apply_changes() {
    confirm "Apply changes?" "N" || { printf "\n  Cancelled.\n\n"; exit 0; }
}

# What: dies unless each row of $2.. takes effect
# Why: a .env.local value would make the change void
# From: Issue #1683 | PR #2020
require_env_changes_apply() {
    local env_file="$1" pair
    shift
    for pair in "$@"; do
        # What: KEY alone means: this key goes
        # Why: no value in .env.local can be the wanted one
        # From: Issue #1683 | PR #2044
        [[ "${pair}" = *=* ]] || { die_if_env_local_sets "${pair}" "${env_file}"; continue; }
        validate_env_value "${pair%%=*}" "${pair#*=}"
        die_if_env_local_sets "${pair%%=*}" "${env_file}" "${pair#*=}"
    done
}

# What: stack $1, .env $2, name $3, options, KEY=VALUE rows
# Why: a setting that breaks the stack must not stay active
# From: Issue #1683 | PR #2017
apply_env_change_gated() {
    local install_dir="$1" env_file="$2" what="$3" hint="" check="" saved="Already set in"
    local failed="The new $3 did not work after the start; the stack is back to the previous $3."
    local -a only=() way_back=(rollback_env_keys "$1" "$2" "$3")
    shift 3
    while [[ "$1" = --* ]]; do
        case "$1" in
            --hint) hint=" $2"; shift ;;
            --check) check="$2"; shift ;;
            --only) only=("$2"); shift ;;
            # What: the change stays, even without a start
            # Why: a lockout must end with Docker down, too
            # From: Issue #1683 | PR #2044
            --keep) way_back=() failed="The new ${what} is saved, but its start failed." ;;
            *) die "Unknown option of a settings change: $1" ;;
        esac
        shift
    done
    # What: no other run while the change is applied
    # Why: both recreate the same containers and collide
    # From: Issue #1683 | PR #2017
    with_lock "${RUN_LOCK}"
    on_exit settings_exit
    set_health_context "${install_dir}" "${env_file}" "${only[@]}"
    if (( ${#way_back[@]} > 0 )); then
        print_step "Capturing health baseline"
        capture_stack_health_baseline "${install_dir}" "${env_file}" "${only[@]}"
    fi
    print_step "Saving configuration"
    begin_settings_change "${env_file}"
    env_keys_write "${SETTINGS_NEW}" "$@"
    yes_no_or_die "${env_file}" cmp -s -- "${SETTINGS_BEFORE}" "${SETTINGS_NEW}" || saved="Updated:"
    (( ${#way_back[@]} == 0 )) || validate_compose_config "${install_dir}" "${SETTINGS_NEW}"
    apply_settings_change "${install_dir}" "${way_back[@]}"
    print_ok "${saved} ${env_file} (${*%%=*})"
    start_changed_stack "${install_dir}" "${failed}${hint}" \
        "The new ${what} did not work after the start, and going back to the previous ${what} failed too." "${check}"
}

# What: turns the Admin UI sign-in off after a lockout
# Why: a locked-out user needs a way back in
# From: Issue #1683 | PR #1985
cmd_reset_sign_in() {
    local install_dir assume_yes="${OPT["--yes"]:-0}" env_file ui_svc
    # What: hash and password out, open UI on in the .env
    # Why: no hash and no opt-out stop the ui (fail closed)
    # From: Issue #1683 | PR #2020
    local -a changes=(UI_AUTH_PASSWORD UI_AUTH_PASSWORD_HASH= ALLOW_INSECURE_UI=true)
    open_stack install_dir env_file "${1:-}" primary write
    require_env_changes_apply "${env_file}" "${changes[@]}"
    print_warn "This removes the Admin UI password. Until you set a new one, anyone in the LAN can open the Admin UI."
    confirm_unless_yes "${assume_yes}" "Turn the Admin UI sign-in off now?"
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    apply_env_change_gated "${install_dir}" "${env_file}" "sign-in setting" --keep --only "${ui_svc}" \
        --hint "Sign-in is off once the ui container starts again." "${changes[@]}"
    print_ok "Admin UI sign-in is off. Set a new user name and password under General, Sign-in."
}

# What: reconfigures IPs of an existing install
# Why: a new LAN address must not need a new install
# From: Issue #1683 | PR #1858
cmd_update_ip() {
    # What: only the runtime .env holds IPs; compose derives
    # Why: dns gets its IPs from IP_HTTP and IP_HTTPS
    # From: Issue #1683 | PR #1858
    local install_dir deploy_env
    print_title_box "Reconfigure IPs"
    open_stack install_dir deploy_env "${1:-}" primary write
    print_step "Reading current configuration"

    local current_ip_http current_ip_https
    local -A new_ips=([IP_HTTPS]="")
    current_ip_http=$(get_env_var IP_HTTP "${deploy_env}") || exit $?
    current_ip_https=$(get_env_var IP_HTTPS "${deploy_env}") || exit $?

    # What: defaults for UI_BIND_IP and DHCP DNS follow IP_*
    # Why: only install-time default values may be rewritten
    # From: Issue #1683 | PR #1858
    local current_ui_bind_ip current_dhcp_mode ui_bind_row
    local current_dhcp_dns_primary current_dhcp_dns_secondary
    current_ui_bind_ip=$(get_env_var UI_BIND_IP "${deploy_env}") || exit $?
    current_dhcp_mode=$(get_env_var DHCP_MODE "${deploy_env}") || exit $?
    current_dhcp_dns_primary=$(get_env_var DHCP_DNS_PRIMARY "${deploy_env}") || exit $?
    current_dhcp_dns_secondary=$(get_env_var DHCP_DNS_SECONDARY "${deploy_env}") || exit $?

    printf "\n"
    print_values "Current configuration" "HTTP IP" "${current_ip_http:-none}" "HTTPS IP" "${current_ip_https:-none}"

    print_step "Prompt for new IPs"

    ask_setting new_ips IP_HTTP "New HTTP mode IP" "${current_ip_http}"

    # What: the HTTPS IP only while HTTPS mode is on
    # Why: HTTPS is optional; HTTP mode keeps it empty
    # From: Issue #1683 | PR #1858
    if https_mode_is_on "${deploy_env}"; then
        printf "\n"
        ask_setting new_ips IP_HTTPS "New HTTPS mode IP" "${current_ip_https}"
    fi
    # What: every port free on the new IPs; own ones kept
    # Why: a busy one fails only at container start
    # From: Issue #1683 | PR #2017
    local own_binds="" new_ui_bind_ip="${current_ui_bind_ip}"
    if [[ -n "${current_ip_http}" ]]; then
        own_binds_into own_binds "${install_dir}" "${deploy_env}"
    fi
    [[ "${current_ui_bind_ip}" != "${current_ip_http}" ]] || new_ui_bind_ip="${new_ips[IP_HTTP]}"
    choose_addresses "new_ips[IP_HTTP]" "new_ips[IP_HTTPS]" IP_HTTP IP_HTTPS "${own_binds}" "nothing was changed." 0 \
        "${install_dir}" "${deploy_env}" "UI_BIND_IP=${new_ui_bind_ip}"

    printf "\n"
    print_values "New configuration" "HTTP IP" "${new_ips[IP_HTTP]}" "HTTPS IP" "${new_ips[IP_HTTPS]:-none}"

    local -a changes=("IP_HTTP=${new_ips[IP_HTTP]}" "IP_HTTPS=${new_ips[IP_HTTPS]}")
    # What: UI_BIND_IP goes while it equals the old IP
    # Why: compose then derives it; another address stays
    # From: Issue #666 | PR #745
    if [[ -n "${current_ui_bind_ip}" ]]; then
        ui_bind_row=$(env_row_unless_default UI_BIND_IP "${current_ui_bind_ip}" "${current_ip_http}") || exit $?
        [[ "${ui_bind_row}" = *=* ]] || changes+=("${ui_bind_row}")
    fi
    # What: rewrites DHCP DNS while it equals old IP
    # Why: dnsmasq-proxy reads these; Kea derives its own
    # From: Issue #1683 | PR #1858
    if [[ "${current_dhcp_mode}" = "dnsmasq-proxy" ]]; then
        if [[ -n "${current_dhcp_dns_primary}" && "${current_dhcp_dns_primary}" = "${current_ip_http}" ]]; then
            changes+=("DHCP_DNS_PRIMARY=${new_ips[IP_HTTP]}")
        fi
        if [[ -n "${current_dhcp_dns_secondary}" && "${current_dhcp_dns_secondary}" = "${current_ip_https}" ]]; then
            changes+=("DHCP_DNS_SECONDARY=${new_ips[IP_HTTPS]}")
        fi
    fi
    # What: refusals come before the host gets a new IP
    # Why: they say that nothing was changed
    # From: Issue #1683 | PR #2017
    require_env_changes_apply "${deploy_env}" "${changes[@]}"
    confirm_apply_changes
    with_lock "${RUN_LOCK}"
    ensure_host_ipv4 "${current_ip_http}" "${new_ips[IP_HTTP]}" "${new_ips[IP_HTTPS]}"
    apply_env_change_gated "${install_dir}" "${deploy_env}" IPs \
        --hint "Check that the new IPs are assigned to this host." "${changes[@]}"

    print_result_banner '0;32' "Reconfiguration complete!"
    print_client_dns "${new_ips[IP_HTTP]}" "${new_ips[IP_HTTPS]}"
}

# What: true if the live recursor config matches the setting
# Why: a bad value keeps the old recursor file in place
# From: Issue #1918 | PR #1858
dns_upstream_is_live() {
    local install_dir="$1" env_file="$2" servers="$3" cid conf_rc="" conf dns_svc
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
    print_error "The recursor config in the dns container does not match the setting after ${wait}s (last read exit ${conf_rc})."
    return 1
}

# What: one read of the recursor file, live check
# Why: a failed read must not pass for a missing setting
# From: Issue #1918
_dns_upstream_conf_round() {
    local ok=1 server
    conf_rc=0
    docker exec "${cid}" grep -q -e 'forward_zones_recurse:' "${conf}" || conf_rc=$?
    case "${conf_rc}" in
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
# From: Issue #1683 | PR #2044
print_upstream_block() {
    local reverse=off zones="" unsigned=""
    [[ "$5" != 1 ]] || reverse=on
    # What: without a server these two rows are left out
    # Why: "all" would read as if names were forwarded
    # From: Issue #1683 | PR #2044
    [[ -z "$2" ]] || zones="${3:-all}" unsigned="${4:-none}"
    print_values "$1" "DNS servers" "${2:-none (LanCache-NG resolves names itself)}" "Forwarded domains" "${zones}" \
        "No DNSSEC" "${unsigned}" "Local PTR zones" "${reverse}"
}

# What: shows and changes the upstream DNS of an install
# Why: set, change or remove it without a reinstall
# From: Issue #1918 | PR #1858
cmd_configure_upstream_dns() {
    local install_dir env_file
    print_title_box "External DNS server"
    open_stack install_dir env_file "${1:-}" primary write
    print_step "Reading current configuration"

    local old_servers old_zones old_unsigned old_reverse dhcp_mode key default row
    local -A net=()
    local DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES DNS_LOCAL_REVERSE_ZONES
    local -a changes=()
    old_servers=$(get_env_var DNS_UPSTREAM_SERVERS "${env_file}") || exit $?
    old_zones=$(get_env_var DNS_UPSTREAM_ZONES "${env_file}") || exit $?
    old_zones=$(dns_forward_zones_form "${old_zones}") || exit $?
    old_unsigned=$(get_env_var DNS_UPSTREAM_UNSIGNED_ZONES "${env_file}") || exit $?
    old_reverse=$(env_flag DNS_LOCAL_REVERSE_ZONES "${env_file}") || exit $?
    dhcp_mode=$(env_or_sot_default DHCP_MODE "${env_file}") || exit $?
    for key in IP_HTTP IP_HTTPS DNS_EXTRA_LAN_DOMAINS DNS_PRIVATE_REVERSE_ZONES; do
        net["${key}"]=$(get_env_var "${key}" "${env_file}") || exit $?
    done
    net[DHCP_DOMAIN]=$(env_or_sot_default DHCP_DOMAIN "${env_file}") || exit $?

    printf "\n"
    print_upstream_block "Current configuration" "${old_servers}" "${old_zones}" "${old_unsigned}" "${old_reverse}"

    print_step "Prompt for the new setting"

    # What: reverse zones first; those here are local
    # Why: a zone of this stack is never forwarded
    # From: Issue #1683 | PR #2020
    prompt_dns_local_reverse_zones "${old_reverse}" "${dhcp_mode}"
    prompt_dns_upstream "${old_servers}" "${old_zones}" "${old_unsigned}" net || exit $?
    if [[ "${DNS_UPSTREAM_SERVERS}" = "${old_servers}" && "${DNS_UPSTREAM_ZONES}" = "${old_zones}" \
        && "${DNS_UPSTREAM_UNSIGNED_ZONES}" = "${old_unsigned}" \
        && "${DNS_LOCAL_REVERSE_ZONES}" = "${old_reverse}" ]]; then
        print_ok "No change. Nothing was written and no container was restarted."
        exit 0
    fi

    printf "\n"
    print_upstream_block "New configuration" "${DNS_UPSTREAM_SERVERS}" "${DNS_UPSTREAM_ZONES}" \
        "${DNS_UPSTREAM_UNSIGNED_ZONES}" "${DNS_LOCAL_REVERSE_ZONES}"

    for key in "${DNS_UPSTREAM_KEYS[@]}"; do
        changes+=("${key}=${!key}")
    done
    # What: the PTR switch is stored only off its default
    # Why: a copied default would hide a later SOT change
    # From: Issue #1683 | PR #2044
    if [[ "${DNS_LOCAL_REVERSE_ZONES}" != "${old_reverse}" ]]; then
        default=$(sot_flag DNS_LOCAL_REVERSE_ZONES) || exit $?
        row=$(env_row_unless_default DNS_LOCAL_REVERSE_ZONES "${DNS_LOCAL_REVERSE_ZONES}" "${default}") || exit $?
        changes+=("${row}")
    fi
    require_env_changes_apply "${env_file}" "${changes[@]}"
    confirm_apply_changes
    apply_env_change_gated "${install_dir}" "${env_file}" "external DNS setting" --check dns_upstream_works "${changes[@]}"
    print_ok "External DNS setting applied and active in the dns container"
}

# What: true if dns took the external servers; they answer
# Why: a dead DNS server would leave the LAN without names
# From: Issue #1918 | PR #1858
dns_upstream_works() {
    local install_dir="$1" env_file="$2" servers
    local -a new_entries
    servers=$(get_env_var DNS_UPSTREAM_SERVERS "${env_file}") || exit $?
    list_items_into new_entries "${servers}"
    dns_upstream_is_live "${install_dir}" "${env_file}" "${servers}" \
        && { (( ${#new_entries[@]} == 0 )) || dns_upstream_answers "${new_entries[@]}"; }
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
# From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2044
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
    # From: Issue #1683 | PR #2044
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
# From: Issue #1683 | PR #2017
is_http_url() {
    [[ "$1" =~ ^https?://[^[:space:]]+$ ]]
}

# What: 0 for a non-empty answer
# Why: an empty token would fail only at the primary
# From: Issue #1683 | PR #2017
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
        print_skip "Container check: Docker does not answer yet${info:+ (${info})}; it runs again after the requirements"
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
    local dir dirs cname rows owner unit_dir held=""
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
        ! has_settings_file "${dir}" || { held="settings in ${dir}"; break; }
    done <<< "${dirs}"
    [[ -n "${held}" || ! -f "${DEFAULT_INSTALL_DIR}/docker-compose.yml" ]] || { [[ -n "$1" ]] && is_channel_root_dir "$1"; } \
        || held="${DEFAULT_INSTALL_DIR}/docker-compose.yml"
    # What: the stack unit of an install in any directory
    # Why: an in-place install keeps no settings in the root
    # From: Issue #1683 | PR #2017
    unit_dir=$(stack_unit_install_dir) || exit $?
    if [[ -z "${held}" ]] && host_unit_exists "${STACK_UNIT}" && ! same_secondary "${unit_dir}" "$1"; then
        held=$(host_unit_name "${STACK_UNIT}") || exit $?
        held="host service ${held}"
    fi
    [[ -z "${held}" ]] \
        || die "This host holds a LanCache-NG install (${held}). A secondary needs its own host; nothing was changed."
    dns_container_into rows || return 0
    [[ -n "${rows}" ]] || return 0
    owner=${rows#*|}
    same_secondary "${owner}" "$1" && return 0
    # What: --rotate may find its own container
    # Why: same compose dir = this secondary, not another
    # From: Issue #1683 | PR #2017
    [[ -n "$1" && "${owner}" -ef "$1" ]] && return 0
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
    local name="$1" info="" dir known rows dir_settings dir_name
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
        dir=$(realpath -e -- "${dir}") || exit $?
        printf '%s\n' "${dir}"
        return 0
    fi
    # What: the old layout: ./<name> with its own compose
    # Why: a secondary of 0.3.x has no shared prod file
    # From: Issue #1683 | PR #2020
    for dir in "${name}" .; do
        [[ -f "${dir}/docker-compose.yml" ]] || continue
        dir=$(realpath -e -- "${dir}") || exit $?
        dirs+=("${dir}")
    done
    for dir in "${dirs[@]}"; do
        install_dir_is secondary "${dir}" || continue
        dir_name=$(secondary_name_of "${dir}") || continue
        [[ "${dir_name}" != "${name}" ]] || found+=("${dir}")
    done
    [[ "${#found[@]}" -gt 0 ]] || return 0
    # What: of several, the one whose container runs
    # Why: an aborted move leaves settings in both dirs
    # From: Issue #1683 | PR #2020
    if [[ "${#found[@]}" -gt 1 ]] && command_available docker; then
        # What: without Docker only one real dir is clear
        # Why: current is a link; its dir is found twice
        # From: Issue #1683 | PR #2044
        if ! _docker_info_round; then
            for dir in "${found[@]}"; do
                [[ "${dir}" -ef "${found[0]}" ]] \
                    || die "Secondary '${name}' has settings in ${found[0]} and ${dir}, and Docker does not say which one runs (${info}). Start Docker, then rerun. Nothing was changed."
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
# From: Issue #1683 | PR #2044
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
    is_valid_ipv4 "${ip_http}" || die "The primary sent no valid IPv4 address as its IP_HTTP: ${ip_http}"
    [[ -z "${2:-}" ]] || env_keys_write "$2" "PDNS_API_KEY=${pdns_api_key}" "DDNS_TSIG_KEY=${ddns_tsig_key}" "DDNS_TSIG_NAME=${tsig_name}" \
        "IP_HTTP=${ip_http}" "DNS_SECONDARY_ZONES=${secondary_zones}" "DNS_LOCAL_REVERSE_ZONES=${local_reverse}"
}

# What: registers at the primary and starts a second DNS
# Why: the LAN keeps its names while the primary is down
# From: Issue #1683 | PR #1858
cmd_secondary() {
    local token="${OPT["--token"]:-}" rotate="${OPT["--rotate"]:-0}" primary name ip_http="" ip_https="" key why
    # What: the answers, by the name of their .env key
    # Why: every question finds its rule by that name
    # From: Issue #1683 | PR #2044
    local -A stored=() answer=([PRIMARY_URL]="${OPT["--primary"]:-}" [DNS_SECONDARY_NAME]="${OPT["--name"]:-}"
        [LISTEN_IP]="${OPT["--listen-ip"]:-}" [LISTEN_IP_HTTPS]="${OPT["--listen-ip-https"]:-}")
    local response ddns_tsig_key tag_input secondary_rule_text
    local pdns_api_key tsig_name
    local response_image_registry response_image_prefix response_image_channel response_image_tag
    local existing_env_file="" image_value
    local secondary_env_file bad_response found install_dir move_from="" found_settings="" settings_dir
    local response_tag_kind primary_channel primary_tag_hint https_kept="" move_ran=0
    local secondary_zones local_reverse
    # What: the token from the environment, then unset
    # Why: argv shows it to every user; no child needs it
    # From: Issue #1683 | PR #2044
    [[ -n "${token}" ]] || token="${LANCACHE_SECONDARY_TOKEN:-}"
    unset LANCACHE_SECONDARY_TOKEN
    # What: from here a stop takes moved code back
    # Why: a tick would start new code on the old settings
    # From: Issue #1683 | PR #2044
    on_exit settings_exit

    # What: the name first; inside a secondary it is the dir
    # Why: the name selects the stored .env of --rotate
    # From: Issue #1683 | PR #2017
    local tty=0 loopback
    terminal_available && tty=1
    if [[ "${tty}" = 1 && -z "${answer[DNS_SECONDARY_NAME]}" ]]; then
        local name_default="" cwd_phys=""
        # What: the real path of this dir, not a dot
        # Why: the settings dir is found by the full path
        # From: Issue #1683 | PR #2044
        cwd_phys=$(realpath -e -- .) || exit $?
        if [[ "${rotate}" -eq 1 ]] && install_dir_is secondary "${cwd_phys}"; then
            name_default=$(secondary_name_of "${cwd_phys}") || exit $?
        fi
        secondary_rule_text=$(secondary_name_rule) || exit $?
        ask_setting answer DNS_SECONDARY_NAME "Name of this secondary (${secondary_rule_text})" "${name_default}"
    fi
    name="${answer[DNS_SECONDARY_NAME]}"
    die_if_any_empty "Required argument(s) missing (see ./setup.sh secondary --help)" "--name=${name}"
    setting_passes answer DNS_SECONDARY_NAME why || die "--name: ${why}"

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
    # What: this host may hold this secondary
    # Why: no Docker restart on a host in use
    # From: Issue #1683 | PR #2017
    assert_secondary_host_free "${found}"
    # What: the .env of the secondary dir; empty if none
    # Why: one file answers the wizard and keeps its values
    # From: Issue #1683 | PR #2017
    if [[ -n "${found}" ]]; then
        found_settings=$(stack_settings_dir "${found}") || exit $?
        existing_env_file="${found_settings}/.env"
    fi
    # What: an existing secondary's .env answers the wizard
    # Why: --rotate asks again only for the token
    # From: Issue #1683 | PR #2017
    if [[ -n "${existing_env_file}" ]]; then
        for key in PRIMARY_URL LISTEN_IP LISTEN_IP_HTTPS IP_HTTP LANCACHE_IMAGE_CHANNEL; do
            stored["${key}"]=$(get_env_var "${key}" "${existing_env_file}") || exit $?
        done
        # What: a stored loopback bind means HTTPS is off
        # Why: a .env may hold it in place of an empty value
        # From: Issue #1683 | PR #2020
        loopback=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
        [[ "${stored[LISTEN_IP_HTTPS]}" != "${loopback}" ]] || stored[LISTEN_IP_HTTPS]=""
    fi
    # What: release channel: default without a stored one
    # Why: a new secondary most likely follows a release
    # From: Issue #1683 | PR #2021
    local release_channel channel_default channel_problem
    release_channel=$(lancache_release_rows release) || exit $?
    # What: ask each missing value; check it at once
    # Why: an empty or bad answer is asked again, not later
    # From: Issue #1683 | PR #1980
    if [[ "${tty}" = 1 ]]; then
        local listen_default="${stored[LISTEN_IP]:-}"
        [[ -n "${answer[PRIMARY_URL]}" ]] || ask_setting answer PRIMARY_URL "Primary Admin-UI URL (${PRIMARY_URL_EXAMPLE})" "${stored[PRIMARY_URL]:-}"
        [[ -n "${token}" ]] || ask_checked token "Registration token (Admin-UI: DNS, Secondary DNS)" "" is_nonempty_value "The token is required"
        # What: the primary's channel, chosen as there
        # Why: the secondary clones and runs that channel
        # From: Issue #1683 | PR #2021
        if [[ -z "${LANCACHE_IMAGE_CHANNEL:-}" ]]; then
            channel_default="${release_channel}"
            image_value=$(stack_image_tag "${existing_env_file}") || exit $?
            image_value=$(lancache_channel_of "${stored[LANCACHE_IMAGE_CHANNEL]:-}" "${image_value}") || exit $?
            if [[ -n "${image_value}" ]]; then
                image_value=$(lancache_stack_pointer_channel_for "${image_value}") || exit $?
                if channel_problem=$(is_offered_channel "${image_value}"); then
                    channel_default="${image_value}"
                else
                    print_warn "Not a channel${channel_problem:+: ${channel_problem}}"
                fi
            fi
            printf '\n  %sChannel%s: choose the channel the primary runs.\n' "${BOLD}" "${RESET}"
            choose_lancache_channel "${channel_default}" secondary
        fi
        if [[ -z "${answer[LISTEN_IP]}" ]]; then
            if [[ -z "${listen_default}" ]]; then
                listen_default=$(detect_lan_ip) \
                    || print_warn "No LAN IP detected (exit $?); enter the DNS IP of this secondary."
            fi
            printf '\n  %sDNS IP of this secondary%s: clients enter it as their DNS server.\n\n' "${BOLD}" "${RESET}"
            ask_setting answer LISTEN_IP "DNS IP of this secondary" "${listen_default}"
        fi
    else
        # What: stored values hold without a terminal too
        # Why: a rotate must not move the IP or drop HTTPS
        # From: Issue #1683 | PR #2044
        for key in PRIMARY_URL LISTEN_IP; do answer["${key}"]="${answer["${key}"]:-${stored["${key}"]:-}}"; done
        https_kept="${answer[LISTEN_IP_HTTPS]:-${stored[LISTEN_IP_HTTPS]:-}}"
    fi
    primary="${answer[PRIMARY_URL]}"
    # What: no terminal: env, stored, else release channel
    # Why: the clone needs one channel before any change
    # From: Issue #1683 | PR #2017
    LANCACHE_IMAGE_CHANNEL=$(resolve_lancache_image_channel "${existing_env_file}") || exit $?
    die_if_any_empty "Required argument(s) missing (see ./setup.sh secondary --help)" \
        "--primary=${primary}" "--token (or LANCACHE_SECONDARY_TOKEN)=${token}"
    setting_passes answer PRIMARY_URL why || die "--primary: ${why} (${PRIMARY_URL_EXAMPLE})"
    # What: the primary answers before this host changes
    # Why: a wrong token costs no restart and no new code
    # From: Issue #1683 | PR #2044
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
    # From: Issue #1683 | PR #2044
    read_secondary_kit "${kit}"
    # What: the chosen channel, checked against the primary
    # Why: the primary names its channel after the clone
    # From: Issue #1683 | PR #2017
    primary_channel=$(lancache_channel_of "${response_image_channel}" "${response_image_tag}") || exit $?
    if [[ -n "${primary_channel}" ]]; then
        primary_channel=$(lancache_stack_pointer_channel_for "${primary_channel}") || exit $?
        primary_tag_hint=""
        response_tag_kind=$(lancache_tag_kind "${response_image_tag}") || exit $?
        [[ "${response_tag_kind}" != fixed ]] || primary_tag_hint=" LANCACHE_IMAGE_TAG=${response_image_tag}"
        [[ "${primary_channel}" = "${LANCACHE_IMAGE_CHANNEL}" ]] \
            || die "The primary runs the ${primary_channel} channel, this secondary chose ${LANCACHE_IMAGE_CHANNEL}; nothing was registered. Rerun: LANCACHE_IMAGE_CHANNEL=${primary_channel}${primary_tag_hint} ./setup.sh secondary ..."
    fi

    ensure_stack_requirements_installed
    assert_secondary_host_free "${found}"
    with_lock "${RUN_LOCK}"
    # What: the channel's code runs from here, as on install
    # Why: compose, SOT and this script come from one ref
    # From: Issue #1683 | PR #2017
    local -a again=(secondary --primary "${primary}" --name "${name}")
    [[ -z "${answer[LISTEN_IP]}" ]] || again+=(--listen-ip "${answer[LISTEN_IP]}")
    [[ -z "${answer[LISTEN_IP_HTTPS]}" ]] || again+=(--listen-ip-https "${answer[LISTEN_IP_HTTPS]}")
    [[ "${rotate}" -ne 1 ]] || again+=(--rotate)
    # What: the token goes to that setup.sh by environment
    # Why: argv shows it to every user of the host
    # From: Issue #1683 | PR #2044
    export LANCACHE_SECONDARY_TOKEN="${token}"
    # What: registry: the shell's, the stored, the primary's
    # Why: the code must fit the images that will run
    # From: Issue #1683 | PR #2044
    image_value=$(shell_or_env_value LANCACHE_IMAGE_REGISTRY "${existing_env_file}") || exit $?
    export LANCACHE_IMAGE_REGISTRY="${image_value:-${response_image_registry}}"
    image_value=$(shell_or_env_value LANCACHE_IMAGE_PREFIX "${existing_env_file}") || exit $?
    export LANCACHE_IMAGE_PREFIX="${image_value:-${response_image_prefix}}"
    install_repo_follow_channel "${LANCACHE_IMAGE_CHANNEL}" "${again[@]}"
    unset LANCACHE_SECONDARY_TOKEN
    use_code_dir "${CHANNEL_CODE_DIR}"
    load_script_dir_sot
    # What: the secondary runs from deploy/prod of the clone
    # Why: one compose file; the stored role picks dns only
    # From: Issue #1683 | PR #2020
    install_dir="${PROD_STACK_DIR}"
    settings_dir=$(secondary_settings_dir "${install_dir}") || exit $?
    secondary_env_file="${settings_dir}/.env"
    if [[ -n "${found}" && ! "${found}" -ef "${install_dir}" ]]; then
        move_from="${found}"
        # What: the real dir behind the link current
        # Why: current is elsewhere on the way back
        # From: Issue #1683 | PR #2017
        if is_prod_stack_path "${found}"; then
            move_from=$(realpath -e -- "${found}") || exit $?
        fi
    fi
    local host_addrs=""
    if [[ -n "${answer[LISTEN_IP]}" ]]; then
        setting_passes answer LISTEN_IP why || die "--listen-ip: ${why}"
    else
        answer[LISTEN_IP]=$(detect_lan_ip) \
            || die "Could not auto-detect a secondary bind IP. Re-run with --listen-ip <ip>."
    fi
    # What: --rotate keeps its stored binds unchecked
    # Why: its own running container holds them
    # From: Issue #1683 | PR #2044
    local own_binds="" bind_role
    bind_role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    if [[ "${rotate}" -eq 1 && -n "${stored[LISTEN_IP]:-}" ]]; then
        own_binds_into own_binds "${install_dir}" "${existing_env_file}" \
            "DNS_REPLICATION_ROLE=${bind_role}" "DNS_SECONDARY_NAME=${name}" "IP_HTTP=${stored[LISTEN_IP]:-}"
    fi
    local -a fixed=("${install_dir}" "" "DNS_REPLICATION_ROLE=${bind_role}" "DNS_SECONDARY_NAME=${name}")
    choose_addresses "answer[LISTEN_IP]" "" LISTEN_IP "" "${own_binds}" "re-run with --listen-ip <ip> or free the ports." 1 "${fixed[@]}" "IP_HTTP=${answer[LISTEN_IP]}"
    print_ok "Secondary DNS bind IP: ${answer[LISTEN_IP]}"
    ip_https=$(json_value .primary_https "${kit}") || die "${bad_response}"
    if [[ -z "${ip_https}" ]]; then
        [[ -z "${https_kept}" ]] || print_warn "The primary has no HTTPS any more; the second DNS IP ${https_kept} is not used."
        [[ -z "${answer[LISTEN_IP_HTTPS]}" ]] \
            || die "--listen-ip-https needs HTTPS on the primary, and the primary has none."
    elif answer[LISTEN_IP_HTTPS]="${answer[LISTEN_IP_HTTPS]:-${https_kept}}"; [[ -z "${answer[LISTEN_IP_HTTPS]}" && "${tty}" = 1 ]]; then
        # What: https asked with the other questions
        # Why: no change before all answers are known
        # From: Issue #1683 | PR #2017
        local https_default="Y" https_listen_default
        [[ -z "${existing_env_file}" || -n "${stored[LISTEN_IP_HTTPS]:-}" ]] || https_default="N"
        if confirm "The primary serves HTTPS on ${ip_https}. Enable HTTPS secondary support?" "${https_default}"; then
            https_listen_default="${stored[LISTEN_IP_HTTPS]:-$(next_ipv4 "${answer[LISTEN_IP]}")}" || exit $?
            printf '\n  %sSecond DNS IP of this secondary%s: HTTPS clients enter it as their DNS server;\n' "${BOLD}" "${RESET}"
            printf '  it must differ from %s.\n\n' "${answer[LISTEN_IP]}"
            ask_setting answer LISTEN_IP_HTTPS "Second DNS IP of this secondary (HTTPS clients)" "${https_listen_default}"
        fi
    fi
    if [[ -n "${answer[LISTEN_IP_HTTPS]}" ]]; then
        setting_passes answer LISTEN_IP_HTTPS why || die "--listen-ip-https: ${why}"
        choose_addresses "answer[LISTEN_IP]" "answer[LISTEN_IP_HTTPS]" LISTEN_IP LISTEN_IP_HTTPS "${own_binds}" "re-run with --listen-ip-https <ip> or free the ports." 1 \
            "${fixed[@]}" "IP_HTTP=${answer[LISTEN_IP]}"
        print_ok "Secondary https DNS bind IP: ${answer[LISTEN_IP_HTTPS]}"
    fi
    # What: no second DNS IP means no HTTPS here
    # Why: HTTPS stays optional; IP_HTTPS only with its bind
    # From: Issue #1683 | PR #2020
    [[ -n "${answer[LISTEN_IP_HTTPS]}" ]] || ip_https=""
    # What: missing bind IPs are added after all answers
    # Why: no change before all answers; asks as the primary
    # From: Issue #1683 | PR #2017
    local host_ref=""
    host_ref=$(detect_lan_ip) || print_warn "No LAN IP detected (exit $?); cannot offer to add a bind IP."
    ensure_host_ipv4 "${host_ref}" "${answer[LISTEN_IP]}" "${answer[LISTEN_IP_HTTPS]}"

    # What: IP_HTTP is the primary's own IP_HTTP, not asked
    # Why: zones, logs, API and cache use one address
    # From: Issue #1683 | PR #2020
    if [[ -n "${stored[IP_HTTP]:-}" && "${stored[IP_HTTP]:-}" != "${ip_http}" ]]; then
        print_warn "IP_HTTP of this secondary changes from ${stored[IP_HTTP]:-} to the primary's address ${ip_http}."
    fi
    if host_addrs=$(host_ipv4_addresses); then
        if row_value "${ip_http}" ' ' "${host_addrs}" > /dev/null; then
            print_warn "Cache IP ${ip_http} is an address of this host; it must be the proxy IP of the primary."
        fi
    else
        print_host_addresses_failed "$?" warn
    fi

    # What: did the old one run, or did a kill stop it?
    # Why: only what ran is started again on the way back
    # From: Issue #1683 | PR #2044
    if [[ -n "${move_from}" ]]; then
        local old_rows
        old_rows=$(containers_of_dir "${move_from}" status=running) || exit $?
        [[ -n "${old_rows}" ]] || old_rows=$(containers_of_dir "${move_from}" 'name=-old$') || exit $?
        [[ -z "${old_rows}" ]] || move_ran=1
    fi
    # What: a set tag wins, else the primary's fixed tag
    # Why: the secondary runs the images of its primary
    # From: Issue #1683 | PR #2020
    tag_input="${LANCACHE_IMAGE_TAG:-}"
    response_tag_kind=$(lancache_tag_kind "${response_image_tag}") || exit $?
    [[ -n "${tag_input}" || "${response_tag_kind}" != fixed ]] || tag_input="${response_image_tag}"
    make_dir "${settings_dir}"
    begin_settings_change "${secondary_env_file}"
    secondary_env_file="${SETTINGS_NEW}"
    # What: an old dir hands on its .env and .env.local
    # Why: every other line stays; that dir is left behind
    # From: Issue #1683 | PR #2044
    local -a old_rows_local=()
    if [[ -n "${existing_env_file}" && ! "${found_settings}" -ef "${settings_dir}" ]]; then
        write_file_atomically "${secondary_env_file}" 0600 < "${existing_env_file}" || exit $?
        if ! is_prod_stack_path "${found}" && [[ -f "${existing_env_file}${OVERRIDE_SUFFIX}" ]]; then
            env_file_lines "${existing_env_file}${OVERRIDE_SUFFIX}" must
            old_rows_local=("${_ENV_P_ROW[@]}")
        fi
    fi
    # What: the operator's override files move along
    # Why: from here on only the settings dir is read
    # From: Issue #1683 | PR #2017
    if is_prod_stack_path "${found}" && [[ "${found_settings}" != "${settings_dir}" ]]; then
        copy_stack_settings "${found_settings}" "${settings_dir}" "${secondary_env_file}"
    fi
    # What: own values only; the shared step adds the rest
    # Why: images, secrets, role and checks have one owner
    # From: Issue #1683 | PR #2044
    env_keys_write "${secondary_env_file}" "${old_rows_local[@]}" "PRIMARY_URL=${primary}" "DNS_SECONDARY_NAME=${name}" \
        "DNS_REPLICATION_ROLE=${bind_role}" "LISTEN_IP=${answer[LISTEN_IP]}" "IP_HTTPS=${ip_https}" "LISTEN_IP_HTTPS=${answer[LISTEN_IP_HTTPS]}" \
        "LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL}" "LANCACHE_IMAGE_TAG=${tag_input}"
    env_key_fill LANCACHE_IMAGE_REGISTRY "${secondary_env_file}" empty "${LANCACHE_IMAGE_REGISTRY}" || exit $?
    env_key_fill LANCACHE_IMAGE_PREFIX "${secondary_env_file}" empty "${LANCACHE_IMAGE_PREFIX}" || exit $?
    read_secondary_kit "${kit}" "${secondary_env_file}"
    complete_env_and_pull "${install_dir}" "${secondary_env_file}" "nothing was started or stopped." new

    print_step "Registering secondary"
    SECONDARY_ENTRY="${name} at ${primary}"
    secondary_register_post response "${primary}" "${token}" "${name}" "${answer[LISTEN_IP]}" false
    # What: the HTTPS IP must match the one read before
    # Why: the answers were given for that HTTPS state
    # From: Issue #1683 | PR #2020
    local kit_https
    kit_https=$(json_value .primary_https "${response}") || die "${bad_response}"
    [[ -z "${answer[LISTEN_IP_HTTPS]}" || "${kit_https}" = "${ip_https}" ]] \
        || die "The primary's HTTPS IP changed during setup (${ip_https} -> ${kit_https:-none}); run setup.sh secondary again."
    read_secondary_kit "${response}" "${secondary_env_file}"
    # What: every stop from here goes back to an old one
    # Why: the host must never stay without its DNS
    # From: Issue #1683 | PR #2044
    local dns_svc old_one="" stuck=""
    local failed="The new secondary in ${install_dir} ${START_FAILED_TEXT};"
    local -a way_back=()
    set_health_context "${install_dir}" "${SETTINGS_FILE}"
    if [[ -n "${move_from}" ]]; then
        old_one="the one in ${move_from}"
        way_back=(secondary_go_back "${move_from}" "${install_dir}" "${move_ran}")
    elif [[ -n "${found}" ]]; then
        # What: back in place only to a dns that was healthy
        # Why: a sick one is what --rotate has to repair
        # From: Issue #1683 | PR #2044
        dns_svc=$(prod_env_default DNS_SERVICE) || exit $?
        if service_container_is_healthy "${dns_svc}"; then
            old_one="its previous state"
            way_back=(rollback_env_keys "${install_dir}" "${SETTINGS_FILE}" "secondary settings")
        fi
    fi
    if [[ -n "${old_one}" ]]; then
        stuck="${failed} going back to ${old_one} failed too."
        failed+=" ${old_one} is back."
    else
        failed="Secondary DNS '${name}' ${START_FAILED_TEXT}; its host services were not enabled. Fix the cause, then run: setup.sh secondary --name ${name} --rotate"
    fi
    apply_settings_change "${install_dir}" "${way_back[@]}"
    turn_current_when_ready
    # What: the old secondary stops; files and volume stay
    # Why: one dns container name; rollback starts it again
    # From: Issue #1683 | PR #2020
    if [[ -n "${move_from}" ]]; then
        print_step "Stopping the old secondary in ${move_from}"
        old_secondary_act stop "${move_from}" || die "The old secondary in ${move_from} did not stop (exit $?)."
    fi
    start_changed_stack "${install_dir}" "${failed}" "${stuck}"
    print_ok "Secondary DNS '${name}' is running from ${install_dir}. Configure this host's IP as DNS on your clients."
    # What: old containers go; files and volumes stay
    # Why: the new one took over their name and job
    # From: Issue #1683 | PR #2020
    [[ -z "${move_from}" ]] || old_secondary_act rm "${move_from}" \
        || print_warn "Could not remove the old containers of ${move_from} (exit $?); remove them by hand."
    # What: old settings in channel dirs go later
    # Why: until then an older setup.sh still finds them
    # From: Issue #1683 | PR #2017
    if [[ "${found_settings}" = "${settings_dir}" && "${settings_dir}" != "${install_dir}" ]]; then
        local old_dirs old_dir old_name
        old_dirs=$(host_stack_dirs) || exit $?
        while IFS= read -r old_dir; do
            old_name=$(get_env_var DNS_SECONDARY_NAME "${old_dir}/.env" last only) || exit $?
            [[ "${old_name}" = "${name}" ]] || continue
            remove_stack_settings "${old_dir}" || exit $?
            print_ok "Old settings in ${old_dir} removed"
        done <<< "${old_dirs}"
    fi
    # What: the same host services as a primary
    # Why: start at boot and drift repair for every role
    # From: Issue #1683 | PR #2020
    print_step "Installing host services"
    write_lancache_host_services "${install_dir}" start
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
        [[ "${action}" = start && "${3:-0}" = 1 ]] || return 0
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
        # From: Issue #1683 | PR #2044
        case "${action}:${info}" in
            stop:*-off) ;;
            stop:*-old) docker stop "${id}" >/dev/null || return $? ;;
            stop:true*)
                # What: the name is set before the stop
                # Why: a rerun must see that it ran
                # From: Issue #1683 | PR #2044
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

# What: stops secondary $2, brings back $1; $3: it ran
# Why: a way back like any other; the caller reports it
# From: Issue #1683 | PR #2044
secondary_go_back() {
    local old="$1" new="$2" ran="$3" env_file dns_container old_code
    env_file=$(runtime_env_file_for_install_dir "${new}") || return 1
    stack_compose "${new}" "${env_file}" down || print_warn "Could not stop the new secondary in ${new} (exit $?)."
    # What: settings and current go back to the old code
    # Why: channel dirs share <state root>/secondary
    # From: Issue #1683 | PR #2017
    if ! put_settings_back; then
        print_error "The old secondary in ${old} was not started."
        return 1
    fi
    # What: a link that stays wrong only warns here
    # Why: the old secondary must still get its state back
    # From: Issue #1683 | PR #2044
    old_code=$(stack_code_dir "${old}") || return 1
    if is_channel_layout_repo "${old_code}"; then
        ( set_active_channel_dir "${old_code}" ) \
            || print_warn "Fix the link named above by hand; the return to the old secondary goes on."
    fi
    if ! old_secondary_act start "${old}" "${ran}"; then
        dns_container=$(prod_env_default CONTAINER_NAME_DNS) || return 1
        print_error "The old secondary in ${old} did not start again. Start it by hand: docker start ${dns_container}."
        return 1
    fi
    if [[ "${ran}" = 1 ]]; then
        print_warn "The old secondary in ${old} runs again."
    else
        print_warn "The old secondary in ${old} is back and stopped, as before this run."
    fi
}

# What: this run uses the code dir $1 from here on
# Why: calls and messages must name one setup.sh
# From: Issue #1683 | PR #2044
use_code_dir() {
    SCRIPT_DIR="$1" SETUP_SH="$1/setup.sh"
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
    # From: Issue #1683 | PR #2044
    _ENV_LOCK_WAIT=""
}

# What: the first .env from array $1; KEY? out at default
# Why: the next update knows the answers only from here
# From: Issue #1683 | PR #1912
render_initial_env() {
    local -n _first="$1"
    local line key value default template secrets
    secrets=$(managed_secret_rows stack) || exit $?
    secrets=$(cut -d' ' -f1 <<< "${secrets}") || exit $?
    # What: the template; @SECRETS@ stands for the SOT list
    # Why: a new secret must reach the first .env by itself
    # From: Issue #1683 | PR #2044
    IFS= read -r -d '' template << 'EOF' || [[ -n "${template}" ]] || return 1
# What: LAN IP for HTTP; HTTP cached, HTTPS passed on
# Why: HTTP mode needs no CA certificate
# From: Issue #1683 | PR #1858
IP_HTTP

# What: second LAN IP for the HTTPS DNS and proxy
# Why: only with HTTPS mode; empty in HTTP mode
# From: Issue #1683 | PR #1858
IP_HTTPS

# What: root of all persistent state
# Why: cache, DNS, DHCP and NTP data live below it
# From: Issue #1683 | PR #1858
LANCACHE_STATE_DIR

HTTPS_ENABLED

# What: cache directory, only when it is not the default
# Why: the default lies below LANCACHE_STATE_DIR
# From: Issue #1683 | PR #2017
CACHE_DIR?

# What: index RAM in MB and cache size in whole GiB
# Why: .env never repeats a runtime.defaults value
# From: Issue #1683 | PR #2017
CACHE_MEM_MB?
CACHE_MAX_GB?

# What: image source; a channel pins each image digest
# Why: pulls go by digest or by an immutable tag
# From: Issue #1683 | PR #1858
LANCACHE_IMAGE_REGISTRY
LANCACHE_IMAGE_PREFIX
LANCACHE_IMAGE_CHANNEL
LANCACHE_IMAGE_TAG

# What: Kea directory, only when it is not the default
# Why: the default lies below LANCACHE_STATE_DIR
# From: Issue #1683 | PR #2017
KEA_DATA_DIR?
# What: DHCP_MODE, only when it is not the default
# Why: a plain install keeps the DHCP of the router
# From: Issue #1683 | PR #2017
DHCP_MODE?
DHCP_SUBNET
DHCP_GATEWAY
DHCP_RANGE_START
DHCP_RANGE_END
DHCP_SUBNET_START
DHCP_DNS_PRIMARY
DHCP_DNS_SECONDARY
UPSTREAM_DHCP_IP
# What: relay local address (giaddr); see docs/README.md
# Why: only DHCP_MODE=dnsmasq-relay uses it
# From: Issue #1683 | PR #1858
DHCP_RELAY_LOCAL_ADDR

# What: optional dnsmasq proxy options; empty by default
# Why: only PXE clients get them via ProxyDHCP
# From: Issue #1683 | PR #1858
DHCP_PROXY_INTERFACE
DHCP_PROXY_ROUTER
DHCP_NTP_SERVERS
DHCP_PROXY_DOMAIN
DHCP_PROXY_BOOT_FILENAME
DHCP_PROXY_BOOT_SERVER
# What: PXE boot-pointer fields; empty means no PXE
# Why: dnsmasq-proxy points PXE clients only when set
# From: Issue #705
DHCP_PROXY_PXE_BOOT_SERVER
DHCP_PROXY_PXE_BOOT_FILENAME_BIOS
DHCP_PROXY_PXE_BOOT_FILENAME_UEFI

# What: NTP_ENABLED, only when it is not the default
# Why: the watchdog runs chronyd in services only when 1
# From: Issue #1683 | PR #1912
NTP_ENABLED?

# What: generated secrets; keep them unchanged
# Why: services, Admin UI and secondaries share them
# From: Issue #1683 | PR #1858
@SECRETS@

# What: 1 = a host service runs ./setup.sh auto-update
# Why: an update restarts the containers of the stack
# From: Issue #1683 | PR #1858
AUTO_UPDATE_ENABLED

# What: external DNS; empty zones send all names there
# Why: a router may answer the names of LAN devices
# From: Issue #1918 | PR #1858
DNS_UPSTREAM_SERVERS
DNS_UPSTREAM_ZONES
DNS_UPSTREAM_UNSIGNED_ZONES

# What: DHCP_DOMAIN, the LAN domain, if not the default
# Why: the Admin UI DNS settings can change it later
# From: Issue #1683 | PR #1980
DHCP_DOMAIN?

# What: more LAN domains, comma separated; may be empty
# Why: each one is its own zone; the Admin UI edits them
# From: Issue #1683 | PR #2019
DNS_EXTRA_LAN_DOMAINS

# What: 1 = LanCache-NG answers private PTR lookups itself
# Why: kea DDNS writes PTR records into these zones
# From: Issue #1918 | PR #1858
DNS_LOCAL_REVERSE_ZONES?

# What: Admin UI login; empty only with ALLOW_INSECURE_UI
# Why: an open Admin UI controls the whole stack
# From: Issue #1683 | PR #1858
UI_AUTH_USER
UI_AUTH_PASSWORD_HASH
ALLOW_INSECURE_UI

# What: session lifetime in seconds
# Why: a login must not stay valid forever
# From: Issue #1683 | PR #1858
UI_SESSION_TTL_SECONDS

# What: UI_BIND_IP binds the Admin UI elsewhere than IP_HTTP
# Why: a loopback address limits access to this host
# From: Issue #1683 | PR #1858
EOF
    template="${template%$'\n'}"
    while IFS= read -r line; do
        key="${line%\?}"
        if is_env_name "${key}"; then
            value="${_first["${key}"]:-}"
            validate_env_value "${key}" "${value}"
            if [[ "${line}" = *\? ]]; then
                default=""
                [[ -z "${value}" ]] || default=$(prod_env_default "${key}" "${_first[LANCACHE_STATE_DIR]}") || exit $?
                line=$(env_row_unless_default "${key}" "${value}" "${default}") || exit $?
                [[ "${line}" = *=* ]] || line=""
            else
                line="${key}=${value}"
            fi
        fi
        printf '%s\n' "${line}"
    done <<< "${template//@SECRETS@/"${secrets}"}"
}

# What: walks the wizard; prints its questions, asks none
# Why: the walk uses the real wizard branch logic
# From: Issue #1683 | PR #1858
cmd_list_prompts() {
    WIZARD_INTROSPECT_MODE=1
    if [[ -n "${1:-}" ]]; then
        [[ -f "$1" ]] || die "Answers file not found: $1"
        # What: fd 9 is opened once for the answers file
        # Why: no nested re-exec can reuse fd 9
        # From: Issue #1683 | PR #1858
        exec 9<"$1" || exit $?
        WIZARD_INTROSPECT_ANSWERS_FD=9
    fi
    # What: no channel is given, so the walk asks for it
    # Why: the question belongs to the printed sequence
    # From: Issue #1683 | PR #1858
    cmd_install ""
}

# What: asks for all settings, then installs and starts
# Why: containers may start only with a complete config
# From: Issue #1683 | PR #1858
cmd_install() {
    local versions install_channel INSTALL_DIR ENV_FILE found_env
    local host_unit_owner detected_ip detect_rc open_ui word own_binds own_dir own_env keep_ip_http state_default
    local auto_update_text dhcp_modes dhcp_card ntp_port ui_loopback ui_user_default
    local existing_ui_user env_copy install_override rows key registration_token
    local start_now install_healthy upstream_rc
    local ui_url_rc ui_svc ui_port ui_url ca_state_dir ca_cert_name lan_addresses
    local lan_default suggested DNS_LOCAL_REVERSE_ZONES
    local DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES
    local -a extra_entries
    # What: the answers, by the name of their .env key
    # Why: rules, overview and first .env read one place
    # From: Issue #1683 | PR #2044
    local -A answer=([IP_HTTPS]="" [KEA_DATA_DIR]="" [UI_AUTH_USER]="" [UI_AUTH_PASSWORD_HASH]="")
    # What: "install <channel>" picks the channel
    # Why: one-liner needs no env var or prompt
    # From: Issue #1683 | PR #1985
    if [[ -n "${1:-}" ]]; then
        word=$(is_offered_channel "$1") || die "Not a channel${word:+: ${word}}"
        export LANCACHE_IMAGE_CHANNEL="$1"
    fi
    # What: from here a stop takes moved code back
    # Why: a tick would start new code on the old settings
    # From: Issue #1683 | PR #2044
    on_exit settings_exit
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
        # From: Issue #1683 | PR #2044
        require_terminal "Server IP (HTTP mode)"
        ensure_stack_requirements_installed
        assert_primary_host_free

        # What: no checkout here: the channel step clones it
        # Why: it goes right into the chosen channel's dir
        # From: Issue #1683 | PR #1858
        [[ -f "${PROD_COMPOSE}" ]] \
            || print_warn "No local repo found — the code of the chosen channel goes to ${DEFAULT_INSTALL_DIR}/<channel>."

        # What: shows the versions this install will use
        # Why: the log of an install must name them
        # From: Issue #1377 | PR #2044
        versions=$(docker_versions) || exit $?
        printf '  %s\n' "${versions//$'\n'/$'\n'  }"
    fi

    # What: the image channel to install
    # Why: first, so the checkout can follow it
    # From: Issue #1683 | PR #1858
    print_step "Release channel"

    # What: the default is SOT release.install_channel
    # Why: a pre-stable channel never installs unwarned
    # From: Issue #1683 | PR #1858
    install_channel=$(lancache_sot_value install_channel release) || exit $?
    choose_lancache_channel "${install_channel}" install

    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
        # What: the run lock is held before the code changes
        # Why: a tick would run new code on old settings
        # From: Issue #1683 | PR #2044
        with_lock "${RUN_LOCK}"
        install_repo_follow_channel "${LANCACHE_IMAGE_CHANNEL}" install "$@"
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
    if has_settings_file "${INSTALL_DIR}"; then
        found_env=$(runtime_env_file_for_install_dir "${INSTALL_DIR}") || exit $?
        print_warn "Existing configuration found: ${found_env}"
        printf "  The questions start with the defaults, not with the old values.\n"
        printf "  A copy of the old file and the generated secrets are kept.\n"
        confirm_unless_yes 0 "Overwrite?"
    fi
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

    ask_setting answer IP_HTTP "Server IP (HTTP mode)" "${detected_ip}"

    printf "\n"
    printf '  %sHTTPS mode%s: also caches HTTPS downloads (Epic, EA, Blizzard…)\n' "${BOLD}" "${RESET}"
    printf "  Needs a second LAN IP and a CA certificate on clients.\n\n"
    confirm_flag "answer[HTTPS_ENABLED]" "Enable HTTPS mode?" HTTPS_ENABLED
    # What: the second LAN IP only with HTTPS mode
    # Why: HTTPS is optional; HTTP mode needs one IP
    # From: Issue #1683 | PR #1912
    if [[ "${answer[HTTPS_ENABLED]}" = 1 ]]; then
        suggested=$(next_ipv4 "${answer[IP_HTTP]}") || exit $?
        ask_setting answer IP_HTTPS "Second LAN IP (HTTPS mode)" "${suggested}"
    fi
    # What: every port free on each used IP; own ones kept
    # Why: a busy one fails only at container start
    # From: Issue #1683 | PR #2017
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
        own_binds="" keep_ip_http="" own_dir="${INSTALL_DIR}"
        # What: a stack of another channel is the own one
        # Why: its containers hold the ports until the start
        # From: Issue #1683 | PR #2044
        if [[ -n "${host_unit_owner}" ]] && is_prod_stack_path "${host_unit_owner}" && has_settings_file "${host_unit_owner}"; then
            own_dir="${host_unit_owner}"
        fi
        if has_settings_file "${own_dir}"; then
            own_env=$(runtime_env_file_for_install_dir "${own_dir}") || exit $?
            keep_ip_http=$(get_env_var IP_HTTP "${own_env}") || exit $?
        fi
        if [[ -n "${keep_ip_http}" ]]; then
            own_binds_into own_binds "${INSTALL_DIR}" "${own_env}"
        fi
        choose_addresses "answer[IP_HTTP]" "answer[IP_HTTPS]" IP_HTTP IP_HTTPS "${own_binds}" "nothing was changed." 0 "${INSTALL_DIR}" ""
    fi
    word=disabled
    [[ "${answer[HTTPS_ENABLED]}" != 1 ]] || word="enabled (second IP ${answer[IP_HTTPS]})"
    print_ok "HTTPS mode ${word}"

    # What: the directory for all persistent state
    # Why: cache, DNS, DHCP and NTP data live below it
    # From: Issue #1683 | PR #1858
    print_step "Data directory"

    state_default=$(install_state_root "${INSTALL_DIR}" "${ENV_FILE}") || exit $?
    printf "  LanCache-NG itself stays in %s.\n" "${INSTALL_DIR}"
    printf "  Here you choose where its data goes: cache, DNS, DHCP, NTP.\n"
    ask_setting answer LANCACHE_STATE_DIR "Data folder (not the install folder)" "${state_default}"
    answer[LANCACHE_STATE_DIR]=$(realpath -m "${answer[LANCACHE_STATE_DIR]}") || exit $?

    # What: cache directory, size and RAM buffer
    # Why: nginx needs size and keys_zone before it starts
    # From: Issue #1683 | PR #1858
    print_step "Cache configuration"

    ask_setting answer CACHE_DIR "Cache directory (absolute path)"
    ask_setting answer CACHE_MAX_GB "Cache size in GiB"
    # What: leading zeros leave before the value is stored
    # Why: 08 means 8; no reader may take it as octal
    # From: Issue #1683 | PR #2017
    answer[CACHE_MAX_GB]=$((10#${answer[CACHE_MAX_GB]}))

    printf "  RAM for the list of cached files (nginx keys_zone). It is no\n"
    printf "  file cache: 1 MB holds about 8000 entries. Linux keeps hot\n"
    printf "  files in free RAM by itself.\n"
    ask_setting answer CACHE_MEM_MB "RAM for the cache index in MB"
    answer[CACHE_MEM_MB]=$((10#${answer[CACHE_MEM_MB]}))

    # What: scheduled updates by a host service
    # Why: Watchtower cannot verify health or roll back
    # From: Issue #1683 | PR #1858
    print_step "Scheduled automatic updates"

    printf "  A host service can periodically run this project's own update logic:\n"
    printf "  it only proceeds if the release channel actually moved to a new\n"
    printf "  immutable image set, updates the Admin UI first and verifies it is\n"
    printf "  healthy, then the other services, and rolls back to the pre-update\n"
    printf "  backup automatically if a health check fails.\n"
    word=$(default_word AUTO_UPDATE_ENABLED) || exit $?
    printf "  Default: %s. Update manually any time with: ./setup.sh update\n\n" "${word}"

    auto_update_text=$(prod_env_default AUTO_UPDATE_TIMER_CALENDAR) || exit $?
    auto_update_text="enabled (ordered, health-gated, ${auto_update_text})"
    confirm_flag "answer[AUTO_UPDATE_ENABLED]" "Enable scheduled automatic updates?" AUTO_UPDATE_ENABLED
    if [[ "${answer[AUTO_UPDATE_ENABLED]}" = 1 ]]; then
        print_ok "Scheduled automatic updates ${auto_update_text}"
    else
        print_warn "Scheduled automatic updates disabled — manual updates with: ./setup.sh update"
    fi

    # What: the LAN domain of all local names
    # Why: clients reach each local name under this domain
    # From: Issue #1683 | PR #1980
    print_step "LAN domain"
    lan_default=$(prod_env_default DHCP_DOMAIN) || exit $?
    printf "  Every local name ends in this domain. With %s\n" "${lan_default}"
    printf "  a printer is printer.%s; with lan printer.lan.\n\n" "${lan_default}"
    ask_setting answer DHCP_DOMAIN "LAN domain"
    print_ok "LAN domain: ${answer[DHCP_DOMAIN]}"
    # What: optional extra LAN domains, each its own zone
    # Why: DHCP subnets may hand out another LAN domain
    # From: Issue #1683 | PR #2019
    printf "  More LAN domains are optional, for example lab.lan for a\n"
    printf "  second subnet. Each one gets its own zone. Empty = none.\n\n"
    answer[DNS_EXTRA_LAN_DOMAINS]=$(prod_env_default DNS_EXTRA_LAN_DOMAINS) || exit $?
    ask_list --optional extra_entries "Additional LAN domains (space or comma separated)" "${answer[DNS_EXTRA_LAN_DOMAINS]}" \
        "LAN domain" lan_domain_problem "${answer[DHCP_DOMAIN]}"
    answer[DNS_EXTRA_LAN_DOMAINS]=$(dns_names_joined "${extra_entries[@]}") || exit $?
    if [[ -n "${answer[DNS_EXTRA_LAN_DOMAINS]}" ]]; then
        print_ok "Additional LAN domains: ${answer[DNS_EXTRA_LAN_DOMAINS]}"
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

    dhcp_modes=$(prod_env_default DHCP_MODES) || exit $?
    ask_setting answer DHCP_MODE "DHCP mode (${dhcp_modes// /, })"

    # What: gateway and upstream start at the SOT default
    # Why: AG-SEC-007; relay mode offers it as the upstream
    # From: Issue #1683 | PR #1912
    answer[DHCP_GATEWAY]=$(prod_env_default DHCP_GATEWAY) || exit $?
    answer[UPSTREAM_DHCP_IP]="${answer[DHCP_GATEWAY]}"

    if [[ "${answer[DHCP_MODE]}" = "kea" ]]; then
        ask_setting answer KEA_DATA_DIR "Kea data directory (config + leases, absolute path)"
        ask_setting answer DHCP_SUBNET "DHCP subnet (CIDR)"
        ask_setting answer DHCP_GATEWAY "Gateway"
        ask_setting answer DHCP_RANGE_START "IP pool start"
        ask_setting answer DHCP_RANGE_END "IP pool end"
        # What: offers the card of the HTTP IP or the first
        # Why: the clients of Kea are on that LAN
        # From: Issue #1683 | PR #2044
        dhcp_card=$(row_value "${answer[IP_HTTP]}" ' ' "${lan_addresses}") || dhcp_card="${lan_addresses%%$'\n'*}"
        ask_setting answer DHCP_PROXY_INTERFACE "Network card Kea answers on" "${dhcp_card##* }"
        print_ok "DHCP enabled in Kea mode — Subnet: ${answer[DHCP_SUBNET]}, Pool: ${answer[DHCP_RANGE_START]}–${answer[DHCP_RANGE_END]}, card: ${answer[DHCP_PROXY_INTERFACE]}"
        print_warn "Before Kea is activated, setup will run a non-invasive DHCP discovery preflight."
        # What: the fence the dhcp container sets itself
        # Why: its entrypoint owns the rule
        # From: Issue #1683 | PR #1858
        print_ok "The dhcp container limits the Kea control API to loopback and Docker networks."
        printf "\n"
    elif [[ "${answer[DHCP_MODE]}" = "dnsmasq-proxy" ]]; then
        print_warn "dnsmasq-proxy uses dnsmasq proxy-DHCP."
        print_warn "It does not reliably replace DNS options from a normal router DHCP server."
        print_warn "Use Kea mode if LanCache must control normal client DNS settings."
        confirm "Continue with experimental dnsmasq-proxy mode?" "N" \
            || die "Cancelled dnsmasq-proxy mode. Re-run setup and choose kea or off."

        # What: blank: dnsmasq serves the LAN of IP_HTTP
        # Why: dnsmasq_conf::proxy_range owns blank
        # From: Issue #1683 | PR #2017
        ask_setting answer DHCP_SUBNET_START "DHCP subnet start for dnsmasq-proxy (blank = LAN of ${answer[IP_HTTP]})"
        ask_setting answer DHCP_DNS_PRIMARY "Primary DNS option for proxy-DHCP/PXE clients (blank = HTTP IP)" ""
        ask_setting answer DHCP_DNS_SECONDARY "Secondary DNS option for proxy-DHCP/PXE clients (blank = none)" ""

        # What: optional relay/proxy options; all skippable
        # Why: a plain Enter still gives a working proxy
        # From: Issue #450
        print_warn "Optional: additional dnsmasq relay/proxy options (router, NTP, domain, PXE/TFTP boot, listen interface, custom options)."
        print_warn "These are delivered only to PXE/network-boot-aware clients via the supplemental ProxyDHCP exchange, never to ordinary DHCP clients -- see docs/README.md."
        if confirm "Configure additional dnsmasq relay/proxy options now?" "N"; then
            ask_setting answer DHCP_PROXY_INTERFACE "Listen interface (blank = listen on all interfaces)" ""
            ask_setting answer DHCP_PROXY_ROUTER "Router/gateway option, PXE-scoped (blank = skip)" ""
            ask_setting answer DHCP_NTP_SERVERS "NTP servers, PXE-scoped, comma-separated (blank = skip)" ""
            ask_setting answer DHCP_PROXY_DOMAIN "Domain option, PXE-scoped (blank = skip)" ""
            ask_setting answer DHCP_PROXY_BOOT_FILENAME "PXE boot filename (blank = skip PXE boot info)" ""
            if [[ -n "${answer[DHCP_PROXY_BOOT_FILENAME]}" ]]; then
                ask_setting answer DHCP_PROXY_BOOT_SERVER "PXE boot server address (blank = this host's own address)" ""
            fi

            print_ok "Additional dnsmasq relay/proxy options configured. More options can be added later on the Admin UI DHCP page."
        fi

        # What: PXE boot-pointer is its own opt-in gate
        # Why: without pxe-service dnsmasq never replies
        # From: Issue #1683 | PR #1858
        print_warn "Optional: PXE boot-pointer support. This makes dnsmasq start REPLYING to every PXE-tagged client on this segment, pointing them at an EXISTING external PXE/TFTP boot server -- lancache-ng does not host boot files itself. See docs/README.md."
        if confirm "Configure PXE boot-pointer support now?" "N"; then
            ask_setting answer DHCP_PROXY_PXE_BOOT_SERVER "External PXE/TFTP boot server address (blank = skip PXE boot-pointer support)" ""
            if [[ -n "${answer[DHCP_PROXY_PXE_BOOT_SERVER]}" ]]; then
                ask_setting answer DHCP_PROXY_PXE_BOOT_FILENAME_BIOS "BIOS (legacy x86PC) boot filename (blank = skip BIOS clients)" ""
                ask_setting answer DHCP_PROXY_PXE_BOOT_FILENAME_UEFI "UEFI (x86-64/ARM64) boot filename (blank = skip UEFI clients)" ""
                print_ok "PXE boot-pointer support configured (external boot server: ${answer[DHCP_PROXY_PXE_BOOT_SERVER]})."
            fi
        fi

        print_ok "DHCP proxy mode enabled — subnet start: ${answer[DHCP_SUBNET_START]:-LAN of ${answer[IP_HTTP]}}"
    elif [[ "${answer[DHCP_MODE]}" = "dnsmasq-relay" ]]; then
        # What: relay mode needs only local and upstream IPs
        # Why: a relay injects no subnet, DNS or PXE options
        # From: Issue #1683 | PR #1858
        print_warn "dnsmasq-relay forwards every client's DHCP request to an upstream DHCP server on another segment."
        print_warn "The upstream server owns the whole lease and every option; LanCache injects nothing of its own here."

        # What: blank = empty key: the relay uses IP_HTTP
        # Why: dnsmasq_conf::render owns the blank case
        # From: Issue #1683 | PR #2017
        ask_setting answer DHCP_RELAY_LOCAL_ADDR "This relay's own IP on the client-facing network (giaddr, blank = ${answer[IP_HTTP]})" ""
        ask_setting answer UPSTREAM_DHCP_IP "Upstream DHCP server IP" "${answer[DHCP_GATEWAY]}"
        print_ok "DHCP relay mode enabled — relaying ${answer[DHCP_RELAY_LOCAL_ADDR]:-${answer[IP_HTTP]}} -> upstream ${answer[UPSTREAM_DHCP_IP]}"
    else
        print_ok "DHCP skipped — existing router DHCP remains active"
    fi

    # What: local private PTR zones, from the SOT default
    # Why: kea DDNS writes PTR records into these zones
    # From: Issue #1918 | PR #1858
    print_step "Reverse lookups (PTR)"
    word=$(sot_flag DNS_LOCAL_REVERSE_ZONES) || exit $?
    prompt_dns_local_reverse_zones "${word}" "${answer[DHCP_MODE]}"

    # What: optional external DNS server for unknown names
    # Why: a router may answer the names of LAN devices
    # From: Issue #1918 | PR #1858
    print_step "External DNS server (optional)"
    prompt_dns_upstream "" "" "" answer || exit $?
    for key in DNS_LOCAL_REVERSE_ZONES "${DNS_UPSTREAM_KEYS[@]}"; do
        answer["${key}"]="${!key}"
    done
    if [[ -n "${answer[DNS_UPSTREAM_SERVERS]}" ]]; then
        print_ok "External DNS: ${answer[DNS_UPSTREAM_SERVERS]}"
    else
        print_ok "No external DNS server; LanCache-NG resolves names itself"
    fi

    # What: asks for the NTP start value
    # Why: the watchdog runs chronyd in its container
    # From: Issue #1683 | PR #1912
    print_step "LanCache-NG-NTP"

    printf "  A small, self-contained NTP server, disciplined against public NTP\n"
    ntp_port=$(prod_env_default NTP_PORT) || exit $?
    printf "  servers, that serves time to LAN clients on UDP/%s. Enable/disable and\n" "${ntp_port}"
    printf "  upstream server list are then configured from the Admin UI.\n"
    word=$(default_word NTP_ENABLED) || exit $?
    printf "  Default: %s.\n\n" "${word}"

    confirm_flag "answer[NTP_ENABLED]" "Enable LanCache-NG-NTP?" NTP_ENABLED
    if [[ "${answer[NTP_ENABLED]}" = "1" ]]; then
        print_ok "LanCache-NG-NTP enabled — configure upstream servers from the Admin UI setup page"
    else
        print_ok "LanCache-NG-NTP skipped — can be enabled later from the Admin UI"
    fi

    # What: Admin UI login and bind address
    # Why: the Admin UI controls the whole stack
    # From: Issue #1683 | PR #1858
    print_step "Admin-UI access control"

    printf "  Admin-UI runs on %s — reachable from your LAN by default.\n" "${answer[IP_HTTP]}"
    printf "  Password protection is optional, but recommended on shared or untrusted networks.\n"
    ui_loopback=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
    printf "  To restrict the UI to this host later, set UI_BIND_IP=%s in .env.\n\n" "${ui_loopback}"

    answer[UI_AUTH_PASSWORD]=""
    # What: ask until protection or open access is set
    # Why: a "no" to both must not end the install
    # From: Issue #1683 | PR #1980
    while true; do
    if confirm "Protect Admin-UI with password?" "N"; then
        # What: open access is switched off with the choice
        # Why: the hash comes after the pull; a run may stop
        # From: Issue #1683 | PR #2017
        answer[ALLOW_INSECURE_UI]=false
        ui_user_default=$(prod_env_default SETUP_UI_USER_DEFAULT) || exit $?
        ask_setting answer UI_AUTH_USER "Username" "${ui_user_default}"

        # What: reads the stored user before the compare
        # Why: a read error must not rotate the password
        # From: Issue #1683 | PR #1858
        existing_ui_user=""
        if has_settings_file "${INSTALL_DIR}"; then
            existing_ui_user=$(get_env_var UI_AUTH_USER "${ENV_FILE}") || exit $?
        fi
        # What: the same user keeps the stored password
        # Why: any other user gets a new one after the pull
        # From: Issue #1683 | PR #2044
        if [[ "${existing_ui_user}" = "${answer[UI_AUTH_USER]}" ]]; then
            if env_key_has_usable_secret UI_AUTH_PASSWORD_HASH "${ENV_FILE}"; then
                answer[UI_AUTH_PASSWORD_HASH]=$(get_env_var UI_AUTH_PASSWORD_HASH "${ENV_FILE}") || exit $?
                print_ok "Existing Admin-UI password preserved"
            elif env_key_has_usable_secret UI_AUTH_PASSWORD "${ENV_FILE}"; then
                answer[UI_AUTH_PASSWORD]=$(get_env_var UI_AUTH_PASSWORD "${ENV_FILE}") || exit $?
                print_ok "Existing Admin-UI password preserved; it is stored as a hash after the image pull"
            fi
        fi
        break
    else
        confirm_flag open_ui "Allow Admin-UI without authentication?" ALLOW_INSECURE_UI
        if [[ "${open_ui}" = 1 ]]; then
            answer[ALLOW_INSECURE_UI]=true
            print_warn "No password protection — Admin-UI will be reachable on ${answer[IP_HTTP]}"
            print_warn "This is explicitly allowed by ALLOW_INSECURE_UI=true"
            break
        fi
        print_warn "The Admin-UI then needs a password; the question comes again."
    fi
    done

    # What: IPs missing here are offered after all answers
    # Why: no host change before every question is answered
    # From: Issue #1683 | PR #2017
    ensure_host_ipv4 "${answer[IP_HTTP]} ${detected_ip}" "${answer[IP_HTTP]}" "${answer[IP_HTTPS]}"

    # What: writes .env in one atomic step
    # Why: a half-written .env must never exist
    # From: Issue #1683 | PR #1858
    print_step "Writing .env"

    # What: from here on, the real install mutations run
    # Why: introspection mode must leave the host untouched
    # From: Issue #1683 | PR #1858
    if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then

    # What: creates the data folder after the last question
    # Why: a run stopped at a question leaves no folder
    # From: Issue #1683 | PR #2044
    make_dir "${answer[LANCACHE_STATE_DIR]}"

    # What: an answer wins over the caller's environment
    # Why: compose and every read take a shell value first
    # From: Issue #1683 | PR #2044
    unset "${!answer[@]}" UI_SESSION_TTL_SECONDS

    # What: an old .env.local is renamed or moved away
    # Why: the answers of this install must be what runs
    # From: Issue #1683 | PR #2017
    ENV_FILE=$(runtime_env_file_for_install_dir "${INSTALL_DIR}" write) || exit $?
    begin_settings_change "${ENV_FILE}"
    # What: a copy of the settings this install replaces
    # Why: the way back; it has keys of the Admin UI
    # From: Issue #1683 | PR #2017
    if [[ -n "${SETTINGS_BEFORE}" ]]; then
        env_copy=$(kept_copy_name "${ENV_FILE}" install) || exit $?
        SETTINGS_ADDED+=("${env_copy}")
        copy_with_attributes --content "${SETTINGS_BEFORE}" "${env_copy}" "Nothing was changed."
        print_ok "Previous settings kept in ${env_copy}"
    fi
    if [[ -f "${ENV_FILE}${OVERRIDE_SUFFIX}" ]]; then
        move_aside_into install_override "${ENV_FILE}${OVERRIDE_SUFFIX}" install
        SETTINGS_OVERRIDE_COPY="${install_override}"
        print_warn "Moved the override ${ENV_FILE}${OVERRIDE_SUFFIX} to ${install_override}; this install writes ${ENV_FILE} alone."
    fi
    ENV_FILE="${SETTINGS_NEW}"

    # What: secrets and session time of the settings before
    # Why: new ones would lock out secondaries and sessions
    # From: Issue #1683 | PR #2044
    rows=$(managed_secret_rows stack) || exit $?
    while read -r key _; do
        answer["${key}"]=$(get_env_var "${key}" "${ENV_FILE}") || exit $?
    done <<< "${rows}"$'\n'UI_SESSION_TTL_SECONDS
    # What: the answers in one move; the rest comes later
    # Why: what needs the network waits for the last answer
    # From: Issue #1683 | PR #2044
    with_lock "${ENV_FILE}" write_file_atomically "${ENV_FILE}" -- render_initial_env answer || exit $?

    # What: creates the cache dir; Docker creates the others
    # Why: it is the device of a volume, not a bind mount
    # From: Issue #1683 | PR #2044
    make_dir "${answer[CACHE_DIR]}"

    # What: ends the block opened before "Writing .env"
    # Why: its lines are not indented; this names the pair
    # From: Issue #1683 | PR #1858
    fi

    # What: shows the answers, asks to start
    # Why: nothing starts without the operator yes
    # From: Issue #1683 | PR #1858
    local dhcp_text=disabled ntp_text=disabled auth_text="disabled (explicitly allowed)"
    local -a proxy_rows=()
    [[ "${answer[DHCP_MODE]}" != kea ]] \
        || dhcp_text="${answer[DHCP_SUBNET]} on ${answer[DHCP_PROXY_INTERFACE]} (Pool: ${answer[DHCP_RANGE_START]}–${answer[DHCP_RANGE_END]})"
    [[ "${answer[NTP_ENABLED]}" != 1 ]] || ntp_text="enabled (configure upstream servers from the Admin UI)"
    [[ "${answer[AUTO_UPDATE_ENABLED]}" = 1 ]] || auto_update_text="disabled — manual: ./setup.sh update"
    [[ -z "${answer[UI_AUTH_USER]}" ]] || auth_text="enabled (user: ${answer[UI_AUTH_USER]})"
    [[ "${answer[DHCP_MODE]}" != dnsmasq-proxy ]] || proxy_rows=(
        "DHCP proxy subnet start" "${answer[DHCP_SUBNET_START]:-LAN of ${answer[IP_HTTP]}}"
        "  Listen interface" "${answer[DHCP_PROXY_INTERFACE]:-}"
        "  Router option (PXE-scoped)" "${answer[DHCP_PROXY_ROUTER]:-}"
        "  NTP option (PXE-scoped)" "${answer[DHCP_NTP_SERVERS]:-}"
        "  Domain option (PXE-scoped)" "${answer[DHCP_PROXY_DOMAIN]:-}"
        "  PXE boot filename" "${answer[DHCP_PROXY_BOOT_FILENAME]:-}"
        "  PXE boot server" "${answer[DHCP_PROXY_BOOT_SERVER]:-}"
        "  PXE boot-pointer server" "${answer[DHCP_PROXY_PXE_BOOT_SERVER]:-}"
        "  PXE boot-pointer (BIOS)" "${answer[DHCP_PROXY_PXE_BOOT_FILENAME_BIOS]:-}"
        "  PXE boot-pointer (UEFI)" "${answer[DHCP_PROXY_PXE_BOOT_FILENAME_UEFI]:-}")
    print_title_box "Configuration"
    print_values "" "HTTP IP" "${answer[IP_HTTP]}" "HTTPS IP" "${answer[IP_HTTPS]:-none, HTTPS mode is off}" \
        "Stack directory" "${INSTALL_DIR}" "Data directory" "${answer[LANCACHE_STATE_DIR]}" \
        "Cache" "${answer[CACHE_DIR]}" "Cache size" "${answer[CACHE_MAX_GB]} GiB" "Cache RAM" "${answer[CACHE_MEM_MB]} MB" \
        "DHCP mode" "${answer[DHCP_MODE]}" "DHCP server" "${dhcp_text}" "${proxy_rows[@]}" "LanCache-NG-NTP" "${ntp_text}" \
        "Central logging" "on for every service; switch each in the Admin UI (Logs)" "Scheduled updates" "${auto_update_text}" \
        "Admin-UI auth" "${auth_text}"
    print_upstream_block "External DNS" "${answer[DNS_UPSTREAM_SERVERS]}" "${answer[DNS_UPSTREAM_ZONES]}" \
        "${answer[DNS_UPSTREAM_UNSIGNED_ZONES]}" "${answer[DNS_LOCAL_REVERSE_ZONES]}"

    # What: "Start now?" asks like every yes/no question
    # Why: y, yes, n and no count; a typo asks again
    # From: Issue #1683 | PR #2017
    start_now=1
    confirm "Start now?" "Y" || start_now=0
    # What: skips the real start in introspection mode
    # Why: list-prompts must not change the host
    # From: Issue #1683 | PR #1858
    [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]] \
        || { HOST_SERVICES_AVAILABLE=0 start_stack_later "${INSTALL_DIR}" ""; exit 0; }

    cd "${INSTALL_DIR}" || exit $?
    # What: a stored plaintext password goes to that step
    # Why: only that step turns it into a hash
    # From: Issue #1683 | PR #2044
    [[ -z "${answer[UI_AUTH_PASSWORD]}" ]] || env_keys_write "${ENV_FILE}" "UI_AUTH_PASSWORD=${answer[UI_AUTH_PASSWORD]}"
    complete_env_and_pull "${INSTALL_DIR}" "${ENV_FILE}" "then rerun setup.sh." new

    run_kea_dhcp_activation_preflight "${ENV_FILE}"

    apply_settings_change
    turn_current_when_ready
    # What: this run is named by the link from here on
    # Why: the printed commands outlive a channel switch
    # From: Issue #1683 | PR #2044
    [[ "${CHANNEL_CODE_IN_PLACE}" = 1 ]] || SCRIPT_DIR=$(channel_active_link) || exit $?
    use_code_dir "${SCRIPT_DIR}"
    ENV_FILE="${SETTINGS_FILE}"
    # What: old settings are done; the .env stands
    # Why: up to here an abort goes back to the old settings
    # From: Issue #1683 | PR #2017
    retire_old_settings "${INSTALL_DIR}" "${ENV_FILE}" aside || exit $?

    # What: "Start now? n" stops here, units on for boot
    # Why: the stack must still start at the next boot
    # From: Issue #1683 | PR #2017
    print_step "Starting stack"
    if [[ "${start_now}" = 0 ]]; then
        write_lancache_host_services "${INSTALL_DIR}" boot
        exit 0
    fi
    set_health_context "${INSTALL_DIR}" "${ENV_FILE}"
    install_healthy=1
    apply_stack_update_ordered "${INSTALL_DIR}" || install_healthy=0
    [[ "${install_healthy}" = 0 ]] || print_ok "Stack started"

    # What: a chosen external DNS server is checked live
    # Why: the prompt promised: rolled back if still dead
    # From: Issue #1918 | PR #2017
    if [[ "${install_healthy}" = 1 && -n "${answer[DNS_UPSTREAM_SERVERS]}" ]]; then
        print_step "Checking the external DNS server"
        upstream_rc=0
        # What: the way back is "no external DNS server"
        # Why: install has no earlier setting to return to
        # From: Issue #1918 | PR #2017
        if ! dns_upstream_works "${INSTALL_DIR}" "${ENV_FILE}"; then
            upstream_rc=1
            run_rollback rollback_env_keys "${INSTALL_DIR}" "${ENV_FILE}" "external DNS setting" "${DNS_UPSTREAM_KEYS[@]/%/=}" || upstream_rc=2
        fi
        case "${upstream_rc}" in
            0) print_ok "External DNS server ${answer[DNS_UPSTREAM_SERVERS]} is in use" ;;
            1) print_warn "External DNS server ${answer[DNS_UPSTREAM_SERVERS]} did not work; LanCache-NG resolves names itself. Set it again with: ${SETUP_SH} configure-upstream-dns" ;;
            *)
                print_error "External DNS server ${answer[DNS_UPSTREAM_SERVERS]} did not work, and switching it off failed; see: ${SETUP_SH} debug"
                install_healthy=0
                ;;
        esac
    fi

    # What: boot start, drift repair and update after health
    # Why: they would start a broken stack over and over
    # From: Issue #1683 | PR #2017
    [[ "${install_healthy}" = 0 ]] || write_lancache_host_services "${INSTALL_DIR}" start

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
        print_result_banner '0;33' "LanCache-NG ${START_FAILED_TEXT}"
    else
        print_result_banner '0;32' "LanCache-NG is running!"
    fi
    print_values "" "Admin-UI" "${ui_url}${answer[UI_AUTH_USER]:+  (User: ${answer[UI_AUTH_USER]})}"
    if [[ "${answer[HTTPS_ENABLED]}" = "1" ]]; then
        ca_state_dir=$(prod_state_dir_for_key CA_DIR "${ENV_FILE}") || exit $?
        ca_cert_name=$(prod_env_default CA_CERT_FILE) || exit $?
        print_values "CA certificate (available after first start)" "File" "${ca_state_dir}/${ca_cert_name}" \
            "Use" "install on clients for HTTPS mode" "Guide" "${LANCACHE_REPO_URL}/wiki"
    fi
    print_client_dns "${answer[IP_HTTP]}" "${answer[IP_HTTPS]}"
    print_values "Commands" "Status" "${SETUP_SH} debug" "Update" "${SETUP_SH} update"
    # What: show the token a secondary registers with
    # Why: the operator needs it to register a secondary
    # From: Issue #1683 | PR #1980
    registration_token=$(get_env_var SECONDARY_REGISTRATION_TOKEN "${ENV_FILE}") || exit $?
    print_values "Secondary DNS" "Token" "${registration_token}" "Also in" "Admin-UI: DNS, Secondary DNS"
    # What: an unhealthy start ends with an error
    # Why: a caller must not take it for a finished install
    # From: Issue #1683 | PR #2017
    [[ "${install_healthy}" = 1 ]] \
        || die_with_recovery_help "The stack ${START_FAILED_TEXT}; its host services were not enabled. Fix the cause, then run setup.sh install again." "${INSTALL_DIR}"
}

ansi_for_fd BOLD 1 1; ansi_for_fd RESET 1 0
[[ "${SCRIPT_DIR}" = /dev/null ]] || use_code_dir "${SCRIPT_DIR}"

# What: a frame for the whole run, before any command
# Why: a signal waits for the cleanup; no end is silent
# From: Issue #1683 | PR #2017
on_exit ""

# What: every command once: needs, flags, value flags, words
# Why: root check, help, typos and start read one line
# From: Issue #1683 | PR #2044
setup_command="${1:-}"
case "${setup_command}" in
    # What: no command or help: prints help, changes nothing
    # Why: only the explicit install command installs
    # From: Issue #1683 | PR #1858
    "" | help | --help | -h)
        if [[ ! -f "${SCRIPT_DIR}/${LANCACHE_SOT}" ]]; then
            print_usage "LANCACHE_STATE_DIR in ${LANCACHE_SOT}" || exit $?
            exit 0
        fi
        load_script_dir_sot
        ensure_default_install_dir
        print_usage || exit $?
        ;;
    install) run_command "root tools code password" "" "" 1 cmd_install "${@:2}" ;;
    install-requirements | install-requirements-primary | install-requirements-secondary)
        setup_command=install-requirements
        run_command "root tools code password" "" "" 0 cmd_install_requirements "${@:2}"
        ;;
    list-prompts) run_command "" "" "" 1 cmd_list_prompts "${@:2}" ;;
    update) run_command "root tools code password" "" "" 1 cmd_update "${@:2}" ;;
    auto-update) run_command "root tools code password" "" "" 1 cmd_auto_update "${@:2}" ;;
    secondary | --secondary)
        setup_command=secondary
        run_command "root tools code" "--rotate" "--primary --token --name --listen-ip --listen-ip-https" 0 cmd_secondary "${@:2}"
        ;;
    update-ip | reconfigure | --reconfigure)
        setup_command=update-ip
        run_command "root tools" "" "" 1 cmd_update_ip "${@:2}"
        ;;
    configure-upstream-dns) run_command "root tools" "" "" 1 cmd_configure_upstream_dns "${@:2}" ;;
    reset-sign-in) run_command "root tools" "--yes" "" 1 cmd_reset_sign_in "${@:2}" ;;
    reset-to-last-known-good-config) run_command "root tools" "--yes" "" 4 cmd_reset_to_last_known_good_config "${@:2}" ;;
    backup) run_command "root tools" "--full --config" "--dest" 1 cmd_backup "${@:2}" ;;
    restore) run_command "root tools" "" "" 2 cmd_restore "${@:2}" ;;
    debug) run_command "" "" "" 1 cmd_debug "${@:2}" ;;
    create-logs-for-issue) run_command "" "" "--dest" 1 cmd_create_logs_for_issue "${@:2}" ;;
    # What: compose and the calls of units and older code
    # Why: their words go on unread; timers install nothing
    # From: Issue #1683 | PR #2044
    compose) run_command "" "" "" raw cmd_compose "${@:2}" ;;
    prepare-update) run_command "root" "" "" raw cmd_prepare_update "${@:2}" ;;
    converge-reconcile) run_command "root" "" "" raw cmd_converge_reconcile "${@:2}" ;;
    converge-tick) run_command "root" "" "" raw cmd_converge_tick "${@:2}" ;;
    openrc-loop) run_command "root" "" "" raw cmd_openrc_loop "${@:2}" ;;
    *) die "Unknown command: $1. Run './setup.sh --help' for available commands." ;;
esac
