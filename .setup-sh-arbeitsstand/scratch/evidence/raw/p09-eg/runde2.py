import re
s=open('n5.sh',newline='').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('''    if [[ "${value}" = 1 ]]; then printf 'Y\\n'; else printf 'N\\n'; fi
}
''','''    flag_yn "${value}"
}

# What: the prompt default Y or N of flag $1
# Why: a SOT default and a stored flag ask the same way
# From: Issue #1683
flag_yn() {
    if [[ "$1" = 1 ]]; then printf 'Y\\n'; else printf 'N\\n'; fi
}
''')
r('''dhcp_mode="$2" yn="N"
''','''dhcp_mode="$2" yn
''')
r('''    [[ "${current}" != 1 ]] || yn="Y"
''','''    yn=$(flag_yn "${current}") || exit $?
''')
r('''    [[ "${name}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ && -v "${name}" ]] || return 1
''','''    is_env_name "${name}" && [[ -v "${name}" ]] || return 1
''')
i=s.index('_env_process_value() {'); i=s.rindex('\n\n',0,i)+2
s=s[:i]+'''# What: is $1 a name the shell and compose both take?
# Why: .env keys and process variables share one rule
# From: Issue #1683
is_env_name() {
    [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]
}

'''+s[i:]
r('''    case "${key}" in
        ""|*[!A-Za-z0-9_]*|[0-9]*)
            die "Invalid .env key: ${key}"
            ;;
        *) ;;
    esac
''','''    is_env_name "${key}" || die "Invalid .env key: ${key}"
''')
r('''        [[ "${key}" =~ ^[A-Z][A-Z0-9_]*$ ]] || key=""
''','''        is_env_name "${key}" || key=""
''')
r('''lancache_image_refs_in_env() {
    awk '/^LANCACHE_IMAGE_REF_[A-Z_]+=/' "$1" \\
        || die "Failed to read the image pins from $1 (exit $?)."
}
''','''lancache_image_refs_in_env() {
    local i _ENV_P_FILE_ONLY=1
    env_file_parse "$1" || die "Failed to read the image pins from $1: ${_ENV_P_ERROR}."
    for i in "${!_ENV_P_KEY[@]}"; do
        [[ "${_ENV_P_KEY[i]}" == LANCACHE_IMAGE_REF_* ]] || continue
        printf '%s=%s\\n' "${_ENV_P_KEY[i]}" "${_ENV_P_RAW[i]}"
    done
}
''')
r('''# What: puts each snapshot key back: raw value or absent
# Why: only these keys; what the ui wrote meanwhile stays
''','''# What: per line sets KEY=raw value, or removes a bare KEY
# Why: only these keys; what the ui wrote meanwhile stays
''')
s=s.replace('_env_keys_restore_locked','_env_keys_set_locked')
r('''    local -n _change_snapshot_ref="$1"
    local install_dir="$2" env_file="$3" what="$4" hint="$5" pair rc=0
''','''    local -n _change_snapshot_ref="$1"
    local install_dir="$2" env_file="$3" what="$4" hint="$5" pair pairs rc=0
''')
r('''    for pair in "$@"; do
        set_env_key "${pair%%=*}" "${pair#*=}" "${env_file}" || exit $?
    done
    print_ok "Updated: ${env_file} (''','''    # What: one lock around all keys of the change
    # Why: the Admin UI must not write between two of them
    # From: Issue #1683
    printf -v pairs '%s\\n' "$@"
    with_env_lock "${env_file}" _env_keys_set_locked "${env_file}" "${pairs}" || exit $?
    print_ok "Updated: ${env_file} (''')
r('''syslog_ng_log_dir="${SYSLOG_NG_LOG_DIR:-${LANCACHE_STATE_DIR}/${syslog_ng_subdir}}"
''','''syslog_ng_log_dir=$(get_env_var SYSLOG_NG_LOG_DIR "${ENV_FILE}" nonempty) || exit $?
[[ -n "${syslog_ng_log_dir}" ]] || syslog_ng_log_dir="${LANCACHE_STATE_DIR}/${syslog_ng_subdir}"
''')
r('''                || replace_literal_in_file "${install_dir}/.env" "${archived_install}" "${install_dir}"
''','''                || with_env_lock "${install_dir}/.env" replace_literal_in_file "${install_dir}/.env" "${archived_install}" "${install_dir}"
''')
r('''    local channels sub
    local -a subs=("" current)
    channels=$(lancache_release_rows channel) || exit $?
    mapfile -t -O 2 subs <<< "${channels}" || exit $?
    for sub in "${subs[@]}"; do
        printf '%s\\n' "${DEFAULT_INSTALL_DIR}${sub:+/${sub}}/${PROD_STACK_REL}"
    done
''','''    local channels channel dir
    printf '%s\\n' "${DEFAULT_INSTALL_DIR}/${PROD_STACK_REL}"
    channel_active_stack || exit $?
    channels=$(lancache_release_rows channel) || exit $?
    while IFS= read -r channel; do
        dir=$(channel_code_dir "${channel}") || exit $?
        printf '%s/%s\\n' "${dir}" "${PROD_STACK_REL}"
    done <<< "${channels}"
''')
r('''    read -r -a loopback_nets <<< "${nets}" || return $?
''','''    list_items_into loopback_nets "${nets}"
''')
r('''    if ! command_available docker || ! info=$(docker info 2>&1); then
''','''    if ! command_available docker || ! _docker_info_round; then
''')
r('''    if [[ "${#found[@]}" -gt 1 ]] && command_available docker && docker info >/dev/null 2>&1; then
''','''    if [[ "${#found[@]}" -gt 1 ]] && command_available docker && _docker_info_round; then
''')
r("""    work_path tmp "${dir}/.$(basename "${target}").tmp.XXXXXX"
""","""    work_path tmp "${dir}/.${target##*/}.tmp.XXXXXX"
""")
r("""    migrate_snapshot=$(mktemp "$(dirname "${env_file}")/.$(basename "${env_file}").before.XXXXXX") \\
""","""    migrate_snapshot=$(mktemp "${env_file%/*}/.${env_file##*/}.before.XXXXXX") \\
""")
r("""    local src="$1" dst="$2"
    if [[ -d "${src}" ]]; then
""","""    local src="$1" dst="$2" parent
    if [[ -d "${src}" ]]; then
""")
r("""        mkdir -p "$(dirname "${dst}")" || die "Failed to create the directory of ${dst} (exit $?)."
""","""        parent=$(dirname "${dst}") || exit $?
        mkdir -p "${parent}" || die "Failed to create ${parent} (exit $?)."
""")
r(""""${dest_root}" "$(basename "${dest}")" \\
""",""""${dest_root}" "${dest##*/}" \\
""")
r("""    repo=$(realpath -m "$1") || return $?
    root=$(realpath -m "${DEFAULT_INSTALL_DIR}") || return $?
""","""    repo=$(realpath -m "$1") || exit $?
    root=$(realpath -m "${DEFAULT_INSTALL_DIR}") || exit $?
""")
r("""    if git -C "${repo_dir}" rev-parse --verify --quiet "refs/remotes/origin/${ref}" > /dev/null; then
""","""    if git_ref_exists "${repo_dir}" "refs/remotes/origin/${ref}"; then
""")
r("""        if git -C "${repo_dir}" rev-parse --verify --quiet "refs/heads/${ref}" > /dev/null; then
""","""        if git_ref_exists "${repo_dir}" "refs/heads/${ref}"; then
""")
r("""|| git -C "${root}" rev-parse --verify --quiet refs/stash > /dev/null; then
""","""|| git_ref_exists "${root}" refs/stash; then
""")
def vor(fn,neu):  # neue Funktion vor den Kommentar der Funktion fn
    global s
    i=s.index('\n'+fn+'() ')+1
    j=s.rindex('\n\n',0,i)+2
    s=s[:j]+neu.strip('\n')+'\n\n'+s[j:]
vor('sync_repo_to_code_ref','''
# What: true if the repo $1 has the ref $2; stops on error
# Why: git ends with 1 only for a missing ref
# From: Issue #1683
git_ref_exists() {
    local rc=0
    git -C "$1" rev-parse --verify --quiet "$2" > /dev/null || rc=$?
    [[ "${rc}" -le 1 ]] || die "Cannot look up $2 in $1 (git exit ${rc}); nothing was changed there."
    return "${rc}"
}
''')
r("""[[ -z "${SETUP_FILE}" ]] || SCRIPT_DIR="$(cd "$(dirname -- "${SETUP_FILE}")" && pwd)" || exit $?
""","""if [[ -n "${SETUP_FILE}" ]]; then
    SCRIPT_DIR=$(dirname -- "${SETUP_FILE}") || exit $?
    SCRIPT_DIR=$(cd -- "${SCRIPT_DIR}" && pwd) || exit $?
fi
""")
r("""replace_literal_in_file "${install_dir}/.env" "${archived_install}" "${install_dir}"
""","""replace_literal_in_file "${install_dir}/.env" "${archived_install}" "${install_dir}" || exit $?
""")
r("""            [[ -n "${newest}" ]] && git -C "${repo}" merge-base --is-ancestor "${rev}" "${newest}" || newest="${rev}"
""","""            # What: 0 keeps newest, 1 takes rev, else dies
            # Why: a git error must not pick an older commit
            # From: Issue #1683
            older=1
            [[ -z "${newest}" ]] || { older=0; git -C "${repo}" merge-base --is-ancestor "${rev}" "${newest}" || older=$?; }
            case "${older}" in
                0) ;;
                1) newest="${rev}" ;;
                *) die "Cannot compare ${rev} and ${newest} in ${repo} (git exit ${older}). The stack was not changed." ;;
            esac
""")
r("""    local repo="$1" code="$2" name="$3" newest="" rows ref json revs rev
""","""    local repo="$1" code="$2" name="$3" newest="" rows ref json revs rev older
""")
open('n10.sh','w',newline='').write(s)
