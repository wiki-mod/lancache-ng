import re
s=open('a21.sh').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:200]); s=s.replace(a,b)
def cut(name):
    """Funktion samt Kommentarblock davor entfernen, Text zurueck"""
    global s
    m=re.search(r'(?:^#[^\n]*\n)*^'+re.escape(name)+r'\(\) \{\n.*?^\}\n\n?',s,re.M|re.S); assert m,name
    t=m.group(0); s=s[:m.start()]+s[m.end():]; return t
def body(name,new):
    global s
    m=re.search(r'^'+re.escape(name)+r'\(\) \{\n.*?^\}\n',s,re.M|re.S); assert m,name
    s=s[:m.start()]+new+s[m.end():]
# ---- C1
cut('is_valid_ipv6')
# ---- C5
cut('apt_docker_compose_is_v2'); cut('resolve_apt_compose_package')
r('''    local package
    for package in "${APT_COMPOSE_PACKAGES[@]}"; do
''','''    local package version
    for package in "${APT_COMPOSE_PACKAGES[@]}"; do
''')
r('''        if [[ "${package}" = "${APT_LEGACY_COMPOSE}" ]] && ! apt_docker_compose_is_v2; then
            continue
        fi
''','''        if [[ "${package}" = "${APT_LEGACY_COMPOSE}" ]]; then
            version=$(apt_package_candidate_version "${package}") \\
                || die "Cannot read the apt candidate of ${package} (exit $?)."
            [[ "${version}" =~ ^2[.:-] ]] || continue
        fi
''')
r('''    [[ "${part}" = buildx ]] || resolve_apt_compose_package compose_package "${what}"
''','''    if [[ "${part}" != buildx ]]; then
        compose_package=$(apt_compose_package) || die "Cannot look up the Compose v2 apt package (exit $?)."
        if [[ -z "${compose_package}" ]]; then
            print_warn "No Compose v2 package was found in the configured apt repositories. Adding Docker's official apt repository."
            install_docker_apt_repo
            compose_package=$(apt_compose_package) || die "Cannot look up the Compose v2 apt package (exit $?)."
            [[ -n "${compose_package}" ]] \\
                || die "No Docker Compose v2 package found. Please install ${what} manually, then rerun setup.sh."
        fi
    fi
''')
# ---- C6
t=cut('rpm_conflicting_docker_packages_for')
r('''    os_id=$(os_release_field ID) || exit $?
    rpm_conflicting_docker_packages_for "${os_id}"
}
''','''    os_id=$(os_release_field ID) || exit $?
'''+t.split('    local os_id="$1"\n')[1].rstrip('\n')+'\n')
r('''# What: lists installed packages that block Docker CE
# Why: the host's os-release ID picks the conflict rules
# From: Issue #1683 | PR #1858
''','''# What: lists installed packages that block Docker CE
# Why: podman and runc rules differ on Fedora and RHEL
# From: Issue #1683 | PR #1858
''')
# ---- C7
body('require_root','''require_root() {
    (( EUID == 0 )) || die "This command must be run as root (sudo ./setup.sh $1)."
}
''')
body('command_available','''command_available() {
    command -v "$1" > /dev/null
}
''')
# ---- C8
r('''    install_missing_tools jq
    # What: the health gate's tools''','''@@C8@@''')
i=s.index('@@C8@@'); j=s.rindex('    # What: jq reads every JSON answer',0,i)
s=s[:j]+"    # What: the health gate's tools"+s[i+6:]
# ---- C9
cut('resolve_setup_bootstrap_ref'); r('ref=$(resolve_setup_bootstrap_ref) || exit $?','ref="${LANCACHE_SETUP_GIT_REF:-}"',4)
cut('secondary_name_max'); r('max=$(secondary_name_max) || exit $?','max=$(prod_env_default DNS_SECONDARY_NAME_MAX) || exit $?',2)
# ---- C10
cut('lancache_channel_branches')
r('''    local branches
    [[ "$1" != "${2:-}" ]] || return 1
    branches=$(lancache_channel_branches) || exit $?
    list_has "$1" "${branches}"
''','''    local rows
    [[ "$1" != "${2:-}" ]] || return 1
    rows=$(lancache_channel_source_branches) || exit $?
    [[ -n "$1" && $'\\n'"${rows}"$'\\n' == *" $1"$'\\n'* ]]
''')
# ---- C11
cut('validate_lancache_image_registry'); cut('validate_lancache_image_prefix')
r('''    validate_lancache_image_registry "${registry}"
''','''    [[ "${registry}" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*(:[0-9]+)?$ ]] \\
        || die "LANCACHE_IMAGE_REGISTRY must be a registry hostname with an optional port."
''')
r('''    validate_lancache_image_prefix "${prefix}"
''','''    [[ "${prefix}" =~ ^[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*$ ]] \\
        || die "LANCACHE_IMAGE_PREFIX must be a slash-separated image namespace."
''')
# ---- C12
r('''    [[ -n "${tag}" ]] || tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "${env_file}") || exit $?
    lancache_direct_image_tag''','''    lancache_direct_image_tag''')
# ---- B2
cut('plain_digest')
r('''# What: ''' + s.split('\nlancache_channel_ref_pass() {')[0].rsplit('\n# What: ',1)[1] + '\nlancache_channel_ref_pass() {\n','''# What: digest of image $2 into $1; rc 1 not found, 2 fault
# Why: a fault puts its text into $1 for the message
# From: Issue #1683 | PR #1980
image_digest_into() {
    local -n _digest_ref="$1"
    local _digest_rc=0
    _digest_ref=$(docker buildx imagetools inspect "$2" --format '{{.Manifest.Digest}}' 2>&1) || _digest_rc=2
    [[ "${_digest_rc}" = 0 || "${_digest_ref}" != *"not found"* ]] || _digest_rc=1
    # What: older Buildx prints a text with a Digest line
    # Why: it ignores the format for a single manifest
    # From: Issue #1683
    if [[ "${_digest_rc}" = 0 && ! "${_digest_ref}" =~ ^sha256:[0-9a-f]{64}$ \\
        && "${_digest_ref}" =~ (^|$'\\n')Digest:[[:space:]]+(sha256:[0-9a-f]{64}) ]]; then
        _digest_ref="${BASH_REMATCH[2]}"
    fi
    return "${_digest_rc}"
}

# What: ''' + s.split('\nlancache_channel_ref_pass() {')[0].rsplit('\n# What: ',1)[1] + '\nlancache_channel_ref_pass() {\n')
r('''vars="$4" var slug ref digest
''','''vars="$4" var slug ref digest digest_rc
''')
r('''        if ! digest=$(docker buildx imagetools inspect "${ref}" --format '{{.Manifest.Digest}}' 2>&1); then
''','''        digest_rc=0
        image_digest_into digest "${ref}" || digest_rc=$?
        if [[ "${digest_rc}" != 0 ]]; then
''')
r('''            [[ "${digest}" != *"not found"* ]] \\
                || die "${ref} does not exist''','''            [[ "${digest_rc}" != 1 ]] \\
                || die "${ref} does not exist''')
r('''        digest=$(plain_digest "${digest}") || exit $?
        [[ "${digest}" =~ ^sha''','''        [[ "${digest}" =~ ^sha''')
r('commits fits digest max\n','commits fits digest digest_rc max\n')
r('''            if ! digest=$(docker buildx imagetools inspect "${ref%@*}:sha-${commit}" --format '{{.Manifest.Digest}}' 2>&1); then
                [[ "${digest}" == *"not found"* ]] \\
                    || die "Failed to read ${ref%@*}:sha-${commit} (${digest})."
                fits=0
                break
            fi
            digest=$(plain_digest "${digest}") || exit $?
            if [[ "${digest}" != "${ref#*@}" ]]; then
''','''            digest_rc=0
            image_digest_into digest "${ref%@*}:sha-${commit}" || digest_rc=$?
            [[ "${digest_rc}" != 2 ]] || die "Failed to read ${ref%@*}:sha-${commit} (${digest})."
            if [[ "${digest_rc}" = 1 || "${digest}" != "${ref#*@}" ]]; then
''')
# ---- B3
cut('migrate_dhcp_mode_for_update'); r('    migrate_dhcp_mode_for_update "${env_file}"\n','')
r('''    dhcp_mode=$(get_env_var DHCP_MODE "${env_file}" last only) || exit $?
    dhcp_mode=${dhcp_mode:-${DHCP_MODE:-}}
''','''    stored_dhcp_mode=$(get_env_var DHCP_MODE "${env_file}" last only) || exit $?
    dhcp_mode=$(dhcp_mode_normalized "${stored_dhcp_mode}") || exit $?
    if [[ "${dhcp_mode}" != "${stored_dhcp_mode}" ]] && is_valid_dhcp_mode "${dhcp_mode}"; then
        print_ok "Migrated legacy DHCP_MODE=${stored_dhcp_mode} to ${dhcp_mode}"
    fi
    dhcp_mode=${dhcp_mode:-${DHCP_MODE:-}}
''')
# ---- C13
keys='DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY UPSTREAM_DHCP_IP DHCP_RELAY_LOCAL_ADDR DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI'.split()
i=s.index('migrate_env_for_update() ('); j=s.index('\n)\n',i); f=s[i:j]
a=f.index('    dhcp_subnet_start=$(get_env_var'); b=f.index('    case "${dhcp_mode}" in\n        dnsmasq-proxy)')
f=f[:a]+'''    for dhcp_key in "${dhcp_keys[@]}"; do
        dhcp[${dhcp_key}]=$(get_env_var "${dhcp_key}" "${env_file}") || exit $?
    done

'''+f[b:]
for k in keys: f=f.replace('${'+k.lower()+'}','${dhcp['+k+']}')
a=f.index('    for dhcp_key in DHCP_SUBNET_START DHCP'); b=f.index('; do\n',a)
f=f[:a]+'    for dhcp_key in "${dhcp_keys[@]}"'+f[b:]
for x in ('''    local dhcp_proxy_interface dhcp_proxy_router dhcp_ntp_servers dhcp_proxy_domain
    local dhcp_proxy_boot_filename dhcp_proxy_boot_server dhcp_relay_local_addr
    local dhcp_proxy_pxe_boot_server dhcp_proxy_pxe_boot_filename_bios dhcp_proxy_pxe_boot_filename_uefi
''',):
    assert x in f; f=f.replace(x,'''    local -A dhcp=()
    local -a dhcp_keys=(DHCP_SUBNET_START DHCP_DNS_PRIMARY DHCP_DNS_SECONDARY UPSTREAM_DHCP_IP
        DHCP_RELAY_LOCAL_ADDR DHCP_PROXY_INTERFACE DHCP_PROXY_ROUTER DHCP_NTP_SERVERS
        DHCP_PROXY_DOMAIN DHCP_PROXY_BOOT_FILENAME DHCP_PROXY_BOOT_SERVER
        DHCP_PROXY_PXE_BOOT_SERVER DHCP_PROXY_PXE_BOOT_FILENAME_BIOS DHCP_PROXY_PXE_BOOT_FILENAME_UEFI)
''')
x='local compose_profiles dhcp_dns_primary dhcp_dns_secondary dhcp_subnet_start ip_http upstream_dhcp_ip ui_bind_ip stored_ip_http'
assert x in f; f=f.replace(x,'local compose_profiles stored_dhcp_mode ip_http ui_bind_ip stored_ip_http')
s=s[:i]+f+s[j:]
# ---- B4
p=lambda v:'"${%s}" = "${PROD_STACK_REL}" || "${%s}" = */"${PROD_STACK_REL}"'%(v,v)
i=s.index('# What: ',s.rindex('}\n',0,s.index('\ninstall_state_root() {')))
s=s[:i]+'''# What: true when path $1 ends in the prod stack dir
# Why: role, name and state root follow from this one rule
# From: Issue #1683
is_prod_stack_path() {
    [[ "/${1%/}" = */"${PROD_STACK_REL}" ]]
}

'''+s[i:]
r('if [[ "${install_dir%/}" = "${PROD_STACK_REL}" || "${install_dir%/}" = */"${PROD_STACK_REL}" ]]; then','if is_prod_stack_path "${install_dir}"; then')
r('if [[ '+p('dir')+' ]]; then','if is_prod_stack_path "${dir}"; then')
r('if [[ -z "${name}" && "${dir}" != "${PROD_STACK_REL}" && "${dir}" != */"${PROD_STACK_REL}" ]]; then','if [[ -z "${name}" ]] && ! is_prod_stack_path "${dir}"; then')
r('''[[ "${a}" = */"${PROD_STACK_REL}" && "${b}" = */"${PROD_STACK_REL}" ]] || return 1''','''{ is_prod_stack_path "${a}" && is_prod_stack_path "${b}"; } || return 1''')
r('if [[ "${found}" = */"${PROD_STACK_REL}" ]]; then','if is_prod_stack_path "${found}"; then')
r('[[ "${found}" = */"${PROD_STACK_REL}" || ! -f "${existing_env_file}.local" ]] \\\n','{ is_prod_stack_path "${found}" || [[ ! -f "${existing_env_file}.local" ]]; } \\\n')
r('if [[ "${found}" = */"${PROD_STACK_REL}" && "${found_settings}" != "${settings_dir}" ]]; then','if is_prod_stack_path "${found}" && [[ "${found_settings}" != "${settings_dir}" ]]; then')
r('if [[ "${dir}" = */"${PROD_STACK_REL}" ]]; then','if is_prod_stack_path "${dir}"; then')
# ---- B5
r("comp_ver=$(docker compose version 2>&1 ||","comp_ver=$(compose_v2_version ||")
# ---- B6
r('''    if [[ -z "${archive}" ]]; then
        arch_raw=$(archive_compressor exts) || exit $?
        arch_exts=$(lines_joined ' ' "${arch_raw}") || exit $?
        die "Usage: $0 restore <backup archive (${arch_exts})> [install-dir]"
    fi
''','''    if [[ -z "${archive}" ]]; then
        print_command_help restore >&2 || exit $?
        die "Required argument missing: the backup archive"
    fi
''')
r('''cmd_restore() (
    local arch_raw arch_exts
''','''cmd_restore() (
''')
# ---- B7
r('''    if [[ "${AUTO_UPDATE_ENABLED}" = 1 ]]; then
        host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" enable
        host_unit_action "${AUTO_UPDATE_TIMER_UNIT}" start
        auto_unit''','''    reconcile_auto_update_timer_state "${ENV_FILE}"
    if [[ "${AUTO_UPDATE_ENABLED}" = 1 ]]; then
        auto_unit''')
# ---- C3
r('''    if [[ "${ALLOW_INSECURE_UI}" = "true" ]]; then
        printf "  %-26s %s\\n" "Admin-UI auth:"           "disabled (explicitly allowed)"
    else
        printf "  %-26s %s\\n" "Admin-UI auth:"           "disabled"
    fi
''','''    printf "  %-26s %s\\n" "Admin-UI auth:"           "disabled (explicitly allowed)"
''')
# ---- C4
r('''    if [[ -n "${cache_dir}" ]]; then
        if [[ -d "${cache_dir}" ]]; then
            du -sh "${cache_dir}" || print_error "Failed to measure ${cache_dir} (exit $?)."
        else
            print_warn "Directory not found: ${cache_dir}"
        fi
    fi
''','''    if [[ -d "${cache_dir}" ]]; then
        du -sh "${cache_dir}" || print_error "Failed to measure ${cache_dir} (exit $?)."
    else
        print_warn "Directory not found: ${cache_dir}"
    fi
''')
# ---- C2
r('''    lancache_image_tag="${resolved_tag}"
    [[ -n "${lancache_image_tag}" ]] || die "No image tag resolved for the ${lancache_image_channel} channel; nothing was written."
    image_ref_vars=$(lancache_image_ref_vars) || exit $?
    if [[ -n "${image_ref_vars}" ]]; then
        while read -r pin_var _; do
            [[ $'\\n'"${secondary_refs}" == *$'\\n'"${pin_var}="?* ]] \\
                || die "${lancache_image_tag} resolved no ${pin_var} pin for the secondary."
        done <<< "${image_ref_vars}"
    fi
''','''    lancache_image_tag="${resolved_tag}"
''')
r('local secondary_refs="" pin_var resolved_tag=""','local secondary_refs="" resolved_tag=""')
r('tag_input secondary_rule_text image_ref_vars host_ips','tag_input secondary_rule_text host_ips')
r('''    explicit_lancache_image_tag="${LANCACHE_IMAGE_TAG:-}"
    tag_input="${explicit_lancache_image_tag}"
''','''    tag_input="${LANCACHE_IMAGE_TAG:-}"
''')
r('    local explicit_lancache_image_tag\n','')
# ---- C14
i=s.index("    health=$(docker inspect --format '{{if .State.Health}}"); j=s.index("    # What: an on-failure one-shot may restart; not failed",i)
s=s[:i]+'''    row=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.State.Status}} {{.State.ExitCode}} {{.HostConfig.RestartPolicy.Name}}' "${container_id}") \\
        || { print_error "Failed to read the state of ${service} (${container_id}, exit $?)."; printf 'starting\\n'; return 0; }
    read -r health status exit_code restart_policy <<< "${row}" || exit $?
    case "${health}" in
        healthy) printf 'healthy\\n'; return 0 ;;
        unhealthy) printf 'failed\\n'; return 0 ;;
        -) ;;
        *) printf 'starting\\n'; return 0 ;;
    esac

'''+s[j:]
r('''    exit_code=$(docker inspect --format '{{.State.ExitCode}}' "${container_id}") \\
        || { print_error "Failed to read the exit code of ${service} (${container_id}, exit $?)."; printf 'starting\\n'; return 0; }
''','')
r('    local container_id health status restart_policy exit_code\n','    local container_id row health status restart_policy exit_code\n')
# ---- C15
cut('require_functional_check_tool')
r('''    require_functional_check_tool curl "the proxy-container-loopback /healthz probe" || return 1
''','')
r('''        for ip in ${ips}; do
            require_functional_check_tool dig "the DNS resolution probe" || return 1
''','''        if ! command_available dig; then
            print_error "Functional check failed: the DNS resolution probe requires 'dig', which is not installed"
            return 1
        fi
        for ip in ${ips}; do
''')
# ---- C19
r('''# What: three-step check: TCP, port binding, loopback
# Why: one curl call conflates ports and ACL source IPs
# From: Issue #1683 | PR #1858

''','')
# ---- B1 + C16
cut('list_dns_zones_with_snapshots'); cut('dns_zone_snapshot_entries'); cut('warn_newest_snapshot'); cut('print_snapshot_line')
i=s.index('# What: ',s.rindex('}\n',0,s.index('\nreset_kea_to_last_known_good_config() {')))
s=s[:i]+'''# What: lists snapshots "id seconds" of $2, newest first
# Why: sets $1 when empty; $3 title, $4 none, $5 unknown id
# From: Issue #1683
choose_snapshot() {
    local -n _snapshot_ref="$1"
    local heading="$3" none="$4" unknown="$5" idx id when rc
    local -a entries=()
    [[ -n "$2" ]] || die "${none}"
    mapfile -t entries <<< "$2" || exit $?
    print_step "${heading}"
    for (( idx = ${#entries[@]} - 1; idx >= 0; idx-- )); do
        id="${entries[${idx}]%% *}" rc=0
        when=$(date -u -d "@${entries[${idx}]#* }" '+%Y-%m-%d %H:%M:%S' 2>&1) || rc=$?
        [[ "${rc}" -eq 0 ]] || when+=" (exit ${rc})"
        printf '  %s  (%s UTC)\\n' "${id}" "${when}"
    done
    if [[ -z "${_snapshot_ref}" ]]; then
        _snapshot_ref="${entries[0]%% *}"
        print_warn "No snapshot id given; defaulting to the newest: ${_snapshot_ref}"
        return 0
    fi
    for id in "${entries[@]}"; do
        [[ "${id%% *}" != "${_snapshot_ref}" ]] || return 0
    done
    die "${unknown}"
}

'''+s[i:]
i=s.index('    [[ -z "${sid}" ]] || mapfile -t snapshot_ids'); j=s.index('    [[ -f "${snapshot_root}/${snapshot_id}/dhcp4.json" ]]',i)
k=s.index('    confirm_snapshot_rollback "Kea"',j)
s=s[:i]+'''    [[ -z "${sid}" ]] || mapfile -t snapshot_ids <<< "${sid}" || exit $?
    for sid in "${snapshot_ids[@]}"; do
        # What: the newest entry goes to the top of the list
        # Why: 10#, as zero-padded ids would parse as octal
        # From: Issue #1683 | PR #1858
        entry_list="${sid} $(( 10#${sid} / 1000000000 ))${entry_list:+$'\\n'}${entry_list}"
    done
    choose_snapshot snapshot_id "${entry_list}" "Known-good Kea config snapshots (oldest first)" \\
        "No valid known-good Kea config snapshots found under ${snapshot_root}." \\
        "Snapshot '${snapshot_id}' not found under ${snapshot_root}."
'''+s[k:]
r('    local sid config_json\n','    local sid config_json entry_list=""\n')
i=s.index('    [[ -z "${entry_list}" ]] || mapfile -t entries <<< "${entry_list}" || exit $?\n    [[ ${#entries[@]} -gt 0 ]] || die "No saved stack'); j=s.index('    confirm_snapshot_rollback "the whole stack"',i)
s=s[:i]+'''    choose_snapshot snapshot_id "${entry_list}" "Saved stack states (oldest first)" \\
        "No saved stack state found." "Stack state '${snapshot_id}' not found."
'''+s[j:]
r('''    local env_file body entry_list resp entry eid found=0 idx n json_ok
    local -a entries=()
''','''    local env_file body entry_list resp json_ok
''')
r('zone_list=$(list_dns_zones_with_snapshots "${snapshots_body}") \\','''zone_list=$(json_value '.zones | to_entries[] | select(.value | length > 0) | .key' "${snapshots_body}") \\''')
i=s.index('    entry_list=$(dns_zone_snapshot_entries'); j=s.index("    confirm_snapshot_rollback \"${container}'s zone",i)
s=s[:i]+'''    entry_list=$(json_value ".zones[\\$zone][]? | \\"\\(.id) \\(.created_unix)\\"" "${snapshots_body}" --arg zone "${zone_canon}") \\
        || die "Unrecognized snapshot list from ${container}: ${snapshots_body}"
    choose_snapshot snapshot_id "${entry_list}" "Known-good ${zone_canon} zone snapshots on ${container} (oldest first)" \\
        "No known-good snapshots found for zone ${zone_canon} on ${container}." \\
        "Snapshot '${snapshot_id}' not found for zone ${zone_canon} on ${container}."

'''+s[j:]
r('''    local -a zone_names=()
    local -a entries=()
    local idx n entry eid ecreated found zn
''','''    local -a zone_names=()
    local zn
''')
# ---- C17
r('''    for f in .env .env.local .env.lock; do
        rm -f -- "${root}/''','''    for f in "${CHANNEL_STACK_FILES[@]}" .env.lock; do
        rm -f -- "${root}/''')
# ---- C20
def block(rx):
    global s
    m=re.search(r'(?:^#[^\n]*\n)+'+rx,s,re.M); assert m,rx
    t=m.group(0); s=s[:m.start()]+s[m.end():]; return t
mv=''
for rx in (r'REQUIREMENTS_TEXT="[^"]*"\n\n?',r'ENV_UNSAFE_CHARS_TEXT=[^\n]*\n\n?',r'readonly LEGACY_STATE_ROOT=[^\n]*\n\n?readonly -a LEGACY_STATE_CHILDREN=[^\n]*\n',r'readonly LEGACY_PDNS_SUBDIR=[^\n]*\n\n?',r'declare -gA _UPDATE_HEALTH_BASELINE=\(\)\n\n?',r'CHANNEL_STACK_FILES=\([^\n]*\n\n?',r'PRIMARY_URL_EXAMPLE=[^\n]*\n\n?',r'LANCACHE_SOT=[^\n]*\n\n?'):
    mv+=block(rx).rstrip('\n')+'\n'
a='UNPUSHED_COMMIT=""\n\n'; assert s.count(a)==1; s=s.replace(a,'UNPUSHED_COMMIT=""\n'+mv.replace('declare -gA','declare -A')+'\n')
s=re.sub(r'\n{3,}','\n\n',s)
open('bc.sh','w').write(s)
