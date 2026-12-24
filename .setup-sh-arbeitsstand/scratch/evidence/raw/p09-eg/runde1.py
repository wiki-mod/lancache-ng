s=open('n3.sh').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
def vor(fn,neu):  # neue Funktion vor den Kommentar der Funktion fn
    global s
    i=s.index('\n'+fn+'() ')+1
    j=s.rindex('\n\n',0,i)+2
    s=s[:j]+neu.strip('\n')+'\n\n'+s[j:]
# 1 Sperr-Deskriptor
vor('try_operation_lock','''
# What: true while this run or its caller holds the lock
# Why: an exec or a nested setup.sh inherits the open fd
# From: Issue #1683
holds_operation_lock() {
    local fd="${LANCACHE_OPERATION_LOCK_FD:-}"
    [[ "${fd}" =~ ^[0-9]+$ && "/dev/fd/${fd}" -ef "${OPERATION_LOCK_FILE}" ]]
}
''')
r('''    fd="${LANCACHE_OPERATION_LOCK_FD:-}"
    if [[ "${fd}" =~ ^[0-9]+$ && "/dev/fd/${fd}" -ef "${OPERATION_LOCK_FILE}" ]]; then
        flock -n "${fd}" && return 0
    else
        require_root "${what}"
''','''    if holds_operation_lock; then
        flock -n "${LANCACHE_OPERATION_LOCK_FD}" && return 0
    else
''')
r('''    local fd="${LANCACHE_OPERATION_LOCK_FD:-}" note rc=0
    if [[ ! "${fd}" =~ ^[0-9]+$ || ! "/dev/fd/${fd}" -ef "${OPERATION_LOCK_FILE}" ]]; then
''','''    local note rc=0
    if ! holds_operation_lock; then
''')
r('''    local fd="${LANCACHE_OPERATION_LOCK_FD:-}"
    if [[ "${fd}" =~ ^[0-9]+$ ]]; then
        env''','''    if holds_operation_lock; then
        local fd="${LANCACHE_OPERATION_LOCK_FD}"
        env''')
# 2/3 Buildx-Pakete
r('''        buildx_package=$(apt_buildx_package) || die "Cannot look up the Buildx apt package (exit $?)."
        [[ -n''','''        [[ -n''')
blk='''    # What: a Buildx-only install takes the index's package
    # Why: Docker itself is already on the host
    # From: Issue #1683
    if [[ "${part}" = buildx ]]; then
        [[ -n "${buildx_package}" ]] \\
            || die "The apt index has no Buildx package (${APT_BUILDX_PACKAGES[*]}). Add Docker's apt repository or install Docker Buildx manually, then rerun setup.sh."
        apt_install "${buildx_package}" || die "Failed to install ${buildx_package} (exit $?)."
        return 0
    fi
'''
r(blk+'    resolve_apt_compose_package compose_package "${what}"\n','    [[ "${part}" = buildx ]] || resolve_apt_compose_package compose_package "${what}"\n')
r('''    buildx_package=$(apt_buildx_package) || die "Cannot look up the Buildx apt package (exit $?)."
''','''    buildx_package=$(apt_buildx_package) || die "Cannot look up the Buildx apt package (exit $?)."
'''+blk)
r('''    local -a rpm_packages=() pacman_packages=("${PACMAN_DOCKER''','''    local -a buildx=() rpm_packages=() pacman_packages=("${PACMAN_DOCKER''')
r('''    local rpm_list="${DOCKER_RPM_PACKAGES[*]}"
''','''    local rpm_list="${DOCKER_RPM_PACKAGES[*]}"
    manager=$(host_package_manager) || exit $?
''')
r('''        rpm_packages=("${DOCKER_BUILDX_PLUGIN}") pacman_packages=("${PACMAN_BUILDX}") apk_packages=("${APK_BUILDX}")
        apt_list="one of ${APT_BUILDX_PACKAGES[*]}" rpm_list="${DOCKER_BUILDX_PLUGIN}"
    fi
    manager=$(host_package_manager) || exit $?
''','''        docker_buildx_packages_into buildx "${manager}"
        rpm_packages=("${buildx[@]}") pacman_packages=("${buildx[@]}") apk_packages=("${buildx[@]}")
        apt_list="one of ${buildx[*]}" rpm_list="${buildx[*]}"
    fi
''')
i=s.index("# What: this host's Buildx package names, as one text"); j=s.index('# What:',i+10); s=s[:i]+s[j:]
vor('install_docker_parts','''
# What: $1 = the Buildx packages of package manager $2
# Why: the install and its hint name the same packages
# From: Issue #1683
docker_buildx_packages_into() {
    local -n _bp_ref="$1"
    case "$2" in
        apt-get) _bp_ref=("${APT_BUILDX_PACKAGES[@]}") ;;
        dnf|yum) _bp_ref=("${DOCKER_BUILDX_PLUGIN}") ;;
        pacman) _bp_ref=("${PACMAN_BUILDX}") ;;
        apk) _bp_ref=("${APK_BUILDX}") ;;
        *) _bp_ref=() ;;
    esac
}
''')
r('''    local purpose="$1" out packages rc=0
''','''    local purpose="$1" out manager rc=0
    local -a packages=()
''')
r('''    packages=$(docker_buildx_packages) || exit $?
''','''    manager=$(host_package_manager) || exit $?
    docker_buildx_packages_into packages "${manager}"
''')
r('Install ${packages:-Docker Buildx}, then rerun setup.sh."','Install Docker Buildx${packages[*]:+ (one of these packages: ${packages[*]})}, then rerun setup.sh."')
# 4 anderer Kanalzweig
r('''# What: true if $1 is the branch of a channel
# Why: one owner of the question; an update moves only these
''','''# What: true if $1 is the branch of a channel, but not $2
# Why: one owner of the question; an update moves only these
''')
r('''    local branches
    branches=$(lancache_channel_branches)''','''    local branches
    [[ "$1" != "${2:-}" ]] || return 1
    branches=$(lancache_channel_branches)''')
r('    [[ "${ref}" != "$1" ]] && is_channel_branch "$1"\n','    is_channel_branch "$1" "${ref}"\n')
r('    if [[ "${ref}" != "${branch}" ]] && is_channel_branch "${ref}"; then','    if is_channel_branch "${ref}" "${branch}"; then')
r('    if [[ -n "${branch}" && "${branch}" != "${wanted}" ]] && is_channel_branch "${branch}"; then','    if is_channel_branch "${branch}" "${wanted}"; then')
# 6 Tags an HEAD
vor('derive_release_archive_image_tag','''
# What: the tags at HEAD of checkout $1
# Why: the release tag and the local source ask the same
# From: Issue #1683 | PR #2017
checkout_head_tags() {
    git -C "$1" tag --points-at HEAD || die "Failed to list the tags at HEAD of $1 (exit $?)."
}
''')
r('''        if ! tags=$(git -C "${SCRIPT_DIR}" tag --points-at HEAD); then
            printf 'Failed to list the tags at HEAD of %s.\\n' "${SCRIPT_DIR}" >&2
            return 2
        fi
''','''        tags=$(checkout_head_tags "${SCRIPT_DIR}") || return 2
''')
r('''        names=$(git -C "${SCRIPT_DIR}" tag --points-at HEAD) \\
            || die "Failed to list the tags at HEAD of ${SCRIPT_DIR} (exit $?)."
''','''        names=$(checkout_head_tags "${SCRIPT_DIR}") || exit $?
''')
# 8 Pin-Zeilen
vor('pin_channel_stack','''
# What: the image pins of LANCACHE_CHANNEL_PINS, no head
# Why: channel_pins_head writes line one; this skips it
# From: Issue #1683 | PR #2020
channel_pin_rows() {
    printf '%s\\n' "${LANCACHE_CHANNEL_PINS#*$'\\n'}"
}
''')
r('''    rows="${LANCACHE_CHANNEL_PINS#*$'\\n'}"
''','''    rows=$(channel_pin_rows) || exit $?
''',2)
r('''            pinned="${LANCACHE_CHANNEL_PINS#*$'\\n'}"
''','''            pinned=$(channel_pin_rows) || exit $?
''')
# 9 Hilfe
r('''if [[ "${setup_command}" =~ ^(|help|--help|-h)$ ]]; then
    [[ -f "${SCRIPT_DIR}/${LANCACHE_SOT}" ]] || { print_usage "LANCACHE_STATE_DIR in ${LANCACHE_SOT}" || exit $?; exit 0; }
    load_script_dir_sot
    ensure_default_install_dir
    print_usage || exit $?
    exit 0
fi
[[ "${help_asked}" = 1 ]] || require_root_for_command "${setup_command}"
''','''usage_asked=0
[[ ! "${setup_command}" =~ ^(|help|--help|-h)$ ]] || usage_asked=1
if [[ "${usage_asked}" = 1 && ! -f "${SCRIPT_DIR}/${LANCACHE_SOT}" ]]; then
    print_usage "LANCACHE_STATE_DIR in ${LANCACHE_SOT}" || exit $?
    exit 0
fi
[[ "${help_asked}" = 1 ]] || require_root_for_command "${setup_command}"
''')
r('''ensure_default_install_dir
# What: a command without help text runs''','''ensure_default_install_dir
if [[ "${usage_asked}" = 1 ]]; then
    print_usage || exit $?
    exit 0
fi
# What: a command without help text runs''')
# 11 aktiver Stackordner
vor('is_channel_root_dir','''
# What: the stack dir of the active channel
# Why: units name it, so a channel switch needs no rewrite
# From: Issue #1683 | PR #2017
channel_active_stack() {
    local link
    link=$(channel_active_link) || exit $?
    printf '%s/%s\\n' "${link}" "${PROD_STACK_REL}"
}
''')
r('joined repo_root link_dir\n','joined repo_root unit_dir\n')
r('''        link_dir=$(channel_active_link) || exit $?
        write_lancache_host_services "${link_dir}/${PROD_STACK_REL}"
''','''        unit_dir=$(channel_active_stack) || exit $?
        write_lancache_host_services "${unit_dir}"
''')
r('    dir="$(channel_active_link)/${PROD_STACK_REL}" || exit $?\n','    dir=$(channel_active_stack) || exit $?\n')
r('            unit_dir="$(channel_active_link)/${PROD_STACK_REL}" || exit $?\n','            unit_dir=$(channel_active_stack) || exit $?\n')
# 13 physischer Pfad
vor('deploy_prod_repo_root','''
# What: the real path of dir $1, links resolved
# Why: BusyBox lacks realpath -m before the requirements
# From: Issue #1683 | PR #2017
physical_dir() {
    { cd -- "$1" && pwd -P; } || die "Cannot resolve the directory $1 (exit $?)."
}
''')
r('real=$(cd -- "${install_dir}" && pwd -P) || die "Cannot resolve the directory ${install_dir} (exit $?)."','real=$(physical_dir "${install_dir}") || exit $?')
r('own=$(cd -- "$1" && pwd -P) || die "Cannot resolve the directory $1 (exit $?)."','own=$(physical_dir "$1") || exit $?')
r('dir=$(cd -- "${dir}" && pwd -P) || die "Cannot resolve the directory ${dir} (exit $?)."','dir=$(physical_dir "${dir}") || exit $?',2)
r('move_from=$(cd -- "${found}" && pwd -P) || die "Cannot resolve the directory ${found} (exit $?)."','move_from=$(physical_dir "${found}") || exit $?')
# 14 LAN-Adressen
i=s.index('\nrequire_free_binds() {'); j=s.index('\n}\n',i)+3
s=s[:j]+'''
# What: $1 = the binds a stack holds now, one per line
# Why: its running containers may keep these ports
# From: Issue #1683 | PR #2017
own_binds_into() {
    local -n _ob_ref="$1"
    local -a _ob_rows=()
    shift
    stack_binds_into _ob_rows "$@" || exit $?
    printf -v _ob_ref '%s\\n' "${_ob_rows[@]}"
}

# What: free ports for the LAN IPs $1 (http) and $2 (https)
# Why: install and update-ip check binds $3 the same way
# From: Issue #1683 | PR #2017
choose_lan_binds() {
    local -n _lb_binds="$3"
    choose_bind_ip "$1" "$3" "$4" "nothing was changed."
    if [[ -n "${!2}" ]]; then
        choose_bind_ip "$2" "$3" "$4" "nothing was changed."
        require_separate_lan_ips "${!1}" "${!2}"
    fi
    require_free_binds "$4" "${_lb_binds[@]}"
}
'''+s[j:]
r('''        stack_binds_into binds "${install_dir}" "${deploy_env}" || exit $?
        printf -v own_binds '%s\\n' "${binds[@]}"
''','''        own_binds_into own_binds "${install_dir}" "${deploy_env}"
''')
r('''    choose_bind_ip new_ip_http binds "${own_binds}" "nothing was changed."
    if [[ "${https_on}" = 1 ]]; then
        choose_bind_ip new_ip_https binds "${own_binds}" "nothing was changed."
        require_separate_lan_ips "${new_ip_http}" "${new_ip_https}"
    fi
    require_free_binds "${own_binds}" "${binds[@]}"
''','''    choose_lan_binds new_ip_http new_ip_https binds "${own_binds}"
''')
r('''        stack_binds_into stack_binds "${INSTALL_DIR}" "${ENV_FILE}" || exit $?
        printf -v own_binds '%s\\n' "${stack_binds[@]}"
''','''        own_binds_into own_binds "${INSTALL_DIR}" "${ENV_FILE}"
''')
r('''    choose_bind_ip IP_HTTP stack_binds "${own_binds}" "nothing was changed."
    if [[ "${HTTPS_ENABLED}" = 1 ]]; then
        choose_bind_ip IP_HTTPS stack_binds "${own_binds}" "nothing was changed."
        require_separate_lan_ips "${IP_HTTP}" "${IP_HTTPS}"
    fi
    require_free_binds "${own_binds}" "${stack_binds[@]}"
''','''    choose_lan_binds IP_HTTP IP_HTTPS stack_binds "${own_binds}"
''')
r('''        stack_binds_into binds "${install_dir}" "${existing_env_file}" \\
            "DNS_REPLICATION_ROLE=${bind_role}" "DNS_SECONDARY_NAME=${name}" "IP_HTTP=${stored_listen}" || exit $?
        printf -v own_binds '%s\\n' "${binds[@]}"
''','''        own_binds_into own_binds "${install_dir}" "${existing_env_file}" \\
            "DNS_REPLICATION_ROLE=${bind_role}" "DNS_SECONDARY_NAME=${name}" "IP_HTTP=${stored_listen}"
''')
# 16 .env-Schlüssel schon gleich
vor('die_if_env_local_sets','''
# What: true if file $2 sets key $1 once, to raw value $3
# Why: then a write would change nothing
# From: Issue #1683
env_key_is_stored() {
    env_key_statements "$1" "$2" only
    (( ${#_ENV_S_RAW[@]} == 1 )) && [[ "${_ENV_S_RAW[0]}" = "$3" ]]
}
''')
r('''    if (( $# > 2 )); then
        env_key_statements "${key}" "${env_file}" only
        (( ${#_ENV_S_RAW[@]} != 1 )) || [[ "${_ENV_S_RAW[0]}" != "$3" ]] || return 0
    fi
''','''    (( $# < 3 )) || ! env_key_is_stored "${key}" "${env_file}" "$3" || return 0
''')
r('''    env_key_statements "${key}" "${env_file}" only
    count=${#_ENV_S_RAW[@]}
    (( count != 1 )) || [[ "${_ENV_S_RAW[0]}" != "${assignment_value}" ]] || return 0
''','''    ! env_key_is_stored "${key}" "${env_file}" "${assignment_value}" || return 0
    count=${#_ENV_S_RAW[@]}
''')
# 17 Funktion im anderen setup.sh
vor('stack_compose','''
# What: true if setup.sh $1 defines function $2
# Why: other code may be older; its own way is then taken
# From: Issue #1683 | PR #2020
setup_sh_defines() {
    grep -q "^$2()" "$1"
}
''')
r('''grep -q '^cmd_compose()' "${STACK_SETUP_SH}"''','''setup_sh_defines "${STACK_SETUP_SH}" cmd_compose''')
r('''grep -q '^turn_current_when_ready()' "${dir}/setup.sh"''','''setup_sh_defines "${dir}/setup.sh" turn_current_when_ready''')
r('''grep -q '^cmd_prepare_update()' "${new}/setup.sh"''','''setup_sh_defines "${new}/setup.sh" cmd_prepare_update''')
# 18 Einstellungsdateien
i=s.index('\nCHANNEL_STACK_FILES=('); j=s.index('\n',i+1)+1
s=s[:j]+'''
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
'''+s[j:]
r('''    for copy in "${CHANNEL_STACK_FILES[@]}"; do
        [[ "${copy}" != .env || "${env_file}" = "${settings}/.env" ]] || continue
''','''    settings_files_into files "${settings}" "${env_file}"
    for copy in "${files[@]}"; do
''')
r('''    local cache_dir keys key dir sub bundle copy settings legacy_dir
''','''    local cache_dir keys key dir sub bundle copy settings legacy_dir
    local -a files=()
''')
r('''    local from="$1" to="$2" f
    for f in "${CHANNEL_STACK_FILES[@]}"; do
        # What: a .env that is a template stays behind
        # Why: beside it, .env.local would win forever
        # From: Issue #1683 | PR #2020
        [[ "${f}" != .env || "${_UPDATE_ENV_FILE}" = "${from}/.env" ]] || continue
''','''    local from="$1" to="$2" f
    local -a files=()
    # What: a .env that is a template stays behind
    # Why: beside it, .env.local would win forever
    # From: Issue #1683 | PR #2020
    settings_files_into files "${from}" "${_UPDATE_ENV_FILE}"
    for f in "${files[@]}"; do
''')
# 23/24
r('        command_available "${unpacker}" || install_missing_tools "${unpacker}"\n','        install_missing_tools "${unpacker}"\n')
r('|| "${existing_path}" != /* ]] || continue',']] || ! is_absolute_path "${existing_path}" || continue')
# B1
r('''[[ -z "${ui_url}" ]] || ui_url="http://${ui_url%%$'\\n'*}:${ui_port}"
''','''if [[ -n "${ui_url}" ]]; then
    ui_url=$(host_port "${ui_url%%$'\\n'*}" "${ui_port}") || exit $?
    ui_url="http://${ui_url}"
fi
''')
# B2
i=s.index('\nbind_address_form() {'); j=s.index('\n}\n',i)+3
s=s[:j]+'''
# What: true if plain bound address $1 covers IP $2
# Why: one owner; 0.0.0.0 holds the port of every IP
# From: Issue #1683 | PR #2020
bind_covers_ip() {
    [[ "$1" = "$2" || "$1" = 0.0.0.0 ]]
}
'''+s[j:]
r('''if [[ "${ip}" = 0.0.0.0 || "${form}" = 0.0.0.0 || "${form}" = "${ip}" ]]; then''','''if [[ "${ip}" = 0.0.0.0 ]] || bind_covers_ip "${form}" "${ip}"; then''')
r('''[[ "${form}" != "${ip}" && "${form}" != 0.0.0.0 ]] || return 0''','''! bind_covers_ip "${form}" "${ip}" || return 0''')
# B4
r('unset LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX LANCACHE_IMAGE_CHANNEL LANCACHE_IMAGE_TAG LANCACHE_CHANNEL_PINS','unset "${STACK_COMPOSE_UNSET_NAMES[@]}" LANCACHE_CHANNEL_PINS')
# B5
r('refs="$2" vars var line want current\n','refs="$2" vars var line want\n')
r('''        current=$(<"${env_file}") || die "Failed to read ${env_file} (exit $?)."
        want=""''','''        want=""''')
r('''        elif [[ $'\\n'"${current}"$'\\n' != *$'\\n'"${var}=${want}"$'\\n'* ]]; then
''','''        else
''')
# B6
vor('bool_word','''
# What: Y or N as the word a prompt text shows
# Why: one wording for every default a text names
# From: Issue #1683
yn_word() {
    if [[ "$1" = Y ]]; then printf 'enabled\\n'; else printf 'disabled\\n'; fi
}
''')
r('''    value=$(prod_env_default "$1") || exit $?
    value=$(bool_word "$1" "${value}") || exit $?
    if [[''','''    value=$(sot_flag "$1") || exit $?
    if [[''')
vor('yn_default','''
# What: the SOT default of yes/no key $1 as 1 or 0
# Why: prompts and .env lines compare the same form
# From: Issue #1683
sot_flag() {
    local value
    value=$(prod_env_default "$1") || exit $?
    bool_word "$1" "${value}"
}
''')
r('''install_reverse_zones=$(prod_env_default DNS_LOCAL_REVERSE_ZONES) || exit $?
install_reverse_zones=$(bool_word DNS_LOCAL_REVERSE_ZONES "${install_reverse_zones}") || exit $?
''','''install_reverse_zones=$(sot_flag DNS_LOCAL_REVERSE_ZONES) || exit $?
''')
r('''default_ntp=$(prod_env_default NTP_ENABLED) || exit $?
default_ntp=$(bool_word NTP_ENABLED "${default_ntp}") || exit $?
''','''default_ntp=$(sot_flag NTP_ENABLED) || exit $?
''')
for v in ('auto_update_word','ntp_default_word'):
    y={'auto_update_word':'auto_update_yn','ntp_default_word':'ntp_yn'}[v]
    r(v+'=$([[ "${'+y+'}" = "Y" ]] && echo enabled || echo disabled) || exit $?',v+'=$(yn_word "${'+y+'}") || exit $?')
r('own_binds="" keep_ip_http="" stack_binds=()','own_binds="" keep_ip_http=""')
open('n5.sh','w').write(s)
