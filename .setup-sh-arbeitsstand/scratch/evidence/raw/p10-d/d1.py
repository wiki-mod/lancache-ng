import re
s=open('bc.sh').read()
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

# ---- 002
r('''# What: the characters env_value_is_safe rejects, as text
# Why: messages name the same set the check uses
# From: Issue #1683 | PR #2017
ENV_UNSAFE_CHARS_TEXT="line break, \\$, \\`, \\", ', \\\\ or #"
''','''# What: the characters no value of a .env may hold
# Why: the check and its messages read this one set
# From: Issue #1683 | PR #2017
readonly ENV_UNSAFE_CHARS="\\$\\`\\"'\\\\#"
readonly ENV_UNSAFE_CHARS_TEXT="a line break or one of ${ENV_UNSAFE_CHARS}"
''')
body('env_value_is_safe','''env_value_is_safe() {
    ! has_line_break "$1" && [[ "$1" != *["${ENV_UNSAFE_CHARS}"]* ]]
}
''')
# ---- 004 S13
before('stack_dir_of_settings','''# What: true if dir $1 holds a settings file
# Why: a lone .env.local is an install, too
# From: Issue #1683
has_settings_file() {
    [[ -f "$1/.env" || -f "$1/.env.local" ]]
}
''')
r('''|| [[ -f "${PROD_COMPOSE%/*}/.env" || -f "${PROD_COMPOSE%/*}/.env.local" ]]; }''','''|| has_settings_file "${PROD_STACK_DIR}"; }''')
r('''        [[ ! -f "${dir}/.env" && ! -f "${dir}/.env.local" ]] \\
            || die''','''        ! has_settings_file "${dir}" \\
            || die''')
# ---- 007
r('''# What: stack files a channel switch carries along
''','''# What: the .env keys of the external DNS setting
# Why: change and way back name the same keys
# From: Issue #1683
readonly -a DNS_UPSTREAM_KEYS=(DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES)
# What: stack files a channel switch carries along
''')
r('''    apply_env_change_gated snapshot "${install_dir}" "${env_file}" "external DNS setting" "" \\
        "DNS_UPSTREAM_SERVERS=${DNS_UPSTREAM_SERVERS}" "DNS_UPSTREAM_ZONES=${DNS_UPSTREAM_ZONES}" \\
        "DNS_UPSTREAM_UNSIGNED_ZONES=${DNS_UPSTREAM_UNSIGNED_ZONES}" \\
        "DNS_LOCAL_REVERSE_ZONES=${DNS_LOCAL_REVERSE_ZONES}"
''','''    for key in "${DNS_UPSTREAM_KEYS[@]}" DNS_LOCAL_REVERSE_ZONES; do
        changes+=("${key}=${!key}")
    done
    apply_env_change_gated snapshot "${install_dir}" "${env_file}" "external DNS setting" "" "${changes[@]}"
''')
r('''    # What: the way back is "no external DNS server"
    # Why: install has no earlier setting to return to
    # From: Issue #1918 | PR #2017
    check_dns_upstream_or_restore "${INSTALL_DIR}" "${ENV_FILE}" \\
        $'DNS_UPSTREAM_SERVERS=\\nDNS_UPSTREAM_ZONES=\\nDNS_UPSTREAM_UNSIGNED_ZONES=' \\
        || upstream_rc=$?
''','''    # What: the way back is "no external DNS server"
    # Why: install has no earlier setting to return to
    # From: Issue #1918 | PR #2017
    printf -v no_upstream '%s=\\n' "${DNS_UPSTREAM_KEYS[@]}"
    check_dns_upstream_or_restore "${INSTALL_DIR}" "${ENV_FILE}" "${no_upstream%$'\\n'}" || upstream_rc=$?
''')
# ---- 008 / U-03
full('lancache_sot_read','''# What: SOT values at path $1, else "subpath<TAB>value"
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
          print (hit ? "" : substr(path, length(at) + 2) "\\t") unq(val) }' <<< "${LANCACHE_SOT_TEXT}" \\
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
    [[ -n "${value}" ]] || die "${LANCACHE_SOT} defines no ${block}.${key} ${kind}."
    printf '%s\\n' "${value}"
}
''')
i=s.index('lancache_release_rows() {\n'); j=s.index("<<< \"${text}\") || die \"Failed to read the release block",i); k=s.index('\n',j)
s=s[:i]+'''lancache_release_rows() {
    local kind="$1" sot="${LANCACHE_SOT}" rows counts n_channel n_release
    rows=$(sot_values_at release) || exit $?
    rows=$(awk -F'\\t' '
        { n = split($1, p, ".") }
        n == 3 && p[1] == "channels" {
            if (!(p[2] in seen)) { seen[p[2]] = 1; print "channel", p[2] }
            if (p[3] == "release_tags" && $2 == "true") print "release", p[2]
            if (p[3] == "ref") print "ref", p[2], $2
            if (p[3] == "source_ref") print "source", p[2], $2
            if (p[3] == "former_names") {
                gsub(/^\\[|\\] *$/, "", $2); m = split($2, list, / *, */)
                for (i = 1; i <= m; i++) if (list[i] != "") print "former", list[i], p[2]
            }
        }
        n == 2 && p[1] == "retired_channels" { print "retired", p[2], $2 }' <<< "${rows}") \\
        || die "Failed to read the release block of ${sot}."'''+s[k:]
# ---- 029
full('prod_state_keys','''# What: first column of the rows of SOT list $1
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
''')
body('managed_secret_env_keys','''managed_secret_env_keys() {
    sot_list_keys managed_secrets
}
''')
# ---- 009
r('''    local name="$1" kind="$2" value chunk managed
    # What: only a key on managed_secret_env_keys is made
    # Why: an unlisted key would ship unredacted in bundles
    # From: Issue #1683 | PR #1858
    managed=$(managed_secret_env_keys) || exit $?
    list_has "${name}" "${managed}" \\
        || die "Secret ${name} is not in managed_secret_env_keys; add it there so log bundles redact it."

''','''    local name="$1" kind="$2" value chunk
''')
r('''    row=$(managed_secret_rows "${owner}" "${key}") || exit $?
''','''    # What: only a key of runtime.managed_secrets is made
    # Why: an unlisted key would ship unredacted in bundles
    # From: Issue #1683 | PR #1858
    row=$(managed_secret_rows "${owner}" "${key}") || exit $?
''')
# ---- 010
body('is_valid_dhcp_mode','''is_valid_dhcp_mode() {
    local modes
    local -a known
    modes=$(prod_env_default DHCP_MODES) || exit $?
    list_items_into known "${modes}"
    list_has "$1" "${known[@]}"
}
''')
r('''ask_checked DHCP_MODE "DHCP mode (off, kea, dnsmasq-proxy, dnsmasq-relay)" "''','''dhcp_modes=$(prod_env_default DHCP_MODES) || exit $?
ask_checked DHCP_MODE "DHCP mode (${dhcp_modes// /, })" "''')
# ---- 012
r('''    local old_dir="$1" old_env="$2" record="$3" json sources src''','''    local old_dir="$1" old_env="$2" record="$3" sources src''')
r('''    json=$(stack_compose "${old_dir}" "${old_env}" config --format json) \\
        || die "Cannot read the compose config of ${old_dir} (exit $?); nothing was changed."
    sources=$(jq -r '.services[].volumes[]? | select(.type == "bind") | .source' <<< "${json}") \\
        || die "Cannot list the bind mounts of ${old_dir} (exit $?); nothing was changed."
''','''    sources=$(compose_config_value "${old_dir}" "${old_env}" \\
        '.services[].volumes[]? | select(.type == "bind") | .source') \\
        || die "Cannot list the bind mounts of ${old_dir} (exit $?); nothing was changed."
''')
# ---- 014
r('''CHANNEL_STACK_FILES=(.env .env.local docker-compose.override.yml docker-compose.override.yaml)
''','''CHANNEL_STACK_FILES=(.env .env.local "${COMPOSE_OVERRIDE_FILES[@]}")
''')
r('''# What: the .env keys of the external DNS setting
''','''# What: names of the operator's compose override file
# Why: the first one found is loaded; a move takes both
# From: Issue #1683
readonly -a COMPOSE_OVERRIDE_FILES=(docker-compose.override.yml docker-compose.override.yaml)
# What: the .env keys of the external DNS setting
''')
r('''    for file in "${dir}"/docker-compose.yml "${settings}"/docker-compose.override.{yml,yaml}; do
''','''    for file in "${dir}/docker-compose.yml" "${COMPOSE_OVERRIDE_FILES[@]/#/${settings}/}"; do
''')
r('''    for override in "${settings}"/docker-compose.override.{yml,yaml}; do
''','''    for override in "${COMPOSE_OVERRIDE_FILES[@]/#/${settings}/}"; do
''')
# ---- 018 / 081 / 145
full('host_unit_command','''# What: the command for action $2 on unit $1, as words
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
    printf '%s\\n' "${words[*]}"
}
''')
r('''    local unit="$1" action="$2" manager name out rc=0 limit
    manager=$(host_service_manager) || exit $?
''','''    local unit="$1" action="$2" manager name out rc=0 limit
    local -a words
    manager=$(host_service_manager) || exit $?
    [[ -n "${manager}" ]] || die "Neither systemd nor OpenRC runs here; cannot ${action} ${unit}."
''')
i=s.index('    case "${manager}" in\n        systemd) out=$("${via[@]}" timeout'); j=s.index('    [[ "${rc}" -ne 124 ]]',i)
s=s[:i]+'''    host_unit_words_into words "${unit}" "${action}"
    name=$(host_unit_name "${unit}") || exit $?
    out=$("${via[@]}" timeout "${limit}" "${words[@]}" 2>&1) || rc=$?
'''+s[j:]
r('''    [[ "${rc}" -ne 124 ]] || die "Could not ${action} ${name:-${unit}} within''','''    [[ "${rc}" -ne 124 ]] || die "Could not ${action} ${name} within''')
r('''die "Failed to ${action} ${name:-${unit}} (exit ${rc}): ${out}"''','''die "Failed to ${action} ${name} (exit ${rc}): ${out}"''')
after('openrc_service_for_unit','''# What: path of the OpenRC init script that stands for $1
# Why: writer, reader and check agree on one place
# From: Issue #1683
openrc_init_file() {
    local name init_dir
    name=$(openrc_service_for_unit "$1") || exit $?
    [[ -n "${name}" ]] || return 0
    init_dir=$(prod_env_default OPENRC_INIT_DIR) || exit $?
    printf '%s/%s\\n' "${init_dir}" "${name}"
}
''')
r('''    local unit="$1" manager name init_dir out rc=0
    manager=$(host_service_manager) || return $?
''','''    local unit="$1" manager init_file out rc=0
    manager=$(host_service_manager) || return $?
''')
r('''            name=$(openrc_service_for_unit "${unit}") || return $?
            [[ -n "${name}" ]] || return 1
            init_dir=$(prod_env_default OPENRC_INIT_DIR) || exit $?
            [[ -x "${init_dir}/${name}" ]]
''','''            init_file=$(openrc_init_file "${unit}") || exit $?
            [[ -n "${init_file}" && -x "${init_file}" ]]
''')
r('''    local init_file init_dir unit_service out rc=0
''','''    local init_file out rc=0
''')
r('''            init_dir=$(prod_env_default OPENRC_INIT_DIR) || exit $?
            unit_service=$(openrc_service_for_unit "${STACK_UNIT}") || exit $?
            init_file="${init_dir}/${unit_service}"
''','''            init_file=$(openrc_init_file "${STACK_UNIT}") || exit $?
''')
r('''    local stack_dir="$1" setup_sh defaults init_dir log_dir stop_seconds
    local name job
''','''    local stack_dir="$1" setup_sh defaults log_dir stop_seconds
    local name job init_file
''')
r('''    init_dir=$(runtime_default_in "${defaults}" OPENRC_INIT_DIR) || exit $?
    log_dir=''','''    log_dir=''')
r('''    cat > "${init_dir}/${OPENRC_STACK_SERVICE}" <<EOF || die "Failed to write ${init_dir}/${OPENRC_STACK_SERVICE}."
''','''    init_file=$(openrc_init_file "${STACK_UNIT}") || exit $?
    write_file_atomically "${init_file}" 0755 <<EOF || die "Failed to write ${init_file}."
''')
r('''    chmod 0755 "${init_dir}/${OPENRC_STACK_SERVICE}" || die "Failed to make ${init_dir}/${OPENRC_STACK_SERVICE} executable (exit $?)."
    # What: one init script per job, named by its constant
''','''    # What: one init script per job, named by its unit
''')
r('''    for job in converge auto-update; do
        name="${OPENRC_CONVERGE_SERVICE}"
        [[ "${job}" = converge ]] || name="${OPENRC_AUTO_UPDATE_SERVICE}"
        cat > "${init_dir}/${name}" <<EOF || die "Failed to write ${init_dir}/${name}."
''','''    for job in "converge ${CONVERGE_TIMER_UNIT}" "auto-update ${AUTO_UPDATE_TIMER_UNIT}"; do
        init_file=$(openrc_init_file "${job#* }") || exit $?
        name="${init_file##*/}" job="${job%% *}"
        write_file_atomically "${init_file}" 0755 <<EOF || die "Failed to write ${init_file}."
''')
r('''EOF
        chmod 0755 "${init_dir}/${name}" || die "Failed to make ${init_dir}/${name} executable (exit $?)."
''','''EOF
''')
s,n=re.subn(r'    cat > "\$\{unit_dir\}/(\$\{\w+\})" <<EOF',r'    write_file_atomically "${unit_dir}/\1" 0644 <<EOF',s); assert n==5,n
r('''CONVERGE_TIMER_UNIT="lancache-converge.timer"
''','''CONVERGE_TIMER_UNIT="lancache-converge.timer"
# What: the units every install enables and starts
# Why: enable, start and the start hint name one list
# From: Issue #1683
STACK_UNITS=("${STACK_UNIT}" "${CONVERGE_TIMER_UNIT}")
''')
body('enable_stack_units','''enable_stack_units() {
    local unit unit_name
    for unit in "${STACK_UNITS[@]}"; do
        host_unit_action "${unit}" enable
        unit_name=$(host_unit_name "${unit}") || exit $?
        print_ok "${unit_name} enabled for boot"
    done
}
''')
r('''    host_unit_action "${STACK_UNIT}" start
    host_unit_action "${CONVERGE_TIMER_UNIT}" start
    # What: the timer''','''    local unit
    for unit in "${STACK_UNITS[@]}"; do
        host_unit_action "${unit}" start
    done
    # What: the timer''')
r('''        [[ "${AUTO_UPDATE_ENABLED}" != 1 ]] || host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" enable
        printf "\\n  Not started. Start later with:\\n"
        stack_start_cmd=$(host_unit_command "${STACK_UNIT}" start) || exit $?
        converge_start_cmd=$(host_unit_command "${CONVERGE_TIMER_UNIT}" start) || exit $?
        printf '    %s\\n' "${stack_start_cmd}" "${converge_start_cmd}"
        if [[ "${AUTO_UPDATE_ENABLED}" = 1 ]]; then
            auto_start_cmd=$(host_unit_command "${AUTO_UPDATE_TIMER_UNIT}" start) || exit $?
            printf '    %s\\n' "${auto_start_cmd}"
        fi
''','''        later_units=("${STACK_UNITS[@]}")
        if [[ "${AUTO_UPDATE_ENABLED}" = 1 ]]; then
            host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" enable
            later_units+=("${AUTO_UPDATE_TIMER_UNIT}")
        fi
        printf "\\n  Not started. Start later with:\\n"
        for later_unit in "${later_units[@]}"; do
            later_command=$(host_unit_command "${later_unit}" start) || exit $?
            printf '    %s\\n' "${later_command}"
        done
''')
# ---- 019 / 115 / 116 / 020
before('install_packages','''# What: refreshes the apt index; $1 says what it stops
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
''')
r('''        apt-get) apt-get update -y && apt_install "${packages[@]}" ;;
        dnf|yum) "${manager}" install -y "${packages[@]}" ;;
''','''        apt-get)
            apt_index_refresh "${packages[*]} not installed."
            apt_install "${packages[@]}"
            ;;
        dnf|yum) rpm_install "${manager}" "${packages[@]}" ;;
''')
r('''    apt-get update -y || die "apt-get update failed (exit $?); Docker's repository was not added."
''','''    apt_index_refresh "Docker's repository was not added."
''')
r('''    apt-get update -y || die "apt-get update failed after adding Docker's repository (exit $?)."
''','''    apt_index_refresh "Docker's repository was just added."
''')
r('''    apt-get update -y || die "apt-get update failed (exit $?); ${what} was not installed."
''','''    apt_index_refresh "${what} was not installed."
''')
r('''        dnf install -y dnf-plugins-core || die "Failed to install dnf-plugins-core (exit $?)."
''','''        rpm_install dnf dnf-plugins-core
''')
r('''        dnf install -y "${packages[@]}" || die "Failed to install ${packages[*]} (exit $?)."
    else
        yum install -y yum-utils || die "Failed to install yum-utils (exit $?)."
''','''    else
        rpm_install yum yum-utils
''')
r('''        yum install -y "${packages[@]}" || die "Failed to install ${packages[*]} (exit $?)."
    fi
''','''    fi
    rpm_install "${manager}" "${packages[@]}"
''')
full('apt_compose_package','''# What: the first apt package that passes check $1
# Why: each list is in order of preference; none is empty
# From: Issue #1683
first_apt_package() {
    local check="$1" package
    shift
    for package in "$@"; do
        "${check}" "${package}" || continue
        printf '%s\\n' "${package}"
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
    version=$(apt_package_candidate_version "$1") \\
        || die "Cannot read the apt candidate of $1 (exit $?)."
    [[ "${version}" =~ ^2[.:-] ]]
}
''')
cut('apt_buildx_package')
r('$(apt_compose_package)','$(first_apt_package apt_has_compose_v2 "${APT_COMPOSE_PACKAGES[@]}")',2)
r('$(apt_buildx_package)','$(first_apt_package apt_package_available "${APT_BUILDX_PACKAGES[@]}")')
r('''    local manager
    manager=$(host_package_manager) || exit $?
    case "${manager}:$1" in
''','''    local manager package
    manager=$(host_package_manager) || exit $?
    case "${manager}:$1" in
''')
r('''            if apt_package_available bind9-dnsutils; then
                printf '%s\\n' bind9-dnsutils
            else
                printf '%s\\n' dnsutils
            fi
''','''            package=$(first_apt_package apt_package_available bind9-dnsutils) || exit $?
            printf '%s\\n' "${package:-dnsutils}"
''')
# ---- 024
before('dns_upstream_zone_problem','''# What: true if name $1 is zone $2 or lies below it
# Why: every zone test counts both cases
# From: Issue #1683
name_is_in_zone() {
    [[ "$1" = "$2" || "$1" == *".$2" ]]
}
''')
r('''        [[ "${zone}" = "${item}" || "${zone}" == *".${item}" ]] && inside=1
''','''        ! name_is_in_zone "${zone}" "${item}" || inside=1
''')
r('''        [[ "${zone}" = "${item}" || "${zone}" == *".${item}" ]] && local_zone=1
''','''        ! name_is_in_zone "${zone}" "${item}" || local_zone=1
''')
# ---- 028
r('''    local _items_text="${2//,/ }"
    read -ra _items_ref <<< "${_items_text//$'\\n'/ }" || exit $?
''','''    read -ra _items_ref <<< "${2//[,[:space:]]/ }" || exit $?
''')
r('''        entry="${entry//[[:space:]]/}"
        [[ -z "${entry}" ]] || is_valid_dhcp_ntp_server "${entry}" || return 1
''','''        is_valid_dhcp_ntp_server "${entry}" || return 1
''')
r('''    read -ra prefixes <<< "${skip}" || exit $?
''','''    list_items_into prefixes "${skip}"
''')
r('''    read -ra role_keys <<< "${keys}" || exit $?
''','''    list_items_into role_keys "${keys}"
''')
r('''    read -ra words <<< "${value}" || exit $?
''','''    list_items_into words "${value}"
''')
r('''        trimmed="${profile#"${profile%%[![:space:]]*}"}"
        trimmed="${trimmed%"${trimmed##*[![:space:]]}"}"
        case "${trimmed}" in
            ""|ssl|''','''        case "${profile}" in
            ssl|''')
r('''            *",${trimmed},"*) ;;
            *) result+=",${trimmed}" ;;
''','''            *",${profile},"*) ;;
            *) result+=",${profile}" ;;
''')
# ---- 125
full('compose_profiles_for',''' '''.strip()+'''# What: the SOT role name of stack dir $1
# Why: profile and state dirs follow the same role
# From: Issue #1683
stack_role_name() {
    local key=DNS_REPLICATION_ROLE
    if [[ -n "$1" ]] && install_dir_is secondary "$1"; then
        key=DNS_REPLICATION_ROLE_SECONDARY
    fi
    prod_env_default "${key}"
}

'''+re.search(r'(?:^#[^\n]*\n)*^compose_profiles_for\(\) \{\n.*?^\}\n',s,re.M|re.S).group(0))
r('''    local stack_dir="$1" existing="$2" profile result trimmed primary secondary
''','''    local stack_dir="$1" existing="$2" profile result primary secondary
''')
r('''    result="${primary}"
    ! install_dir_is secondary "${stack_dir}" || result="${secondary}"
''','''    result=$(stack_role_name "${stack_dir}") || exit $?
''')
r('''    local key="$1" env_file="$2" keys name role stack_dir
''','''    local key="$1" env_file="$2" keys name role secondary stack_dir
''')
r('''    if [[ -z "${env_file}" ]] || ! install_dir_is secondary "${env_file%/*}"; then
        role=$(prod_env_default DNS_REPLICATION_ROLE) || exit $?
        printf '/%s\\n' "${role}"
        return 0
    fi
    role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
''','''    role=$(stack_role_name "${env_file%/*}") || exit $?
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    if [[ "${role}" != "${secondary}" ]]; then
        printf '/%s\\n' "${role}"
        return 0
    fi
''')
open('d1.sh','w').write(s)
