import re
s=open('d1.sh').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:300]); s=s.replace(a,b)
def cut(name):
    global s
    m=re.search(r'(?:^#[^\n]*\n)*^'+re.escape(name)+r'\(\) [\{\(]\n.*?^[\}\)]\n\n?',s,re.M|re.S); assert m,name
    t=m.group(0); s=s[:m.start()]+s[m.end():]; return t
def body(name,new):
    global s
    m=re.search(r'^'+re.escape(name)+r'\(\) [\{\(]\n.*?^[\}\)]\n',s,re.M|re.S); assert m,name
    s=s[:m.start()]+new+s[m.end():]
def full(name,new):
    "Kommentarblock und Funktion ersetzen"
    global s
    m=re.search(r'(?:^#[^\n]*\n)*^'+re.escape(name)+r'\(\) [\{\(]\n.*?^[\}\)]\n',s,re.M|re.S); assert m,name
    s=s[:m.start()]+new+s[m.end():]
def before(name,new):
    global s
    m=re.search(r'(?:^#[^\n]*\n)*^'+re.escape(name)+r'\(\) [\{\(]\n',s,re.M); assert m,name
    s=s[:m.start()]+new+'\n'+s[m.start():]
def after(name,new):
    global s
    m=re.search(r'^'+re.escape(name)+r'\(\) [\{\(]\n.*?^[\}\)]\n',s,re.M|re.S); assert m,name
    s=s[:m.end()]+'\n'+new+s[m.end():]

# ---- 016
r('''            die "Usage: ./setup.sh reset-to-last-known-good-config <service> [install-dir] [snapshot-id]. Supported services: stack, kea, dns. Run './setup.sh reset-to-last-known-good-config --help' for details."
''','''            print_command_help reset-to-last-known-good-config >&2 || exit $?
            die "reset-to-last-known-good-config needs a service."
''')
r('''die "Unknown service '${service}' for reset-to-last-known-good-config. Supported: stack, kea, dns. Run './setup.sh reset-to-last-known-good-config --help' for details."
''','''print_command_help reset-to-last-known-good-config >&2 || exit $?
            die "Unknown service '${service}' for reset-to-last-known-good-config."
''')
r('''unlike Kea's single config file). Usage: ./setup.sh reset-to-last-known-good-config dns [install-dir] <zone> [snapshot-id] [--yes]"''','''unlike Kea's single config file). See: ./setup.sh reset-to-last-known-good-config --help"''')
# ---- 063 / 163
r('''    local service="" install_dir="${DEFAULT_INSTALL_DIR}" snapshot_id="" zone="" assume_yes=0
    local -a positional=()
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --yes|-y) assume_yes=1; shift ;;
            *) positional+=("$1"); shift ;;
        esac
    done
    service="${positional[0]:-}"
''','''    local service="" install_dir="${DEFAULT_INSTALL_DIR}" snapshot_id="" zone="" assume_yes=0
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
''')
r('''    case "${service}" in
        dns|pdns)
            zone="${rest[0]:-}"
            snapshot_id="${rest[1]:-}"
            ;;
        *)
            snapshot_id="${rest[0]:-}"
            ;;
    esac
''','''    if [[ "${service}" = dns ]]; then
        zone="${rest[0]:-}" snapshot_id="${rest[1]:-}"
    else
        snapshot_id="${rest[0]:-}"
    fi
''')
r('''        kea|dhcp)
            reset_kea''','''        kea)
            reset_kea''')
r('''        dns|pdns)
            # What: dns and pdns name the PowerDNS zones
            # Why: users name the service either way
            # From: Issue #1683 | PR #1912
            reset_dns''','''        dns)
            reset_dns''')
before('cmd_reset_to_last_known_good_config','''# What: takes --yes or -y out of the arguments
# Why: every command that asks reads it one way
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
''')
full('confirm_snapshot_rollback','''# What: asks $2 unless --yes was given ($1); no ends the run
# Why: nothing changes without an explicit yes
# From: Issue #1683 | PR #1985
confirm_unless_yes() {
    [[ "$1" != 1 ]] || return 0
    confirm "$2" "N" || die "Cancelled; nothing was changed."
}

# What: asks before rolling $1 back to snapshot $2
# Why: every rollback shares one question
# From: Issue #1683 | PR #1858
confirm_snapshot_rollback() {
    confirm_unless_yes "$3" "Roll $1 back to snapshot $2 now? This applies immediately."
}
''')
r('''    local install_dir="${DEFAULT_INSTALL_DIR}" assume_yes=0 env_file ui_svc key
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --yes|-y) assume_yes=1 ;;
            *) install_dir="$1" ;;
        esac
        shift
    done
    install_dir=$(resolve_stack_dir "${install_dir}") || exit $?
''','''    local install_dir="${DEFAULT_INSTALL_DIR}" assume_yes=0 env_file ui_svc key
    local -a positional=()
    split_yes_option assume_yes positional "$@"
    (( ${#positional[@]} == 0 )) || install_dir="${positional[-1]}"
    install_dir=$(resolve_stack_dir "${install_dir}") || exit $?
''')
r('''    # What: nothing changes without an explicit yes
    # Why: a curious run must not open the Admin UI
    # From: Issue #1683 | PR #1985
    if [[ "${assume_yes}" != "1" ]]; then
        print_warn "This removes the Admin UI password. Until you set a new one, anyone in the LAN can open the Admin UI."
        confirm "Turn the Admin UI sign-in off now?" "N" || die "Cancelled; nothing was changed."
    fi
''','''    print_warn "This removes the Admin UI password. Until you set a new one, anyone in the LAN can open the Admin UI."
    confirm_unless_yes "${assume_yes}" "Turn the Admin UI sign-in off now?"
''')
before('require_env_changes_apply','''# What: asks before a changed setting is applied
# Why: a no ends the run without an error
# From: Issue #1683
confirm_apply_changes() {
    confirm "Apply changes?" "N" || { printf "\\n  Cancelled.\\n\\n"; exit 0; }
}
''')
r('''    confirm "Apply changes?" "N" || { printf "\\n  Cancelled.\\n\\n"; exit 0; }
\n    local snapshot''','''    confirm_apply_changes
\n    local snapshot''')
r('''    confirm "Apply changes?" "N" || { printf "\\n  Cancelled.\\n\\n"; exit 0; }
    for key''','''    confirm_apply_changes
    for key''')
# preflight
r('''        print_warn "Kea activation will require an explicit confirmation because the safety check did not complete."
        confirm "Continue with Kea activation anyway?" "N" \\
            || die "Cancelled DHCP activation."
        return 0
    fi

    # What: the server address of the first DHCP offer
    # Why: names the existing server in the warning
    # From: Issue #1683 | PR #1912
    if [[ "${count}" != 0 ]]; then
''','''        print_warn "Kea activation will require an explicit confirmation because the safety check did not complete."
    # What: the server address of the first DHCP offer
    # Why: names the existing server in the warning
    # From: Issue #1683 | PR #1912
    elif [[ "${count}" != 0 ]]; then
''')
r('''        print_warn "Kea would become a second active DHCP server if you continue."
        confirm "Continue with Kea activation anyway?" "N" \\
            || die "Cancelled DHCP activation."
    else
        print_ok "No DHCP server answer was detected before Kea activation."
    fi
''','''        print_warn "Kea would become a second active DHCP server if you continue."
    else
        print_ok "No DHCP server answer was detected before Kea activation."
        return 0
    fi
    confirm "Continue with Kea activation anyway?" "N" || die "Cancelled DHCP activation."
''')
# ---- 026
r('''ask_checked name "Name of this secondary (a-z, 0-9, -)" ''','''ask_checked name "Name of this secondary (${secondary_rule_text})" ''')
# ---- 030
before('print_result_banner','''# What: prints a bold line "$1:" above a block
# Why: every such line looks the same
# From: Issue #1683
print_heading() {
    printf '  %s%s:%s\\n' "${BOLD}" "$1" "${RESET}"
}
''')
s,n=re.subn(r'''printf '\\n  %s(Current configuration):%s\\n' "\$\{BOLD\}" "\$\{RESET\}"''',r'''printf "\\n"
    print_heading "\1"''',s); print('cur',n)
s,n=re.subn(r'''printf '\\n  %s(New configuration):%s\\n' "\$\{BOLD\}" "\$\{RESET\}"''',r'''printf "\\n"
    print_heading "\1"''',s); print('new',n)
s,n=re.subn(r'''printf '  %s([A-Z][A-Za-z ]+):%s\\n' "\$\{BOLD\}" "\$\{RESET\}"''',r'''print_heading "\1"''',s); print('h',n)
r('''            printf 'Invalid release tag from git checkout: %s\\n' "${joined}" >&2
''','''            print_error "Invalid release tag from git checkout: ${joined}"
''')
r('''            printf 'Several release tags point at HEAD: %s\\n' "${joined}" >&2
''','''            print_error "Several release tags point at HEAD: ${joined}"
''')
r('''                local on off
                ansi_for_fd on 2 '0;31'
                ansi_for_fd off 2 0
                cat >&2 <<EOF || exit $?

${on}✗${off} Cannot resolve the '${release}' release channel.
\n''','''                print_error "Cannot resolve the '${release}' release channel."
                cat >&2 <<EOF || exit $?
\n''')
r('''        printf 'TCP connect to %s:%s failed (exit %s): %s\\n' "${ip}" "${port}" "${rc}" "${err}" >&2
''','''        print_error "Functional check failed: TCP connect to ${ip}:${port} (exit ${rc}): ${err}"
''')
r('''    if ! _tcp_port_reachable "${ip}" "${port}"; then
        print_error "Functional check failed: TCP connect to ${ip}:${port}"
        return 1
    fi
''','''    _tcp_port_reachable "${ip}" "${port}" || return 1
''')
# ---- 034 / 187
i=s.index("    printf 'deb [arch=%s signed-by=%s] %s/%s %s stable\\n' \\\n"); j=s.index('        || die "Failed to write ${repo_file} (exit $?)."',i)
s=s[:i]+'''    printf 'deb [arch=%s signed-by=%s] %s/%s %s stable\\n' \\
        "${dpkg_arch}" "${key_file}" "${DOCKER_REPO_URL}" "${os_id}" "${codename}" \\
        | write_file_atomically "${repo_file}" 0644 \\
'''+s[j:]
r('''        git -C "${old_dir}" show "${commit}^:${rel}" > "${src}" || die "Failed to restore ${src} from git (exit $?)."
        chmod "${perms}" "${src}" || die "Failed to set the mode of ${src} (exit $?)."
''','''        write_file_atomically "${src}" "${perms}" -- git -C "${old_dir}" show "${commit}^:${rel}" \\
            || die "Failed to restore ${src} from git (exit $?)."
''')
r('''        install -m 0600 "${old_env}" "${new_env}" || die''','''        write_file_atomically "${new_env}" 0600 < "${old_env}" || die''')
r('''    local env_file
    env_file=$(stack_settings_dir "$1") || exit $?
    env_file="${env_file}/.env"
    [[ -f "${env_file}.local" && ! -e "${env_file}" ]] || return 0
    mv -- "${env_file}.local" "${env_file}" \\
        || die "Failed to rename ${env_file}.local to ${env_file} (exit $?)."
    print_warn''','''    local env_file
    env_file=$(stack_settings_dir "$1") || exit $?
    env_file="${env_file}/.env"
    [[ -f "${env_file}.local" && ! -e "${env_file}" ]] || return 0
    with_env_lock "${env_file}" _rename_lone_env_local_locked "${env_file}" || exit $?
}

# What: renames $1.local to $1 while $1 does not exist
# Why: under the lock the Admin UI cannot write it first
# From: Issue #1683
_rename_lone_env_local_locked() {
    local env_file="$1"
    [[ ! -e "${env_file}" ]] || return 0
    mv -- "${env_file}.local" "${env_file}" \\
        || die "Failed to rename ${env_file}.local to ${env_file} (exit $?)."
    print_warn''')
# ---- 039
r('''# What: names of the operator's compose override file
''','''# What: name of the link to the running channel's code
# Why: every reader of the link takes it from here
# From: Issue #1683
readonly CHANNEL_LINK_NAME=current
# What: names of the operator's compose override file
''')
r('''    stack="${dir%/*}/current/${PROD_STACK_REL}"''','''    stack="${dir%/*}/${CHANNEL_LINK_NAME}/${PROD_STACK_REL}"''')
r('''-f "${dir}/current/${PROD_COMPOSE_REL}" ]]''','''-f "${dir}/${CHANNEL_LINK_NAME}/${PROD_COMPOSE_REL}" ]]''')
r('''        out="${dir}/current/${PROD_STACK_REL}"''','''        out="${dir}/${CHANNEL_LINK_NAME}/${PROD_STACK_REL}"''')
r('''    printf '%s/current\\n' "${DEFAULT_INSTALL_DIR}"''','''    printf '%s/%s\\n' "${DEFAULT_INSTALL_DIR}" "${CHANNEL_LINK_NAME}"''')
r('''    ln -sfn current/setup.sh "${top}"''','''    ln -sfn "${CHANNEL_LINK_NAME}/setup.sh" "${top}"''')
# ---- 041
r('''    local retired
    retired=$(lancache_release_rows retired) || exit $?
    awk -v c="$1" '$1 == c { sub(/^[^ ]+ /, ""); print; exit }' <<< "${retired}"
''','''    local retired
    retired=$(lancache_release_rows retired) || exit $?
    awk -v c="$1" '$1 == c { sub(/^[^ ]+ /, ""); print "no longer supported (" $0 ")"; exit }' <<< "${retired}"
''')
r('''is no longer supported (${reason}). Set LANCACHE''','''is ${reason}. Set LANCACHE''')
r('''    if [[ -n "${reason}" ]]; then
        reason="no longer supported (${reason})"
    else
        reason="not offered"
    fi
    printf "'%s' is %s; use one of: %s\\n" "$1" "${reason}" "${selectable}"
''','''    printf "'%s' is %s; use one of: %s\\n" "$1" "${reason:-not offered}" "${selectable}"
''')
# ---- 042
r('''    [[ "${repo}" != "${root}" ]] || return 0
    [[ "${repo%/*}" = "${root}" ]] || return 1
''','''    [[ "${repo%/*}" = "${root}" ]] || return 1
''')
r('''    local repo root pointers
    repo=''','''    local repo root pointers
    ! is_channel_root_dir "$1" || return 0
    repo=''')
# ---- 049 / 139
before('stack_up','''# What: starts stack $1 again and waits until it is healthy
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
''')
r('''    # What: "runs again" only for a healthy quickstart stack
    # Why: a restart that did not come up is a failure
    # From: Issue #1683 | PR #1858
    local rc=0
    stack_up "${old_dir}" "${old_dir}/.env" -d --wait-healthy || rc=$?
    case "${rc}" in
        0) ;;
        3) print_error "Failed to restart the quickstart stack in ${old_dir}."; return 1 ;;
        *) print_error "The quickstart stack in ${old_dir} did not become healthy."; return 1 ;;
    esac
''','''    restart_stack_healthy "${old_dir}" "${old_dir}/.env" "quickstart stack in ${old_dir}" || return 1
''')
r('''    # What: "back" only for a healthy stack
    # Why: a roll-back that did not come up is a failure
    # From: Issue #1683 | PR #2017
    stack_up "${install_dir}" "${env_file}" -d --wait-healthy || rc=$?
    case "${rc}" in
        0) ;;
        3) print_error "Failed to restart the stack with the previous ${what}."; return 1 ;;
        *) print_error "The stack with the previous ${what} did not become healthy."; return 1 ;;
    esac
''','''    restart_stack_healthy "${install_dir}" "${env_file}" "stack with the previous ${what}" || return 1
''')
before('backup_cleanup','''# What: starts a stack this run stopped, if it ran before
# Why: in a subshell, so an exit in it skips no resume
# From: Issue #1683 | PR #2017
restart_noted_stack() {
    [[ "${stack_stopped}" = 1 && "${stack_was_running}" = 1 ]] || return 0
    ( compose_stack_start "$1" "$2" )
}
''')
i=s.index('    if [[ "${stack_stopped}" = "1" && "${stack_was_running}" = "1" ]]; then\n'); j=s.index('    resume_convergence\n',i)
s=s[:i]+'''    # What: a lone backup waits for the restart
    # Why: in an update, the update's gate follows
    # From: Issue #1683 | PR #2017
    local wait=0 start_rc=0
    [[ "${complete}" != 1 || "${backup_in_update}" = 1 ]] || wait=1
    restart_noted_stack "${install_dir}" "${wait}" || start_rc=$?
    if [[ "${wait}" = 1 && ( "${start_rc}" -eq 1 || "${start_rc}" -eq 2 ) ]]; then
        print_warn "The backup is complete, but the restarted stack is not healthy; see: ${SCRIPT_DIR}/setup.sh debug ${install_dir}"
    fi
'''+s[j:]
r('''            # What: restarts only if it was running
            # Why: a stopped stack must stay stopped
            # From: Issue #1683 | PR #1858
            if [[ "${stack_was_running}" = "1" ]]; then
                # What: the restart must become healthy
                # Why: in ( ) its exit skips no resume
                # From: Issue #1683 | PR #2017
                if ! ( compose_stack_start "${install_dir}" 1 ); then
                    print_error "Files restored, but the restarted stack is not healthy; see: ${SCRIPT_DIR}/setup.sh debug ${install_dir}"
                    status=1
                fi
            fi
''','''            if ! restart_noted_stack "${install_dir}" 1; then
                print_error "Files restored, but the restarted stack is not healthy; see: ${SCRIPT_DIR}/setup.sh debug ${install_dir}"
                status=1
            fi
''')
# ---- 059
body('kea_ctrl_send','''kea_ctrl_send() {
    local response
    http_post_or_die response "Kea's control API" "$1" "$4" "Is the dhcp container running?" "" "$2" "$3"
    printf '%s\\n' "${response}"
}
''')
after('http_post_json','''# What: posts $4 to $2 at URL $3; every failure ends the run
# Why: Kea and the primary read the result one way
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
''')
r('''    http_post_json _kit_out code "${primary}${route}" "${request}" || case $? in
        1) die "Failed to connect to primary server at ${primary}. Check the URL, network connectivity, and that the primary service is running." ;;
        2) die "Unrecognized response from primary server at ${primary}." ;;
        *) die "Primary server rejected the registration request with HTTP ${code}. Verify the registration token, secondary name, and primary server logs." ;;
    esac
''','''    http_post_or_die _kit_out "the primary server" "${primary}${route}" "${request}" \\
        "Check the URL, network connectivity, and that the primary service is running." \\
        "Verify the registration token, secondary name, and primary server logs."
''')
r('''preview="$6" request route code
''','''preview="$6" request route
''')
# ---- 062 / 113
before('require_docker_buildx','''# What: prints the Buildx version, or why there is none
# Why: every check asks the plugin the same way
# From: Issue #1683
docker_buildx_version() {
    docker buildx version 2>&1
}
''')
r('''    out=$(docker buildx version 2>&1) || rc=$?
''','''    out=$(docker_buildx_version) || rc=$?
''')
r('''    if ! out=$(docker buildx version 2>&1); then
''','''    if ! out=$(docker_buildx_version); then
''')
r('''    if ! info=$(docker info 2>&1); then
        print_warn''','''    if ! _docker_info_round; then
        print_warn''')
# ---- 065
before('service_container_id','''# What: names the stack the health functions look at
# Why: dir and env file always change together
# From: Issue #1683
set_health_context() {
    _UPDATE_STACK_DIR="$1"
    _UPDATE_ENV_FILE="$2"
}
''')
r('''    _UPDATE_STACK_DIR="$1"
    _UPDATE_ENV_FILE="$2"
    stack_services_into''','''    set_health_context "$1" "$2"
    stack_services_into''')
r('''    _UPDATE_STACK_DIR="${stack_dir}"
    _UPDATE_ENV_FILE="${env_file}"
''','''    set_health_context "${stack_dir}" "${env_file}"
''')
r('''    _UPDATE_ENV_FILE="${new_env}" _UPDATE_STACK_DIR="${stack_dir}"
''','''    set_health_context "${stack_dir}" "${new_env}"
''')
r('''    _UPDATE_STACK_DIR="${install_dir}" _UPDATE_ENV_FILE="${env_file}"
''','''    set_health_context "${install_dir}" "${env_file}"
''')
r('''    _UPDATE_ENV_FILE=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    _UPDATE_STACK_DIR="${install_dir}"
''','''    env_file=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
    set_health_context "${install_dir}" "${env_file}"
''')
# ---- 070
r('''    print_ok "Scheduled automatic updates enabled (ordered, health-gated, daily)"
''','''    print_ok "Scheduled automatic updates ${auto_update_text}"
''')
r('''"enabled (ordered, health-gated, daily)"''','''"${auto_update_text}"''')
r('''AUTO_UPDATE_ENABLED=0
confirm_flag AUTO_UPDATE_ENABLED''','''auto_update_text=$(prod_env_default AUTO_UPDATE_TIMER_CALENDAR) || exit $?
auto_update_text="enabled (ordered, health-gated, ${auto_update_text})"
AUTO_UPDATE_ENABLED=0
confirm_flag AUTO_UPDATE_ENABLED''')
# ---- 071
r('''LANCACHE_REPO_URL="https://github.com/wiki-mod/lancache-ng"
''','''LANCACHE_REPO_URL="https://github.com/wiki-mod/lancache-ng"
# What: owner and name of the repository
# Why: image prefix and raw file URL read one value
# From: Issue #1683
LANCACHE_REPO_SLUG="${LANCACHE_REPO_URL#https://github.com/}"
''')
r('''${LANCACHE_REPO_URL#https://github.com/}''','''${LANCACHE_REPO_SLUG}''',3); r('''LANCACHE_REPO_SLUG="${LANCACHE_REPO_SLUG}"''','''LANCACHE_REPO_SLUG="${LANCACHE_REPO_URL#https://github.com/}"''')
# ---- 072
i=s.index('    # What: older Buildx prints a text with a Digest line'); j=s.index('    return "${_digest_rc}"',i)
s=s[:i]+'''    # What: older Buildx prints a text with a Digest line
    # Why: it ignores the format for a single manifest
    # From: Issue #1683
    if [[ "${_digest_rc}" = 0 ]]; then
        if [[ "${_digest_ref}" =~ (^|$'\\n')(Digest:[[:space:]]+)?(sha256:[0-9a-f]{64})($|[[:space:]]) ]]; then
            _digest_ref="${BASH_REMATCH[3]}"
        else
            _digest_ref="no digest in: ${_digest_ref:-<empty>}" _digest_rc=2
        fi
    fi
'''+s[j:]
r('''        [[ "${digest}" =~ ^sha256:[0-9a-f]{64}$ ]] \\
            || die "${ref} returned an invalid digest: ${digest:-<empty>}."
''','')
# ---- 076 / 078 / 080 / 165
r('''    [[ "${answer}" = y || "${answer}" = yes ]]
}
''','''    is_yes "${answer}"
}

# What: true if answer $1 means yes
# Why: the check and the reading know the same words
# From: Issue #1683
is_yes() {
    [[ "$1" = y || "$1" = yes ]]
}
''')
body('is_yes_no','''is_yes_no() {
    is_yes "$1" || [[ "$1" = n || "$1" = no ]]
}
''')
r('''    ! confirm "$2" "$3" || _confirm_flag_ref=1
''','''    _confirm_flag_ref=0
    ! confirm "$2" "$3" || _confirm_flag_ref=1
''')
r('''    [[ "${1,,}" = "all" || "${1,,}" = "domains" ]]
''','''    [[ "$1" = all || "$1" = domains ]]
''')
r('''is_dns_forward_scope "Not 'all' or 'domains'"
    if [[ "${scope,,}" = "domains" ]]; then
''','''is_dns_forward_scope "Not 'all' or 'domains'" 0 lower_case
    if [[ "${scope}" = domains ]]; then
''')
before('_list_answer_ok','''# What: splits list answer $2; the word $3 means none
# Why: check and result read the answer one way
# From: Issue #1683
list_answer_into() {
    if [[ -n "$3" && "${2,,}" = "$3" ]]; then
        list_items_into "$1" ""
    else
        list_items_into "$1" "$2"
    fi
}
''')
r('''    [[ -n "${none_word}" && "${text,,}" = "${none_word}" ]] || list_items_into items "${text}"
''','''    list_answer_into items "${text}" "${none_word}"
''')
r('''    _ask_list_ref=()
    [[ -n "${none_word}" && "${answer,,}" = "${none_word}" ]] || list_items_into _ask_list_ref "${answer}"
''','''    list_answer_into _ask_list_ref "${answer}" "${none_word}"
''')
# ---- 086
before('validate_lancache_image_tag','''# What: true for a tag that names one build for good
# Why: update, restore and check accept the same forms
# From: Issue #1683
is_fixed_image_tag() {
    is_commit_image_tag "$1" || is_release_tag "$1"
}
''')
body('validate_lancache_image_tag','''validate_lancache_image_tag() {
    ! is_fixed_image_tag "$1" || return 0
    # What: a short or malformed sha- pin gets its own text
    # Why: AG-REL-015: full 40-hex SHA only
    # From: Issue #1683 | PR #1912
    [[ "$1" != sha-* ]] \\
        || die "LANCACHE_IMAGE_TAG '$1' is not sha-<40-hex commit SHA>. Set the full commit SHA, a vX.Y.Z tag or a channel."
    die "LANCACHE_IMAGE_TAG must be sha-<40-hex commit SHA> or a vX.Y.Z / vX.Y.Z-rc.N release tag."
}
''')
r('''    if [[ "${preserve_image_tag}" = "1" ]] \\
        && { is_commit_image_tag "${existing_image_tag}" || is_release_tag "${existing_image_tag}"; }; then
''','''    if [[ "${preserve_image_tag}" = "1" ]] && is_fixed_image_tag "${existing_image_tag}"; then
''')
r('''        if is_commit_image_tag "${tag}" || is_release_tag "${tag}"; then
''','''        if is_fixed_image_tag "${tag}"; then
''')
# ---- 088 / 089
before('warn_experimental_channel','''# What: true if channel $1 is not the default channel
# Why: every other channel holds untested daily builds
# From: Issue #1683 | PR #1858
is_experimental_channel() {
    local default asked
    default=$(lancache_sot_value install_channel release) || exit $?
    default=$(lancache_stack_pointer_channel_for "${default}") || exit $?
    asked=$(lancache_stack_pointer_channel_for "$1") || exit $?
    [[ "${asked}" != "${default}" ]]
}
''')
full('confirm_experimental_channel','''# What: a new install from channel $1 asks once if untested
# Why: a preset and a typed channel take the same path
# From: Issue #1683
confirm_install_channel() {
    [[ "$2" = install && -z "${LANCACHE_CHANNEL_CONFIRMED:-}" ]] || return 0
    is_experimental_channel "$1" || return 0
    warn_experimental_channel "$1"
    confirm "Install from $1 anyway?" "N" || return 1
    export LANCACHE_CHANNEL_CONFIRMED=1
}
''')
r('''    local default="$1" role="$2" install_channel selectable channel_hint offered current
    install_channel=$(lancache_sot_value install_channel release) || exit $?
''','''    local default="$1" role="$2" selectable channel_hint offered current
''')
r('''        # What: a preset channel takes the nightly path
        # Why: same warning and second yes as the prompt
        # From: Issue #1683
        if [[ "${role}" = install && "${LANCACHE_IMAGE_CHANNEL}" != "${install_channel}" ]] \\
            && list_has "${LANCACHE_IMAGE_CHANNEL}" "${selectable}" \\
            && [[ -z "${LANCACHE_CHANNEL_CONFIRMED:-}" ]]; then
            confirm_experimental_channel "${LANCACHE_IMAGE_CHANNEL}" \\
                || die "Install cancelled; nothing was changed."
        fi
''','''        confirm_install_channel "${LANCACHE_IMAGE_CHANNEL}" "${role}" \\
            || die "Install cancelled; nothing was changed."
''')
r('''        # What: install: another channel, a second yes
        # Why: untested builds never install unwarned
        # From: Issue #1683 | PR #1858
        if [[ "${role}" = install && "${LANCACHE_IMAGE_CHANNEL}" != "${install_channel}" ]]; then
            confirm_experimental_channel "${LANCACHE_IMAGE_CHANNEL}" || continue
        fi
''','''        confirm_install_channel "${LANCACHE_IMAGE_CHANNEL}" "${role}" || continue
''')
r('''        if [[ "${offered}" = "${install_channel}" ]]; then
            printf "  %s — tested releases; the recommended default.\\n" "${offered}"
        else
            printf "  %s — experimental daily builds; they may break; not for production.\\n" "${offered}"
        fi
''','''        if is_experimental_channel "${offered}"; then
            printf "  %s — experimental daily builds; they may break; not for production.\\n" "${offered}"
        else
            printf "  %s — tested releases; the recommended default.\\n" "${offered}"
        fi
''')
r('''    install_channel=$(lancache_sot_value install_channel release) \\
        || die "Cannot read release.install_channel (exit $?)."
    install_channel=$(lancache_stack_pointer_channel_for "${install_channel}") || exit $?
    if [[ "${pointer_channel}" != "${install_channel}" ]]; then
''','''    if is_experimental_channel "${channel}"; then
''')
r('''line changed
    local install_channel
''','''line changed
''')
# ---- 090 / 091
before('lancache_channel_ref_pass','''# What: registry $1, prefix $2, image $3, tag $4 as a name
# Why: one form for pins, digests and the platform check
# From: Issue #1683
lancache_image_name() {
    printf '%s/%s/%s:%s\\n' "$1" "$2" "$3" "$4"
}
''')
r('''        ref="${registry}/${prefix}/${slug}:${pointer_channel}"
''','''        ref=$(lancache_image_name "${registry}" "${prefix}" "${slug}" "${pointer_channel}") || exit $?
''')
r('''        printf '%s=%s/%s/%s@%s\\n' "${var}" "${registry}" "${prefix}" "${slug}" "${digest}"
''','''        printf '%s=%s@%s\\n' "${var}" "${ref%:*}" "${digest}"
''')
r('''        printf '%s=%s/%s/%s:%s\\n' "${var}" "${registry}" "${prefix}" "${slug}" "${tag}"
''','''        name=$(lancache_image_name "${registry}" "${prefix}" "${slug}" "${tag}") || exit $?
        printf '%s=%s\\n' "${var}" "${name}"
''')
r('''    local env_file="$1" tag="$2" channels registry prefix vars var slug head pinned pinned_keys var_keys
''','''    local env_file="$1" tag="$2" channels registry prefix vars var slug name head pinned pinned_keys var_keys
''')
r('''    image="${registry}/${prefix}/dns:${tag}"
''','''    image=$(lancache_image_name "${registry}" "${prefix}" dns "${tag}") || exit $?
''')
r('''    if [[ -n "${single_platform}" && "${single_platform}" != "<no value>/<no value>" && "${single_platform}" != "unknown/unknown" ]]; then
''','''    # What: only os/arch counts as the answer
    # Why: older Buildx ignores the format and prints a text
    # From: Issue #1683
    if [[ "${single_platform}" =~ ^[a-z0-9]+/[a-z0-9]+$ && "${single_platform}" != "unknown/unknown" ]]; then
''')
# ---- 093
after('channel_pins_head','''# What: true if the kept pins were read for head line $1
# Why: another registry or channel needs a new read
# From: Issue #1683
channel_pins_match() {
    [[ "${LANCACHE_CHANNEL_PINS:-}" = "$1"$'\\n'* ]]
}
''')
r('''    [[ "${LANCACHE_CHANNEL_PINS:-}" != "${head}"$'\\n'* ]] || return 0
''','''    ! channel_pins_match "${head}" || return 0
''')
r('''        if [[ "${LANCACHE_CHANNEL_PINS:-}" = "${head}"$'\\n'* ]]; then
''','''        if channel_pins_match "${head}"; then
''')
# ---- 122
r('''# What: name of the link to the running channel's code
''','''# What: where git keeps the branches of the origin
# Why: every lookup of an origin branch names one place
# From: Issue #1683
readonly ORIGIN_BRANCHES=refs/remotes/origin
# What: name of the link to the running channel's code
''')
s,n=re.subn(r'refs/remotes/origin/\$',r'${ORIGIN_BRANCHES}/$',s); assert n==3,n
# ---- 124
r('''    PROD_COMPOSE="${SCRIPT_DIR}/${PROD_COMPOSE_REL}"
''','''    PROD_COMPOSE="${SCRIPT_DIR}/${PROD_COMPOSE_REL}"
    PROD_STACK_DIR="${SCRIPT_DIR}/${PROD_STACK_REL}"
    # What: the lock wait of the old code is dropped
    # Why: each code reads the value of its own SOT
    # From: Issue #1683
    _ENV_LOCK_WAIT=""
''')
s=s.replace('${PROD_COMPOSE%/*}','${PROD_STACK_DIR}')
# ---- 135
r('''        bash "${dir%/"${PROD_STACK_REL}"}/setup.sh" compose "${dir}" up -d
''','''        STACK_SETUP_SH="${dir%/"${PROD_STACK_REL}"}/setup.sh" stack_compose "${dir}" "${dir}/.env" up -d
''')
# ---- 166
r('''    printf -v rule '%*s' "$1" ''
    printf '%s\\n' "${rule// /═}"
''','''    printf -v rule '%*s' "$1" ''
    printf '%s\\n' "${rule// /${2:-═}}"
''')
r('''printf '%s┌──────────────────────────────────────────────┐%s\\n' "${BOLD}" "${RESET}"
''','''frame_line=$(rule_line 46 ─) || exit $?
printf '%s┌%s┐%s\\n' "${BOLD}" "${frame_line}" "${RESET}"
''')
r('''printf '%s├──────────────────────────────────────────────┤%s\\n' "${BOLD}" "${RESET}"
''','''printf '%s├%s┤%s\\n' "${BOLD}" "${frame_line}" "${RESET}"
''')
r('''printf '%s└──────────────────────────────────────────────┘%s\\n\\n' "${BOLD}" "${RESET}"
''','''printf '%s└%s┘%s\\n\\n' "${BOLD}" "${frame_line}" "${RESET}"
''')
# ---- 167
before('cmd_update_ip','''# What: the HTTP and HTTPS IP as a block, under title $1
# Why: old and new values read the same
# From: Issue #1683
print_ip_block() {
    print_heading "$1"
    printf "    HTTP IP:     %s\\n" "$2"
    printf "    HTTPS IP:    %s\\n\\n" "$3"
}
''')
before('cmd_configure_upstream_dns','''# What: the external DNS setting as a block, under title $1
# Why: old and new values read the same
# From: Issue #1683
print_upstream_block() {
    local reverse=off
    [[ "$5" != 1 ]] || reverse=on
    print_heading "$1"
    printf "    DNS servers:        %s\\n" "${2:-none (LanCache-NG resolves names itself)}"
    printf "    Forwarded domains:  %s\\n" "${3:-all}"
    printf "    No DNSSEC:          %s\\n" "${4:-none}"
    printf "    Local PTR zones:    %s\\n\\n" "${reverse}"
}
''')
r('''    print_heading "Current configuration"
    printf "    HTTP IP:     %s\\n" "${current_ip_http}"
    printf "    HTTPS IP:    %s\\n" "${current_ip_https}"
    printf "\\n"
''','''    print_ip_block "Current configuration" "${current_ip_http}" "${current_ip_https}"
''')
r('''    print_heading "New configuration"
    printf "    HTTP IP:     %s\\n" "${new_ip_http}"
    printf "    HTTPS IP:    %s\\n" "${new_ip_https}"
    printf "\\n"
''','''    print_ip_block "New configuration" "${new_ip_http}" "${new_ip_https}"
''')
i=s.index('    print_heading "Current configuration"\n    printf "    DNS servers:'); j=s.index('"${old_reverse_word}"\n',i)+len('"${old_reverse_word}"\n')
s=s[:i]+'''    print_upstream_block "Current configuration" "${old_servers}" "${old_zones}" "${old_unsigned}" "${old_reverse}"
'''+s[j:]
i=s.index('    print_heading "New configuration"\n    printf "    DNS servers:'); j=s.index('"${new_reverse_word}"\n',i)+len('"${new_reverse_word}"\n')
s=s[:i]+'''    print_upstream_block "New configuration" "${DNS_UPSTREAM_SERVERS}" "${DNS_UPSTREAM_ZONES}" \\
        "${DNS_UPSTREAM_UNSIGNED_ZONES}" "${DNS_LOCAL_REVERSE_ZONES}"
'''+s[j:]
r('''reverse="" old_reverse_word new_reverse_word
''','''reverse="" key
    local -a changes=()
''')
# ---- 171
before('die_convergence_kept_paused','''# What: ends the run unless result $1 of a change is 0
# Why: 1: back to the old state; else: stuck, stays paused
# From: Issue #1683
finish_gated_change() {
    case "$1" in
        0) ;;
        1) die_with_recovery_help "$2" "$4" ;;
        *) die_convergence_kept_paused "$3" "$4" ;;
    esac
}
''')
i=s.index('    if [[ "${apply_rc}" -eq 2 ]]; then\n        die_convergence_kept_paused "The migrated stack'); j=s.index('    write_lancache_host_services "${stack_dir}"\n',i)
s=s[:i]+'''    finish_gated_change "${apply_rc}" \\
        "The migrated stack failed its health gate; the quickstart stack in ${old_dir} runs again and nothing counts as migrated. Fix the cause, then rerun setup.sh update." \\
        "The migrated stack failed its health gate, and restarting the quickstart stack in ${old_dir} failed too." "${old_dir}"
'''+s[j:]
i=s.index('    if [[ "${apply_rc}" -ne 0 ]]; then\n        [[ "${apply_rc}" -eq 1 ]]'); j=s.index('    fi\n',i)+7
s=s[:i]+'''    finish_gated_change "${apply_rc}" \\
        "Update failed its post-update health gate and was rolled back to the pre-update backup. Investigate before retrying." \\
        "The update failed its health gate, and the rollback to the pre-update backup failed too." "${install_dir}"
'''+s[j:]
i=s.index('    case "${rc}" in\n        0) ;;\n        1) die_with_recovery_help "The new ${what}'); j=s.index('    esac\n',i)+9
s=s[:i]+'''    finish_gated_change "${rc}" \\
        "The new ${what} failed the health gate; the stack is back to the previous ${what}.${hint:+ ${hint}}" \\
        "The new ${what} failed the health gate, and going back to the previous ${what} failed too." "${install_dir}"
'''+s[j:]
i=s.index('    case "${apply_rc}" in\n        0) print_ok "External DNS setting applied'); j=s.index('    esac\n',i)+9
s=s[:i]+'''    finish_gated_change "${apply_rc}" \\
        "The new external DNS setting did not work after the start; the previous setting is active again." \\
        "The new external DNS setting did not work, and restoring the previous one failed too." "${install_dir}"
    print_ok "External DNS setting applied and active in the dns container"
'''+s[j:]
# ---- 172
r('''write_compressed_tar() {
    local ext="$1" archive="$2" parent="$3" entry="$4" command
''','''write_compressed_tar() {
    local archive="$1" parent="$2" entry="$3" command
''')
r('''    command=$(archive_compressor command "${ext}") || exit $?
''','''    command=$(archive_compressor command "${archive##*.}") || exit $?
''')
before('write_compressed_tar','''# What: archive path $1 with the best compressor's ending
# Why: the ending names the compressor that packs it
# From: Issue #1683
archive_path() {
    local ext
    ext=$(archive_compressor best) || exit $?
    printf '%s.tar.%s\\n' "$1" "${ext}"
}
''')
r('''    archive_ext=$(archive_compressor best) || exit $?
    archive="${backup_root}/lancache-ng-${mode}-${stamp}.tar.${archive_ext}"
''','''    archive=$(archive_path "${backup_root}/lancache-ng-${mode}-${stamp}") || exit $?
''')
r('''    write_compressed_tar "${archive_ext}" "${archive}"''','''    write_compressed_tar "${archive}"''')
r('''    ext=$(archive_compressor best) || exit $?
    archive="${dest_root}/lancache-ng-issue-logs-${stamp}.tar.${ext}"
    write_compressed_tar "${ext}" "${archive}"''','''    archive=$(archive_path "${dest_root}/lancache-ng-issue-logs-${stamp}") || exit $?
    write_compressed_tar "${archive}"''')
r('local stamp ext archive dock_ver comp_ver kern_ver upt_ver os_name','local stamp archive dock_ver comp_ver kern_ver upt_ver os_name')
s,n=re.subn(r'(local [^\n]*) archive_ext\b',r'\1',s); print('archive_ext local',n)
# ---- 180
before('logbundle_capture','''# What: runs a command; a failed one adds "(exit N)"
# Why: the bundle marks every failed command the same way
# From: Issue #1683
output_with_exit() {
    local text rc=0
    text=$("$@" 2>&1) || rc=$?
    [[ "${rc}" -eq 0 ]] || text+="${text:+$'\\n'}(exit ${rc})"
    printf '%s\\n' "${text}"
}
''')
r('''    local secrets_file="$1" out="$2" text rc=0
    shift 2
    text=$("$@" 2>&1) || rc=$?
    [[ "${rc}" -eq 0 ]] || text+=$'\\n'"(exit ${rc})"
    logbundle_redact_stream "${secrets_file}" <<< "${text}" > "${out}" \\
''','''    local secrets_file="$1" out="$2"
    shift 2
    output_with_exit "$@" | logbundle_redact_stream "${secrets_file}" > "${out}" \\
''')
for v,c in (('dock_ver','docker --version'),('kern_ver','uname -srm'),('upt_ver','uptime')):
    r(v+'=$('+c+''' 2>&1 || printf ' (exit %s)' "$?")''',v+'=$(output_with_exit '+c+')')
r('''comp_ver=$(compose_v2_version || printf ' (exit %s)' "$?")''','''comp_ver=$(output_with_exit compose_v2_version)''')
r('''df -h 2>&1 || printf '(df failed, exit %s)\\n' "$?"''','''output_with_exit df -h''')
r('''free -m 2>&1 || printf '(free failed, exit %s)\\n' "$?"''','''output_with_exit free -m''')
r('''ps aux --sort=-rss 2>&1 || printf '(ps failed, exit %s)\\n' "$?"''','''output_with_exit ps aux --sort=-rss''')
r('''logbundle_host_path_listing() {
    local dir="$1" out="$2"
''','''logbundle_host_path_listing() {
    local secrets_file="$1" dir="$2" out="$3"
''')
r('''        ls -laR "${dir}" > "${out}" 2>&1 || printf '(listing failed, exit %s)\\n' "$?" >> "${out}"
''','''        logbundle_capture "${secrets_file}" "${out}" ls -laR "${dir}"
''')
r('''logbundle_named_volume_listing() {
    local install_dir="$1" env_file="$2" base_name="$3" subpath="$4" out="$5"
''','''logbundle_named_volume_listing() {
    local secrets_file="$1" install_dir="$2" env_file="$3" base_name="$4" subpath="$5" out="$6"
''')
r('logbundle_named_volume_listing "${install_dir}"','logbundle_named_volume_listing "${secrets_file}" "${install_dir}"',2)
r('logbundle_host_path_listing "${','logbundle_host_path_listing "${secrets_file}" "${',2)
r('''perform_stack_update_flow() {
    local install_dir="$1" ''','''perform_stack_update_flow() {
    local install_dir="$1" env_file ''')
open('d.sh','w').write(s)
