CI_AT_KEY_RE='@([A-Z][A-Z0-9_]*)@'
_ci_default_in() {
    local row val="" why="not in"
    while IFS= read -r row; do
        [[ "${row}" != "$2="* ]] || { val="${row#*=}"; why="empty in"; break; }
    done <<< "$1"
    # What: a missing key and an empty value read apart.
    # Why: an empty value must not send to add the key.
    # From: Issue #1683 | PR #1858
    if [ -z "${val}" ]; then
        ci_log "[CI-ERROR-VALIDATE-0125]" "key=\"$2\" reason=\"${why} the SOT runtime.defaults\""
        return 2
    fi
    printf '%s' "${val}"
}
_ci_fill() {
    local text="$1" depth="${3:-0}" key pre out=""
    # What: the row table is built once, at the first level.
    # Why: a chained value reads it; no rescan per token.
    # From: Issue #1683 | PR #1912
    if [ "${depth}" -eq 0 ]; then
        local -A _ci_fv=()
        local row
        while IFS= read -r row; do
            [[ "${row}" == *=* ]] || continue
            [ -n "${_ci_fv[${row%%=*}]+x}" ] || _ci_fv["${row%%=*}"]="${row#*=}"
        done <<< "$2"
    fi
    if [ "${depth}" -gt 16 ]; then
        ci_log "[CI-ERROR-CORE-0156]" "text=\"$1\" reason=\"an @KEY@ value refers to itself\""
        return 2
    fi
    while [[ "${text}" =~ ${CI_AT_KEY_RE} ]]; do
        key="${BASH_REMATCH[1]}"
        if [ -z "${_ci_fv[${key}]+x}" ]; then
            ci_log "[CI-ERROR-CORE-0155]" "key=\"${key}\" text=\"${text}\" reason=\"@KEY@ names no row\""
            return 2
        fi
        pre="${text%%"@${key}@"*}"
        text="${text#*"@${key}@"}"
        _ci_fill "${_ci_fv[${key}]}" "" $((depth + 1)) || return 2
        out+="${pre}${REPLY}"
    done
    REPLY="${out}${text}"
}
