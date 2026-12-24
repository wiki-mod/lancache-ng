s=open('n14.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:200]); s=s.replace(a,b)
def cut(a,z):  # Block von a bis vor z herausnehmen
    global s
    assert s.count(a)==1,(s.count(a),a[:90]); i=s.index(a); j=s.index(z,i); t=s[i:j]; s=s[:i]+s[j:]; return t
r('SETTINGS_ADDED=()\n','''SETTINGS_ADDED=()
# What: name and primary once the registration was sent
# Why: a failed run then says what the primary may list
# From: Issue #1683
SECONDARY_ENTRY=""
''')
r('''settings_exit() {
''','''settings_exit() {
    # What: names the entry the primary may hold by now
    # Why: the primary has no way to take it back from here
    # From: Issue #1683
    [[ "$1" = 0 || -z "${SECONDARY_ENTRY}" ]] \\
        || print_warn "The primary may already list this secondary (${SECONDARY_ENTRY}). Run the same command again to replace the entry, or remove it in the Admin UI of the primary: DNS, Secondary DNS."
''')
r('''--rotate offers the values stored in the secondary's .env; only the token
is asked again. A primary on another channel than the chosen
one stops the run before any file is written.
''','''--rotate offers the values stored in the secondary's .env, and without a
terminal it uses them; only the token is needed again. Other values in that
.env stay. A primary on another channel than the chosen one stops the run
before this host changes.
''')
r('''  --token <token>    Secondary registration token from the primary server
  --name''','''  --token <token>    Secondary registration token from the primary server.
                     Other users of this host can read it in the process
                     list; without a terminal better set it in the
                     environment as LANCACHE_SECONDARY_TOKEN
  --name''')
kit=cut('    pdns_api_key=$(json_value .pdns_api_key "${response}")','    # What: IP_HTTP is the primary\'s own IP_HTTP, not asked\n').rstrip('\n').replace('${response}','$1').replace('    local secondary_zones\n','').replace('    local local_reverse\n','')
r('''    require_lan_ip "${ip_http}" "IP_HTTP of the primary"
''','')
i=s.index('cmd_secondary() {'); i=s.rindex('\n\n',0,i)+2
s=s[:i]+'''# What: the values of kit $1 into cmd_secondary's variables
# Why: preview and answer are read and checked by one code
# From: Issue #1683
read_secondary_kit() {
'''+kit+'''
    require_lan_ip "${ip_http}" "IP_HTTP of the primary"
}

'''+s[i:]
r('''    local response_tag_kind primary_channel primary_tag_hint

    while''','''    local response_tag_kind primary_channel primary_tag_hint https_kept="" move_ran=0
    local secondary_zones local_reverse

    while''')
r('''    # What: the name first; inside a secondary it is the dir
''','''    # What: the token from the environment, then unset
    # Why: argv shows it to every user; no child needs it
    # From: Issue #1683
    [[ -n "${token}" ]] || token="${LANCACHE_SECONDARY_TOKEN:-}"
    unset LANCACHE_SECONDARY_TOKEN

    # What: the name first; inside a secondary it is the dir
''')
req='''    ensure_stack_requirements_installed
    assert_secondary_host_free "${found}"
    # What: git for the channel clone, as on the primary
    # Why: the secondary runs from its channel's checkout
    # From: Issue #1683
    install_missing_tools git
'''
r('''    # What: host check, requirements, then the check again
''','''    # What: host check, then what asking the primary needs
''')
r(req,'''    install_missing_tools curl jq ip
''')
r('''    elif [[ -z "${primary}" ]]; then
        primary="${stored_primary}"
    fi
''','''    else
        # What: stored values hold without a terminal too
        # Why: a rotate must not move the IP or drop HTTPS
        # From: Issue #1683
        primary="${primary:-${stored_primary}}"
        listen_ip="${listen_ip:-${stored_listen}}"
        https_kept="${listen_ip_https:-${stored_listen_https}}"
    fi
''')
r('"--token=${token}"\n','"--token (or LANCACHE_SECONDARY_TOKEN)=${token}"\n')
img=cut('    # What: image values come from the preview answer\n','    lancache_image_registry=$(shell_or_env_value')
chan=cut('    # What: the chosen channel, checked against the primary\n','    # What: a set tag wins, else the primary\'s fixed tag\n')
r('''    bad_response="Unrecognized response from primary server at ${primary}."
''','')
r('''    # What: the kit, read before any question about HTTPS
    # Why: the primary knows its HTTPS IP; nothing changes
    # From: Issue #1683 | PR #2020
    local kit
    secondary_register_post kit "${primary}" "${token}" "${name}" "" true
    ip_https=$(json_value .primary_https "${kit}") || die "Unrecognized response from primary server at ${primary}."
    if [[ -z "${ip_https}" ]]; then
''','''    ip_https=$(json_value .primary_https "${kit}") || die "${bad_response}"
    if [[ -z "${ip_https}" ]]; then
        [[ -z "${https_kept}" ]] || print_warn "The primary has no HTTPS any more; the second DNS IP ${https_kept} is not used."
''')
r('''    elif [[ -n "${listen_ip_https}" ]]; then
        require_lan_ip''','''    elif listen_ip_https="${listen_ip_https:-${https_kept}}"; [[ -n "${listen_ip_https}" ]]; then
        require_lan_ip''')
r('''    # What: the channel's code runs from here, as on install
    # Why: compose, SOT and this script come from one ref
    # From: Issue #1683 | PR #2017
    local -a again=(secondary --primary "${primary}" --token "${token}" --name "${name}")
''','''    # What: the primary answers before this host changes
    # Why: a wrong token costs no restart and no new code
    # From: Issue #1683
    local kit
    secondary_register_post kit "${primary}" "${token}" "${name}" "" true
    bad_response="Unrecognized response from primary server at ${primary}."
'''+img+'''    # What: every field of the kit, checked on the preview
    # Why: later only write, pull and start may fail
    # From: Issue #1683
    read_secondary_kit "${kit}"
'''+chan+req+'''    # What: the channel's code runs from here, as on install
    # Why: compose, SOT and this script come from one ref
    # From: Issue #1683 | PR #2017
    local -a again=(secondary --primary "${primary}" --name "${name}")
''')
r('''    install_repo_follow_channel "${LANCACHE_IMAGE_CHANNEL}" "${again[@]}"
    SCRIPT_DIR''','''    # What: the token goes to that setup.sh by environment
    # Why: argv shows it to every user of the host
    # From: Issue #1683
    export LANCACHE_SECONDARY_TOKEN="${token}"
    install_repo_follow_channel "${LANCACHE_IMAGE_CHANNEL}" "${again[@]}"
    unset LANCACHE_SECONDARY_TOKEN
    SCRIPT_DIR''')
pre=cut('    # What: IP_HTTP is the primary\'s own IP_HTTP, not asked\n','    # What: no own https IP leaves LISTEN_IP_HTTPS empty\n')
a=pre.index('    # What: the upstream DNS keys survive'); b=pre.index('    # What: own snmp community'); pre=pre[:a]+pre[b:]
r('''    print_step "Registering secondary"

''',pre+'''    if [[ -n "${move_from}" ]] && old_secondary_ran "${move_from}"; then
        move_ran=1
    fi
    print_step "Registering secondary"

    # What: lock and pause first, then the primary's entry
    # Why: a busy lock must not leave an entry behind
    # From: Issue #1683
    begin_stack_change secondary settings_exit
    SECONDARY_ENTRY="${name} at ${primary}"
''')
r('''run setup.sh secondary again."
    # What: no own https''','''run setup.sh secondary again."
    read_secondary_kit "${response}"
    # What: no own https''')
r('${upstream_rows}LANCACHE_IMAGE_REGISTRY=','LANCACHE_IMAGE_REGISTRY=')
r('''LANCACHE_IMAGE_TAG=${lancache_image_tag}"
    begin_stack_change secondary settings_exit
''','''LANCACHE_IMAGE_TAG=${lancache_image_tag}"
    # What: every other line of the old .env stays as it is
    # Why: rotate renews keys; it drops no operator value
    # From: Issue #1683
    local kept_key kept_keys kept_raw kept_file
    local -a kept_files=()
    if [[ -n "${existing_env_file}" ]]; then
        # What: .env.local of an old dir first; it wins
        # Why: that dir is left behind; prod copies the file
        # From: Issue #1683
        [[ "${found}" = */"${PROD_STACK_REL}" || ! -f "${existing_env_file}.local" ]] \\
            || kept_files+=("${existing_env_file}.local")
        kept_files+=("${existing_env_file}")
    fi
    for kept_file in "${kept_files[@]}"; do
        kept_keys=$(env_file_keys "${kept_file}") || exit $?
        while IFS= read -r kept_key; do
            [[ -n "${kept_key}" && $'\\n'"${env_text}" != *$'\\n'"${kept_key}="* ]] || continue
            kept_raw=$(env_raw_assignments "${kept_key}" "${kept_file}" last only) || exit $?
            env_text+=$'\\n'"${kept_key}=${kept_raw}"
        done <<< "${kept_keys}"
    done
''')
act=cut('    cname=$(prod_env_default CONTAINER_NAME_DNS) || return $?\n    rows=','# What: removes settings of secondary $1 from channel dirs\n')
r('''# What: removes settings of secondary $1 from channel dirs
''','''    rows=$(container_compose_dirs "label=com.docker.compose.project.working_dir=${dir}") || return $?
    while IFS='|' read -r id _; do
        [[ -n "${id}" ]] || continue
        info=$(docker inspect --format '{{.State.Running}} {{.Name}}' "${id}") || return $?
        name="${info#* /}"
        # What: <name>-old ran before, <name>-off did not
        # Why: the way back starts only what ran, reruns too
        # From: Issue #1683
        case "${action}:${info}" in
            stop:*-old|stop:*-off) ;;
            stop:true*)
                docker stop "${id}" >/dev/null || return $?
                docker rename "${id}" "${name}-old" || return $?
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
''')
r('local action="$1" dir="$2" cname rows id info policy','local action="$1" dir="$2" rows id info name')
r('''        [[ "${action}" = start ]] || return 0
''','''        [[ "${action}" = start && "${move_ran}" = 1 ]] || return 0
''')
r('''# What: stop, start or rm of the containers of an old dir
''','''# What: true when old dir $1 ran, or a killed run stopped it
# Why: only what ran is started again on the way back
# From: Issue #1683
old_secondary_ran() {
    local label="label=com.docker.compose.project.working_dir=$1" rows
    rows=$(container_compose_dirs "${label}" status=running) || exit $?
    [[ -n "${rows}" ]] || rows=$(container_compose_dirs "${label}" 'name=-old$') || exit $?
    [[ -n "${rows}" ]]
}

# What: stop, start or rm of the containers of an old dir
''')
r('''    die "The new secondary: ${why}. The old one in ${old} runs again; nothing else was changed."
''','''    [[ "${move_ran}" = 1 ]] \\
        || die "The new secondary: ${why}. The old one in ${old} is back and stopped, as before this run."
    die "The new secondary: ${why}. The old one in ${old} runs again; nothing else was changed."
''')
open('j34.sh','w',newline='').write(s)
