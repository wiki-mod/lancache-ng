s=open('j34.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:160]); s=s.replace(a,b)
# A1
r('''    cmd_compose "${stack_dir}" up -d --remove-orphans || exit $?
}''','''    cmd_compose "${stack_dir}" up -d --remove-orphans || exit $?
    return "${rc}"
}''')
# A2
r('''# What: exit handler of an update up to its new start
''','''# What: exit handler of resumed code until it took over
# Why: the timer is off by the old code; nobody else says so
# From: Issue #1683
resumed_update_stopped() {
    local exit_code="$1"
    [[ "${exit_code}" != 0 ]] || exit_code=1
    keep_convergence_paused
    print_error "The update stopped right after the change to the new code (exit ${exit_code}).${CONVERGENCE_HINT}"
    return "${exit_code}"
}

# What: exit handler of an update up to its new start
''')
r('''    update)
        cmd_update''','''    update)
        [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]] || on_exit resumed_update_stopped
        cmd_update''')
# A3
r('''SETTINGS_ADDED=()
# What: name and primary once''','''SETTINGS_ADDED=()
# What: env file and old rows of a key change under way
# Why: a run that stops in between puts them back
# From: Issue #1683
ENV_CHANGE_FILE="" ENV_CHANGE_ROWS=""
# What: name and primary once''')
r('''# What: gives the pause up; its end is named in the hint
''','''# What: exit handler: an unfinished key change goes back
# Why: the next tick would apply values nobody checked
# From: Issue #1683
env_change_exit() {
    if [[ -n "${ENV_CHANGE_FILE}" ]]; then
        if ! ( with_env_lock "${ENV_CHANGE_FILE}" _env_keys_set_locked "${ENV_CHANGE_FILE}" "${ENV_CHANGE_ROWS}" ); then
            keep_convergence_paused
            print_error "The change did not finish, and the previous values could not be put back into ${ENV_CHANGE_FILE}.${CONVERGENCE_HINT}"
            return "$1"
        fi
        print_warn "The change did not finish; ${ENV_CHANGE_FILE} has the previous values again."
    fi
    resume_convergence_at_exit "$1" || exit $?
}

# What: gives the pause up; its end is named in the hint
''')
r('''    begin_stack_change "${setup_command}"
    install_health_gate_tools
''','''    begin_stack_change "${setup_command}" env_change_exit
    install_health_gate_tools
''')
r('''    printf -v pairs '%s\\n' "$@"
    with_env_lock "${env_file}" _env''','''    printf -v pairs '%s\\n' "$@"
    ENV_CHANGE_ROWS="${_change_snapshot_ref}" ENV_CHANGE_FILE="${env_file}"
    with_env_lock "${env_file}" _env''')
r('''        "${_change_snapshot_ref}" || rc=$?
    case''','''        "${_change_snapshot_ref}" || rc=$?
    ENV_CHANGE_FILE=""
    case''')
# A4
r('''        state=$(service_container_state "${svc}") || exit $?
        [[ "${state}" != healthy''','''        state=$(service_container_state "${svc}") || state=starting
        [[ "${state}" != healthy''')
r('proxy_container_id=$(service_container_id "${proxy_svc}") || exit $?','proxy_container_id=$(service_container_id "${proxy_svc}") || return 1')
for p in ('proxy_svc}" tcp','dns_svc}" udp'): r('"${'+p+' "${port}") || exit $?','"${'+p+' "${port}") || return 1')
r('''        stack_services_into stack_svcs "${_UPDATE_STACK_DIR}" "${_UPDATE_ENV_FILE}" \\
            || die "Failed to list the services in ${_UPDATE_STACK_DIR} (exit $?)."
    fi

    if ! list_has''','''        stack_services_into stack_svcs "${_UPDATE_STACK_DIR}" "${_UPDATE_ENV_FILE}" || {
            print_error "Failed to list the services in ${_UPDATE_STACK_DIR} (exit $?)."
            return 1
        }
    fi

    if ! list_has''')
# A5
r('''    local env_file tracked
    env_file=$(stack_settings_dir''','''    local env_file
    env_file=$(stack_settings_dir''')
r('''    if [[ -f "${env_file}.local" && -e "${1%/"${PROD_STACK_REL}"}/.git" ]]; then
        tracked=$(git -C "$1" ls-files -- .env) \\
            || die "Failed to read the git index of $1 (exit $?)."
        [[ -z "${tracked}" ]] || env_file="${env_file}.local"
    fi
''','''    if [[ -f "${env_file}.local" ]] && git_tracks_env "$1"; then
        env_file="${env_file}.local"
    fi
''')
i=s.index('runtime_env_file_for_install_dir() {'); i=s.rindex('\n\n',0,i)+2
s=s[:i]+'''# What: true when git tracks the .env of stack dir $1
# Why: v0.3 kept .env as template; a write blocks git
# From: Issue #1683
git_tracks_env() {
    local tracked
    [[ -e "${1%/"${PROD_STACK_REL}"}/.git" ]] || return 1
    tracked=$(git -C "$1" ls-files -- .env) \\
        || die "Failed to read the git index of $1 (exit $?)."
    [[ -n "${tracked}" ]]
}

# What: the archived settings $1/.env fit a tracked $2/.env
# Why: restore must not overwrite the template git tracks
# From: Issue #1683
keep_tracked_env() {
    [[ -f "$1/.env" ]] && git_tracks_env "$2" || return 0
    if [[ ! -e "$1/.env.local" ]]; then
        mv -- "$1/.env" "$1/.env.local" || die "Failed to rename the unpacked .env (exit $?); nothing was restored."
        print_warn "Git tracks $2/.env; the settings of the backup go to $2/.env.local."
    elif git -C "$2" show HEAD:./.env | yes_no_or_die "the unpacked .env" cmp -s -- - "$1/.env"; then
        rm -f -- "$1/.env" || die "Failed to remove the unpacked .env (exit $?); nothing was restored."
    else
        die "Git tracks $2/.env, and the backup has its own .env and .env.local. Run setup.sh update $2 first, then restore. Nothing was restored."
    fi
}

'''+s[i:]
r('''    guard_restore_shared_project_volumes "${install_dir}" "${archived_here}" "${archived_project}"
''','''    guard_restore_shared_project_volumes "${install_dir}" "${archived_here}" "${archived_project}"
    keep_tracked_env "${root}/${rel_install}" "${install_dir}"
''')
r('''            [[ ! -f "${install_dir}/.env" ]] \\
                || with_env_lock "${install_dir}/.env" replace_literal_in_file "${install_dir}/.env" "${archived_install}" "${install_dir}" || exit $?
''','''            restored_env=$(runtime_env_file_for_install_dir "${install_dir}") || exit $?
            [[ "${restored_env%/*}" = "${install_dir}" ]] || restored_env="${install_dir}/.env"
            [[ ! -f "${restored_env}" ]] \\
                || with_env_lock "${restored_env}" replace_literal_in_file "${restored_env}" "${archived_install}" "${install_dir}" || exit $?
''')
r('''            if [[ -f "${install_dir}/.env.local" ]] \\
''','''            if [[ -f "${install_dir}/.env.local" && "${restored_env}" != *.local ]] \\
''')
# A6
r('''    wait_for_docker_daemon "Docker does not answer after the restart; the old file is ${file}.bak"
''','''    local old_file="there was no ${file} before"
    [[ "${had_file}" = 0 ]] || old_file="the old file is ${file}.bak"
    wait_for_docker_daemon "Docker does not answer after the restart; ${old_file}"
''')
r('''    ref="${ref##* }"
    [[ -z "${found}" ]]''','''    ref=""
    [[ -z "${found}" ]]''')
# A7
r('''    # What: no terminal stops setup.sh with a clear error
    # Why: a failed tty read must not take the default
    # From: Issue #1683 | PR #1858
    terminal_available \\
        || die "setup.sh needs a terminal to ask '${prompt}'; run it in an interactive shell (for SSH: ssh -t)."
''','''    require_terminal "${prompt}"
''')
i=s.index('\nask() {'); i=s.rindex('\n\n',0,i)+2
s=s[:i]+'''# What: no terminal for question $1 stops with an error
# Why: a failed tty read must not take the default
# From: Issue #1683 | PR #1858
require_terminal() {
    terminal_available \\
        || die "setup.sh needs a terminal to ask '$1'; run it in an interactive shell (for SSH: ssh -t)."
}

'''+s[i:]
r('''if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
    print_step "Checking prerequisites"
''','''if [[ "${WIZARD_INTROSPECT_MODE}" != "1" ]]; then
    # What: an install without a terminal ends right here
    # Why: it always asks; the host must not change before
    # From: Issue #1683
    require_terminal "Server IP (HTTP mode)"
    print_step "Checking prerequisites"
''')
# BF-032
i=s.index('append_env_line_locked() {'); i=s.rindex('\n\n',0,i)+2
s=s[:i]+'''# What: file $1, then the text $2
# Why: an append goes through the one atomic writer
# From: Issue #1683
file_with_text() {
    [[ ! -e "$1" ]] || cat -- "$1" || return $?
    printf '%s' "$2"
}

'''+s[i:]
r('''    printf '%s%s=%s\\n' "${lead}" "${key}" "${value}" >> "${env_file}" \\
        || die "Failed to append ${key} to ${env_file}."
''','''    write_file_atomically "${env_file}" -- file_with_text "${env_file}" "${lead}${key}=${value}"$'\\n' \\
        || die "Failed to append ${key} to ${env_file} (exit $?)."
''')
# J-08
i=s.index('lancache_ref_file_download() {'); j=s.index('\n}\n',i)+3
s=s[:j]+'''
# What: runs the setup.sh that LANCACHE_SETUP_GIT_REF names
# Why: without local files script and SOT need one ref
# From: Issue #1683
run_setup_of_ref() {
    local ref text
    [[ ! -f "${SCRIPT_DIR}/${LANCACHE_SOT}" ]] || return 0
    ref=$(resolve_setup_bootstrap_ref) || exit $?
    [[ -n "${ref}" && "${LANCACHE_SETUP_REF_RUNS:-}" != "${ref}" ]] || return 0
    text=$(lancache_ref_file_download setup.sh "${ref}") || exit $?
    [[ "${text}" = '#!'*bash* ]] || die "setup.sh of ${ref} is no bash script. Nothing was changed."
    print_step "Running setup.sh of ${ref}" >&2
    export LANCACHE_SETUP_REF_RUNS="${ref}"
    # What: the unread rest of a piped setup.sh is dropped
    # Why: a program it starts must not read it as input
    # From: Issue #1683
    [[ $- != *s* ]] || exec < /dev/null || exit $?
    exec bash <(printf '%s\\n' "${text}") "$@"
}
'''+s[j:]
r('''[[ "${help_asked}" = 1 ]] || require_root_for_command "${setup_command}"
load_script_dir_sot
''','''[[ "${help_asked}" = 1 ]] || require_root_for_command "${setup_command}"
[[ "${usage_asked}" = 1 ]] || run_setup_of_ref "$@"
load_script_dir_sot
''')
open('a21.sh','w',newline='').write(s)
