s=open('n10.sh',newline='').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r('''# What: true if the repo $1 has the ref $2; stops on error
# Why: git ends with 1 only for a missing ref
# From: Issue #1683
git_ref_exists() {
    local rc=0
    git -C "$1" rev-parse --verify --quiet "$2" > /dev/null || rc=$?
    [[ "${rc}" -le 1 ]] || die "Cannot look up $2 in $1 (git exit ${rc}); nothing was changed there."
    return "${rc}"
}
''','''# What: runs a test $2..: 0 yes, 1 no, anything else dies
# Why: a tool error must not read as a plain "no"
# From: Issue #1683
yes_no_or_die() {
    local _yn_what="$1" _yn_rc=0
    shift
    "$@" || _yn_rc=$?
    [[ "${_yn_rc}" -le 1 ]] || die "Cannot check ${_yn_what} (exit ${_yn_rc})."
    return "${_yn_rc}"
}

# What: true if the repo $1 has the ref $2; stops on error
# Why: git ends with 1 only for a missing ref
# From: Issue #1683
git_ref_exists() {
    yes_no_or_die "$2 in $1" git -C "$1" rev-parse --verify --quiet "$2" > /dev/null
}
''')
r('''            # What: 0 keeps newest, 1 takes rev, else dies
            # Why: a git error must not pick an older commit
            # From: Issue #1683
            older=1
            [[ -z "${newest}" ]] || { older=0; git -C "${repo}" merge-base --is-ancestor "${rev}" "${newest}" || older=$?; }
            case "${older}" in
                0) ;;
                1) newest="${rev}" ;;
                *) die "Cannot compare ${rev} and ${newest} in ${repo} (git exit ${older}). The stack was not changed." ;;
            esac
''','''            [[ -n "${newest}" ]] && yes_no_or_die "whether ${newest} contains ${rev}" \\
                git -C "${repo}" merge-base --is-ancestor "${rev}" "${newest}" || newest="${rev}"
''')
r('newest="" rows ref json revs rev older\n','newest="" rows ref json revs rev\n')
r('''        # What: no JSON: a buildx that ignores --format
        # Why: no labels: nothing to compare, with a warning
        # From: Issue #1683 | PR #2020
        revs=""
        if jq -e . <<< "${json}" >/dev/null 2>&1; then
''','''        # What: no JSON: a buildx that ignores --format
        # Why: no labels: nothing to compare, with a warning
        # From: Issue #1683 | PR #2020
        revs=""
        if [[ "${json}" == "{"* ]]; then
''')
r('''    git -C "${repo_dir}" rev-parse --verify --quiet "refs/remotes/origin/${ref}^{commit}" && return 0
    git -C "${repo_dir}" rev-parse --verify --quiet "${ref}^{commit}" && return 0
    # What: a commit no branch or tag holds is fetched by id
    # Why: LANCACHE_SETUP_GIT_REF may name such a commit
    # From: Issue #1683
    git -C "${repo_dir}" fetch --quiet origin "${ref}" \\
        && git -C "${repo_dir}" rev-parse --verify --quiet "FETCH_HEAD^{commit}" && return 0
    die "Branch''','''    # What: origin's branch first, then a tag or a commit id
    # Why: a local branch of that name may be older
    # From: Issue #1683
    for name in "refs/remotes/origin/${ref}" "${ref}"; do
        git_ref_exists "${repo_dir}" "${name}^{commit}" || continue
        git -C "${repo_dir}" rev-parse --verify "${name}^{commit}" \\
            || die "Failed to read ${name} of ${repo_dir} (exit $?)."
        return 0
    done
    # What: a commit no branch or tag holds is fetched by id
    # Why: LANCACHE_SETUP_GIT_REF may name such a commit
    # From: Issue #1683
    git -C "${repo_dir}" fetch --quiet origin "${ref}" \\
        && git -C "${repo_dir}" rev-parse --verify --quiet "FETCH_HEAD^{commit}" && return 0
    die "Branch''')
r('''channel_ref_commit() {
    local repo_dir="$1" ref="$2"
''','''channel_ref_commit() {
    local repo_dir="$1" ref="$2" name
''')
r('''    grep -q "^$2()" "$1"
}''','''    yes_no_or_die "the functions of $1" grep -q "^$2()" "$1"
}''')
r('''! grep -qxF -- "${recorded}/${f}" "${manifest}"; then''','''! yes_no_or_die "${manifest}" grep -qxF -- "${recorded}/${f}" "${manifest}"; then''')
r('''&& grep -qF -- "${archived_install}" "${install_dir}/.env.local"; then''','''\\
                && yes_no_or_die "${install_dir}/.env.local" grep -qF -- "${archived_install}" "${install_dir}/.env.local"; then''')
r('''    if [[ "${#found[@]}" -gt 1 ]] && command_available docker && _docker_info_round; then
''','''    if [[ "${#found[@]}" -gt 1 ]] && command_available docker; then
        _docker_info_round \\
            || die "Secondary '${name}' has settings in ${found[*]}, and Docker does not say which one runs (${info##*$'\\n'}). Start Docker, then rerun. Nothing was changed."
''')
r('''own_secondary_dir() {
    local name="$1" dir known''','''own_secondary_dir() {
    local name="$1" info="" dir known''')
r("""        _docker_info_round \\
            || die "Secondary '${name}' has settings in ${found[*]}, and Docker does not say which one runs (${info##*$'\\n'}). Start Docker, then rerun. Nothing was changed."
        for dir in "${found[@]}"; do
            rows=""","""        # What: without Docker only one real dir is clear
        # Why: current is a link; its dir is found twice
        # From: Issue #1683
        if ! _docker_info_round; then
            for dir in "${found[@]}"; do
                [[ "${dir}" -ef "${found[0]}" ]] \\
                    || die "Secondary '${name}' has settings in ${found[0]} and ${dir}, and Docker does not say which one runs (${info##*$'\\n'}). Start Docker, then rerun. Nothing was changed."
            done
            printf '%s\\n' "${found[0]}"
            return 0
        fi
        for dir in "${found[@]}"; do
            rows=""")
open('n13.sh','w',newline='').write(s)
