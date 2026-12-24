s=open('d.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
# H1 H2
r('''    die_if_env_local_sets "${key}" "${env_file}"
    if (( count > 0 )); then''','''    # What: an automatic write goes on when .env.local wins
    # Why: .env must be right once the operator deletes it
    # From: Issue #1683
    ! env_raw_assignments "${key}" "${env_file}.local" exists only \\
        || print_warn "${env_file}.local sets ${key}, which wins over the value setup.sh writes to ${env_file}." >&2
    if (( count > 0 )); then''')
r('''# What: dies when <file>.local sets key $1 (and $3 differs)
''','''# What: dies when <file>.local sets key $1, unless to $3
''')
r('''    local key="$1" env_file="$2"
    env_raw_assignments "${key}" "${env_file}.local" exists only || return 0
    (( $# < 3 )) || ! env_key_is_stored "${key}" "${env_file}" "$3" || return 0
''','''    local key="$1" env_file="$2" value
    env_raw_assignments "${key}" "${env_file}.local" exists only || return 0
    if (( $# > 2 )); then
        value=$(get_env_var "${key}" "${env_file}") || exit $?
        [[ "${value}" != "$3" ]] || return 0
    fi
''')
r('''    [[ "${value}" != "${current}" ]] || return 0
    set_env_key "${key}" "${value}" "${env_file}" || exit $?
''','''    [[ "${value}" != "${current}" ]] || return 0
    # What: no new secret behind one that .env.local sets
    # Why: the placeholder there would stay in force
    # From: Issue #1683
    die_if_env_local_sets "${key}" "${env_file}"
    set_env_key "${key}" "${value}" "${env_file}" || exit $?
''')
r('''        || die "The Admin UI password is longer than 127 characters; choose a shorter one."
''','''        || die "The Admin UI password is longer than 127 characters; choose a shorter one."
    # What: no new hash behind one that .env.local sets
    # Why: the shown password would not be the valid one
    # From: Issue #1683
    die_if_env_local_sets UI_AUTH_PASSWORD_HASH "${env_file}"
''')
# H3
r('''    rename_lone_env_local "${stack_dir}"
    new_env=$(runtime_env_file_for_install_dir "${stack_dir}") || exit $?
    old_env="${old_dir}/.env"
''','''    # What: an .env.local of the old dir stops the move
    # Why: only .env moves; its values would get lost
    # From: Issue #1683
    [[ ! -e "${old_dir}/.env.local" ]] \\
        || die "${old_dir}/.env.local overrides settings, and the move to ${stack_dir} takes only .env. Put its values into ${old_dir}/.env, delete it, then rerun setup.sh update. Nothing was changed."
    rename_lone_env_local "${stack_dir}"
    new_env=$(runtime_env_file_for_install_dir "${stack_dir}") || exit $?
    old_env="${old_dir}/.env"
''')
# H4
r('''in variable name \\"${src}\\""''','''in a variable name"''')
r('''            print_warn "${env_file} is withheld from the bundle: compose cannot read it (${_ENV_P_ERROR})." >&2
            continue
''','''            print_warn "${env_file} is withheld from the bundle: compose cannot read it (${_ENV_P_ERROR})." >&2
            # What: its secrets are still collected line by line
            # Why: container logs in the bundle may hold them
            # From: Issue #1683
            while IFS= read -r line || [[ -n "${line}" ]]; do
                key="${line%%[=:]*}"
                [[ "${key}" != "${line}" ]] && env_key_is_secret "${key}" || continue
                value="${line:${#key}+1}"
                value="${value#"${value%%[![:space:]]*}"}"
                value="${value%"${value##*[![:space:]]}"}"
                forms+=("${value}" "${value%% \\#*}")
                value="${value#[\\"\\']}"
                forms+=("${value%%[\\"\\']*}")
            done < "${env_file}"
            continue
''')
r('''    local key env_file value keys i _ENV_P_FILE_ONLY=1
''','''    local key env_file value keys i line _ENV_P_FILE_ONLY=1
''')
# H5
r('''    # What: from here on the ordered start rolls back itself
    # Why: one rollback per failure
    # From: Issue #1683 | PR #2017
    on_exit resume_convergence_at_exit
    turn_current_when_ready
''','''    turn_current_when_ready
''')
r('''        || die "Only the Admin UI is in this compose configuration; nothing was started."
''','''        || die "Only the Admin UI is in this compose configuration; nothing was started."
    # What: from here on the ordered start rolls back itself
    # Why: one rollback per failure, none is left out before
    # From: Issue #1683 | PR #2017
    [[ "${EXIT_HANDLER}" != rollback_unstarted_update ]] || on_exit resume_convergence_at_exit
''')
# H6
r('''    trap - EXIT
    [[ -z "${EXIT_HANDLER}" ]]''','''    trap - EXIT
    # What: a signal from here on only sets the exit code
    # Why: the handler ends first, then the work files go
    # From: Issue #1683
    trap 'rc=129' HUP
    trap 'rc=130' INT
    trap 'rc=143' TERM
    [[ -z "${EXIT_HANDLER}" ]]''')
# H7
r('''            stop:*-old|stop:*-off) ;;
            stop:true*)
                docker stop "${id}" >/dev/null || return $?
                docker rename "${id}" "${name}-old" || return $?
                ;;
''','''            stop:*-off) ;;
            stop:*-old) docker stop "${id}" >/dev/null || return $? ;;
            stop:true*)
                # What: the name is set before the stop
                # Why: an abort between must still show it ran
                # From: Issue #1683
                docker rename "${id}" "${name}-old" || return $?
                docker stop "${id}" >/dev/null || return $?
                ;;
''')
# H8
r('''    print_command_help "${setup_command}" && exit 0
''','''    command_help=$(print_command_help "${setup_command}") || exit $?
    if [[ -n "${command_help}" ]]; then
        printf '%s\\n' "${command_help}" || exit $?
        exit 0
    fi
''')
i=s.index('print_command_help() {'); j=s.index('\n}\n',i); b=s[i:j]; assert b.endswith('''        *)
            return 1
            ;;
    esac'''),b[-80:]
s=s[:i]+b[:-len('''        *)
            return 1
            ;;
    esac''')]+'''        *) ;;
    esac'''+s[j:]
# H9
i=s.index('daily_run_delay() {'); j=s.index('\n}\n',i)
s=s[:i]+'''daily_run_delay() {
    local file last now next today day
    file=$(daily_run_file) || exit $?
    [[ -e "${file}" ]] || daily_run_mark
    last=$(stat -c %Y -- "${file}") || die "Failed to read ${file} (exit $?)."
    now=$(date +%s) || exit $?
    today=$(date -d "@${now}" +%Y%m%d) || die "Cannot compute the date (exit $?)."
    day=$(date -d "@${last}" +%Y%m%d) || die "Cannot compute the date of ${file} (exit $?)."
    if (( day < today )); then
        printf '0\\n'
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
    printf '%s\\n' "$(( next - now ))"'''+s[j:]
# H10
r('''    local arg
    # What: a bare "up" goes through stack_up
    # Why: a service the operator names is started as asked
    # From: Issue #1683
    if [[ "${1:-}" = "up" ]]; then
        for arg in "${@:2}"; do
            [[ "${arg}" = -* ]] || { stack_compose "${install_dir}" "${env_file}" "$@"; return; }
        done
        shift
        hold_operation_lock_for_start || exit $?
        stack_up "${install_dir}" "${env_file}" "$@"
        return
''','''    local -a up_args=()
    # What: a bare "up" goes through stack_up
    # Why: a service the operator names is started as asked
    # From: Issue #1683
    if [[ "${1:-}" = "up" ]]; then
        shift
        while [[ $# -gt 0 ]]; do
            case "$1" in
                # What: the up options with a value get it by "="
                # Why: "--timeout 30" would name a service "30"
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
        hold_operation_lock_for_start || exit $?
        stack_up "${install_dir}" "${env_file}" "${up_args[@]}"
        return
''')
# H11
r('''    if [[ -n "${!2}" ]]; then
        choose_bind_ip "$2" "$3" "$4" "nothing was changed."
''','''    if [[ -n "${!2}" ]]; then
        # What: equal IPs stop before the second question
        # Why: its answer would move the binds of both
        # From: Issue #1683
        require_separate_lan_ips "${!1}" "${!2}"
        choose_bind_ip "$2" "$3" "$4" "nothing was changed."
''')
# H12
r('''            print_error "The run did not finish, and the previous settings could not be put back. Copy by hand: ${SETTINGS_COPY:-(none)} to ${SETTINGS_FILE}${SETTINGS_OVERRIDE_COPY:+, ${SETTINGS_OVERRIDE_COPY} to ${SETTINGS_FILE}.local}.${CONVERGENCE_HINT}"
''','''            # What: names only the copies that are still there
            # Why: one of the two may be back in its place
            # From: Issue #1683
            [[ ! -f "${SETTINGS_COPY}" ]] || by_hand="${SETTINGS_COPY} to ${SETTINGS_FILE}"
            [[ ! -f "${SETTINGS_OVERRIDE_COPY}" ]] \\
                || by_hand+="${by_hand:+, }${SETTINGS_OVERRIDE_COPY} to ${SETTINGS_FILE}.local"
            print_error "The run did not finish, and the previous settings could not be put back.${by_hand:+ Copy by hand: ${by_hand}.}${CONVERGENCE_HINT}"
''')
r('settings_exit() {\n','settings_exit() {\n    local by_hand=""\n')
r('''    elif git -C "$2" show HEAD:./.env | yes_no_or_die "the unpacked .env" cmp -s -- - "$1/.env"; then
        rm -f''','''        return
    fi
    work_path template
    git -C "$2" show HEAD:./.env > "${template}" || die "Failed to read $2/.env from git (exit $?); nothing was restored."
    if yes_no_or_die "the unpacked .env" cmp -s -- "${template}" "$1/.env"; then
        rm -f''')
r('''    [[ -f "$1/.env" ]] && git_tracks_env "$2" || return 0
    if [[ ! -e''','''    local template
    [[ -f "$1/.env" ]] && git_tracks_env "$2" || return 0
    if [[ ! -e''')
r('''    local stack_dir="$1" manager
    manager=$(host_service_manager) || exit $?
''','''    local stack_dir="$1" manager setup_sh
    manager=$(host_service_manager) || exit $?
    setup_sh=$(unit_setup_sh "${stack_dir}") || exit $?
''')
r('after a reboot with: ${SCRIPT_DIR}/setup.sh compose ${stack_dir} up -d"','after a reboot with: ${setup_sh} compose ${stack_dir} up -d"')
# H13
i=s.index('# What: "<branch> (<channel>)" of each channel, with "or"'); j=s.index('\n}\n\n',i)+4; s=s[:i]+s[j:]
r('volume dir copy f\n','volume copy f\n')
r('''    DNS_LOCAL_REVERSE_ZONES=0
    confirm_flag''','''    confirm_flag''')
r('''    [[ "${WIZARD_INTROSPECT_MODE}" = 1 ]] || hold_operation_lock secondary || exit $?
''','''    hold_operation_lock secondary || exit $?
''')
r('# What: true for the answer all or domains, any case\n','# What: true for the answer all or domains\n')
r('# What: writes the four lancache systemd units\n','# What: writes the lancache systemd units\n')
open('d.sh','w',newline='').write(s)
s=open('d.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('    local response cmd ddns_tsig_key','    local response ddns_tsig_key')
r('''# What: prints one subcommand's usage; returns 1 if none
# Why: the dispatcher then reports the unknown command
''','''# What: prints one subcommand's usage; nothing if it has none
# Why: the dispatcher tells the two apart, never by a failure
''')
i=s.index('\nexport_update_resume_state() {'); j=s.index('\n}\n',i); print(s[i:j])
i=s.index('\n# What: a kept'  ) if '\n# What: a kept' in s else 0
open('d.sh','w',newline='').write(s)
s=open('d.sh',newline='').read()
a='''    export LANCACHE_UPDATE_RESUMED=1 LANCACHE_UPDATE_REPO="${repo}" LANCACHE_UPDATE_BRANCH="${branch}" \\
'''
assert s.count(a)==1
s=s.replace(a,'''    # What: SERVICE_WAS_ACTIVE is for an older setup.sh only
    # Why: v0.4.0 stops when its caller does not hand it on
    # From: Issue #1683
'''+a)
open('d.sh','w',newline='').write(s)
s=open('d.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('''                [[ "${key}" != "${line}" ]] && env_key_is_secret "${key}" || continue
''','''                [[ "${key}" != "${line}" ]] || continue
                env_key_is_secret "${key}" || continue
''')
r('''            done < "${env_file}"
            continue
''','''            done < "${env_file}" || die "Failed to read ${env_file} (exit $?); no log bundle was written."
            continue
''')
open('d.sh','w',newline='').write(s)
s=open('d.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('''exit_frame() {
    local rc=$?
''','''exit_frame() {
    local rc=$? signal_rc=""
''')
for a in (129,130,143): r(f"    trap 'rc={a}' ",f"    trap 'signal_rc={a}' ")
r('''    remove_work_paths
    exit "${rc}"
''','''    remove_work_paths
    exit "${signal_rc:-${rc}}"
''')
open('d.sh','w',newline='').write(s)
s=open('d.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('# What: names only the copies that are still there','# What: names only the copies still there')
r("# What: prints one subcommand's usage; nothing if it has none","# What: prints one subcommand's usage; nothing if none")
r('# Why: the dispatcher tells the two apart, never by a failure','# Why: the dispatcher must not take a failure for none')
r('# What: the up options with a value get it by "="','# What: up options take their value by "="')
r('# Why: "--timeout 30" would name a service "30"','# Why: "30" in "--timeout 30" is no service')
r('# What: its secrets are still collected line by line','# What: its secrets are collected by line')
r('# Why: container logs in the bundle may hold them','# Why: container logs may hold them')
r('# Why: an abort between must still show it ran','# Why: a rerun must see that it ran')
open('d.sh','w',newline='').write(s)
