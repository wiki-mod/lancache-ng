import re
s=open('m10.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:120]); s=s.replace(a,b)
# A: checks read the effective value, writes the file
r('ip_http=$(get_env_var IP_HTTP "${env_file}" last only)','ip_http=$(get_env_var IP_HTTP "${env_file}")')
r('https_on=$(get_env_var HTTPS_ENABLED "${env_file}" last only)','https_on=$(get_env_var HTTPS_ENABLED "${env_file}")')
r('ip_https=$(get_env_var IP_HTTPS "${env_file}" last only)','ip_https=$(get_env_var IP_HTTPS "${env_file}")')
r('proxy_security_mode=$(get_env_var PROXY_SECURITY_MODE "${env_file}" last only)','proxy_security_mode=$(get_env_var PROXY_SECURITY_MODE "${env_file}")')
r('proxy_allowed_client_cidrs=$(get_env_var PROXY_ALLOWED_CLIENT_CIDRS "${env_file}" last only)','proxy_allowed_client_cidrs=$(get_env_var PROXY_ALLOWED_CLIENT_CIDRS "${env_file}")')
for k in ('UI_AUTH_USER','UI_AUTH_PASSWORD','UI_AUTH_PASSWORD_HASH'):
    r('$(get_env_var %s "${env_file}" last only)'%k,'$(get_env_var %s "${env_file}")'%k)
keys='''DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY UPSTREAM_DHCP_IP DHCP_RELAY_LOCAL_ADDR DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI'''.split()
a=s.index('    dhcp_subnet_start=$(get_env_var DHCP_SUBNET_START "${env_file}" last only)')
b=s.index('    case "${dhcp_mode}" in\n        dnsmasq-proxy)',a)
s=s[:a]+'''    # What: the checks read what compose reads
    # Why: .env.local may hold the mode or an address
    # From: Issue #1683 | PR #2020
    effective_dhcp_mode=$(get_env_var DHCP_MODE "${env_file}") || exit $?
    dhcp_mode="${effective_dhcp_mode:-${dhcp_mode}}"
'''+''.join('    %s=$(get_env_var %s "${env_file}") || exit $?\n'%(k.lower(),k) for k in keys)+'\n'+s[b:]
a=s.index('            is_valid_ipv4 "${dhcp_subnet_start}" || dhcp_subnet_start=""\n')
b=s.index('            ;;\n',a)
s=s[:a]+'''            # What: only here a value that is no IPv4 goes
            # Why: this mode does not use these keys
            # From: Issue #1683 | PR #1912
            unused_ip_keys=(DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY UPSTREAM_DHCP_IP)
'''+s[b:]
a=s.index('    set_env_key_unless_default DHCP_SUBNET_START "${dhcp_subnet_start}"')
last='    set_env_key_unless_default DHCP_PROXY_PXE_BOOT_FILENAME_UEFI "${dhcp_proxy_pxe_boot_filename_uefi}" "" "${env_file}" || exit $?\n'
b=s.index(last,a)+len(last)
s=s[:a]+'''    # What: each key keeps one line with its own value
    # Why: a key set in .env.local stays as it is in .env
    # From: Issue #1683 | PR #2020
    for dhcp_key in %s \\
        %s \\
        %s \\
        %s; do
        ! env_raw_assignments "${dhcp_key}" "${env_file}.local" exists only || continue
        dhcp_value=$(get_env_var "${dhcp_key}" "${env_file}" last only) || exit $?
        ! list_has "${dhcp_key}" "${unused_ip_keys[@]}" || is_valid_ipv4 "${dhcp_value}" || dhcp_value=""
        set_env_key_unless_default "${dhcp_key}" "${dhcp_value}" "" "${env_file}" || exit $?
    done
'''%(' '.join(keys[:4]),' '.join(keys[4:8]),' '.join(keys[8:11]),' '.join(keys[11:]))+s[b:]
# B: restore, settings outside the stack dir
r('stale_target settings\n    # What: a backup with own settings','stale_target settings dir="$2" from="$1" recorded="$3"\n    # What: a backup with own settings')
r('''are now in ${stale_target}."
    fi
    for f in''','''are now in ${stale_target}."
    elif [[ "${settings}" != "${install_dir}" ]]; then
        # What: settings outside the stack dir on both sides
        # Why: the archive holds them under the state root
        # From: Issue #1683 | PR #2017
        dir="${settings}"
        from=$(stack_settings_dir "${archived_install_root}") || exit $?
        recorded="${from#"${archived_install_root%"${archived_install}"}"}"
    fi
    for f in''')
a=s.index('restore_move_unarchived_files_aside() {'); b=s.index('\n}\n',a); f=s[a:b]
h=f.index('    for f in'); g=f[h:]
g=g.replace('${install_dir}/${f}','${dir}/${f}').replace('${archived_install_root}/${f}','${from}/${f}').replace('${archived_install}/${f}','${recorded}/${f}')
s=s[:a]+f[:h]+g+s[b:]
# C/D: settings copy survives a failed way back
r('''        if ! put_settings_back; then
            keep_convergence_paused
''','''        if ! put_settings_back; then
            keep_convergence_paused
            # What: a copy among the work files gets a new name
            # Why: the exit frame would delete the last copy
            # From: Issue #1683 | PR #2017
            if [[ -f "${SETTINGS_COPY}" ]] && list_has "${SETTINGS_COPY}" "${WORK_PATHS[@]}"; then
                ! mv -- "${SETTINGS_COPY}" "${SETTINGS_COPY}.kept" || SETTINGS_COPY+=".kept"
            fi
''')
r('''    put_settings_back \\
        || die "The new secondary: ${why}; its settings ${env_file} could not be put back (exit $?)."
''','''    if ! put_settings_back; then
        # What: the exit handler tries again and says how
        # Why: it keeps the copy and the convergence pause
        # From: Issue #1683 | PR #2017
        SETTINGS_COMPLETE=0
        die "The new secondary: ${why}; its settings ${env_file} could not be put back, and the old one in ${old} was not started."
    fi
''')
# E: lock before the first host change
r('then run setup.sh ${what} again; nothing was changed."\n        (( told ))','then run setup.sh ${what} again; the stack was not changed."\n        (( told ))')
r('''    local host_ref=""
    host_ref=$(detect_lan_ip)''','''    local host_ref=""
    [[ "${WIZARD_INTROSPECT_MODE}" = 1 ]] || hold_operation_lock secondary
    host_ref=$(detect_lan_ip)''')
r('''[[ "${HTTPS_ENABLED}" != 1 ]] || HOST_IPS+=("${IP_HTTPS}")
''','''[[ "${HTTPS_ENABLED}" != 1 ]] || HOST_IPS+=("${IP_HTTPS}")
[[ "${WIZARD_INTROSPECT_MODE}" = 1 ]] || hold_operation_lock install
''')
# update-ip
chk='''        # What: every key is checked before the first write
        # Why: a .env.local value would make the change void
        # From: Issue #1683
        validate_env_value "${pair%%=*}" "${pair#*=}"
        die_if_env_local_sets "${pair%%=*}" "${env_file}" "${pair#*=}"
    done
'''
r('        keys+=("${pair%%=*}")\n'+chk,'        keys+=("${pair%%=*}")\n    done\n    require_env_changes_apply "${env_file}" "$@"\n')
i=s.index('apply_env_change_gated() {'); i=s.rindex('\n\n',0,i)+2
s=s[:i]+'''# What: dies unless each KEY=value of $2.. takes effect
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

'''+s[i:]
blk='''    # What: a new IP not on this host is offered for add
    # Why: compose binds it; a missing one fails the start
    # From: Issue #1683 | PR #2017
    host_ips=("${new_ip_http}")
    [[ "${https_on}" != 1 ]] || host_ips+=("${new_ip_https}")
    ensure_host_ipv4 "${current_ip_http}" "${host_ips[@]}"

'''
r(blk,'')
t='''            changes+=("DHCP_DNS_SECONDARY=${new_ip_https}")
        fi
    fi
'''
r(t,t+'''    # What: refusals come before the host gets a new IP
    # Why: they say that nothing was changed
    # From: Issue #1683 | PR #2017
    require_env_changes_apply "${deploy_env}" "${changes[@]}"
    hold_operation_lock "${setup_command}"
'''+blk.rstrip('\n')+'\n')
# F,G,I,J,K
r('        install_missing_tools curl\n    fi\n    command_available curl','        install_missing_tools curl >&2\n    fi\n    command_available curl')
r('validate_env_value "${key:-${ref}}" "${!ref-}"','validate_env_value "${key:-${ref%_LINE}}" "${!ref-}"')
r('''the Compose v2 plugin, and on''','''the Compose v2 and Buildx plugins, and on''')
r('''"y" (or --yes) changes anything. It removes the saved password hash and
restarts the ui container.''','''"y" (or --yes) changes anything. It removes the saved password (hash or
plain text) and restarts the ui container.''')
r('''set a new user name and password under General, Sign-in. If .env.local sets
the password hash or ALLOW_INSECURE_UI, it stops''','''set a new user name and password under General, Sign-in. If .env.local sets
the password, its hash or ALLOW_INSECURE_UI, it stops''')
r('Host services installed; they are enabled after a healthy start"','Host services installed; they are enabled after a healthy start, or at the end if you do not start now"')
# H: daily mark after the delay
m='''        # What: marks the daily run before its random delay
        # Why: like systemd: no repeat after a restart
        # From: Issue #1683 | PR #2017
        [[ "${job}" != auto-update ]] || daily_run_mark
'''
r(m,'')
r('''        [[ "${OPENRC_LOOP_STOP}" = 0 ]] || break
        rc=0
''','''        [[ "${OPENRC_LOOP_STOP}" = 0 ]] || break
        # What: marks the daily run right before it starts
        # Why: a stop during the delay must not skip the day
        # From: Issue #1683 | PR #2017
        [[ "${job}" != auto-update ]] || daily_run_mark
        rc=0
''')
# L
r('''    if ! env_raw_assignments LANCACHE_STATE_DIR "${new_env}" exists only; then''','''    if ! env_raw_assignments LANCACHE_STATE_DIR "${new_env}" exists; then''')
# M
r('''                if ! compose_stack_start "${install_dir}" 1; then''','''                # a subshell: an exit in it must not skip the resume
                if ! ( compose_stack_start "${install_dir}" 1 ); then''')
r('''                # What: the restart must become healthy
                # Why: success only with a healthy stack
                # From: Issue #1683 | PR #2017
                # a subshell: an exit in it must not skip the resume
''','''                # What: the restart must become healthy
                # Why: ( ) keeps its exit from skipping the resume
                # From: Issue #1683 | PR #2017
''')
# N
r('''    normalized=$(printf '%s' "${value}" | tr '[:upper:]-' '[:lower:]_') || return $?
''','''    normalized="${value,,}"
    normalized="${normalized//-/_}"
''')
# O
a=s.index('append_env_line() {'); a=s.rindex('\n\n',0,a)+2; b=s.index('}\n\n',a)+3; print(s[a:b]); s=s[:a]+s[b:]
a=s.index('rewrite_env_key() {'); a=s.rindex('\n\n',0,a)+2; b=s.index('}\n\n',a)+3; print(s[a:b]); s=s[:a]+s[b:]
r('    rewrite_env_key "${env_file}" "${key}" "" remove','    with_env_lock "${env_file}" rewrite_env_key_locked "${env_file}" "${key}" "" remove')
# P
r('''        bind="${ip} ${bind#* }"
        [[ "${own}"''','''        bind="${ip:-${bind% *}} ${bind#* }"
        [[ "${own}"''')
r('# What: $1 = the binds $4.. moved to IP $2, less own ones $3','# What: $1 = binds $4.. on IP $2 (empty: own), less $3')
r('''    local own=$'\\n'"$1"$'\\n' bind held twice
''','''    local own="$1" held twice
''')
r('''    for bind in "$@"; do
        [[ "${own}" == *$'\\n'"${bind}"$'\\n'* ]] || foreign+=("${bind}")
    done
    port_holders_into''','''    foreign_binds_into foreign "" "${own}" "$@"
    port_holders_into''')
# Q
r('''    local name="${2:-IP_HTTP}" rc
    rc=$(is_valid_ipv4 "$1"; printf '%s' "$?") || exit $?
    [[ "${rc}" = 0 ]] || die "${name} is not a valid IPv4 address: $1"
''','''    is_valid_ipv4 "$1" || die "${2:-IP_HTTP} is not a valid IPv4 address: $1"
''')
r('''    placeholder=$(secret_value_is_placeholder "${hash}"; printf '%s' "$?") || exit $?
    [[ -n "${user}" && "${placeholder}" = 0 ]] || return 0
''','''    [[ -n "${user}" ]] && secret_value_is_placeholder "${hash}" || return 0
''')
r('''        rc=$(list_has "${ip}" "${assigned}" || is_loopback_ip "${ip}"; printf '%s' "$?") || exit $?
        if [[ "${rc}" = 0 ]]; then
''','''        if list_has "${ip}" "${assigned}" || is_loopback_ip "${ip}"; then
''')
# stumme Meldung
r('''    [[ -n "${rows}" ]] || exit 1
    # What: a service that stays''','''    [[ -n "${rows}" ]] || die "The compose config of ${dir} publishes no port."
    # What: a service that stays''')
r('die "Cannot read the port binds of the stack in $1 (see above)."','die "No service that $1 starts publishes a port; check SERVICES_STOPPED and the compose override."')
# R: the tested commit is the one that is checked out
r('local repo_dir="$1" ref="$2" channel="${3:-}" commit\n\n    require_clean_repo','local repo_dir="$1" ref="$2" channel="${3:-}" commit="${4:-}"\n\n    require_clean_repo')
r('''    commit=$(channel_ref_commit "${repo_dir}" "${ref}") || exit $?
    [[ -z "${channel}" ]]''','''    [[ -n "${commit}" ]] || commit=$(channel_ref_commit "${repo_dir}" "${ref}") || exit $?
    [[ -z "${channel}" ]]''')
r('''    commit=$(channel_ref_commit "${repo_dir}" "${target}") || exit $?
    # What: a dir an aborted''','''    commit=$(channel_ref_commit "${repo_dir}" "${target}") || exit $?
    _UPDATE_TESTED_COMMIT="${commit}"
    # What: a dir an aborted''')
r('    sync_repo_to_code_ref "${repo_dir}" "${target}"\n','    sync_repo_to_code_ref "${repo_dir}" "${target}" "" "${_UPDATE_TESTED_COMMIT}"\n')
r('''# What: tries the new code beside the running one
''','''# What: the commit prepare_code_move has tried
# Why: a push during the backup must not slip in untested
# From: Issue #1683 | PR #2017
_UPDATE_TESTED_COMMIT=""

# What: tries the new code beside the running one
''')
open('m11.sh','w',newline='').write(s)
