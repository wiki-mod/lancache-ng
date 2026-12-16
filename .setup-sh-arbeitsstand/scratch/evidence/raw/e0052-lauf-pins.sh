set -euo pipefail; die(){ echo "DIE: $*" >&2; exit 1; }

# What: strips quotes and unquoted inline comments
# Why: Compose-valid values must pass validate_env_value
# From: Issue #1683 | PR #1858
_compose_parse_env_value() {
    local value="$1" rest

    # What: trims leading whitespace before the quote check
    # Why: otherwise a leading space hides the quote
    # From: Issue #1683 | PR #1858
    value="${value#"${value%%[![:space:]]*}"}"

    if [[ "$value" == \"* ]]; then
        # What: takes text up to the first closing quote
        # Why: trailing comments after quotes are valid
        # From: Issue #1683 | PR #1858
        rest="${value#\"}"
        value="${rest%%\"*}"
    elif [[ "$value" == \'* ]]; then
        rest="${value#\'}"
        value="${rest%%\'*}"
    else
        value="${value%%[[:space:]]\#*}"
        value="${value%"${value##*[![:space:]]}"}"
    fi

    printf '%s' "$value"
}

# What: KEY= lines raw: last, all, nonempty or exists (0/1)
# Why: one reader of a key's lines; a read error must stop
# From: Issue #1683 | PR #1858
env_raw_assignments() {
    local key="$1" env_file="$2" mode="$3" scope="${4:-}" out f raw found=""
    local -a files=()
    # What: <file>.local is read too, but not on "only"
    # Why: its lines win, as in compose's second env file
    # From: Issue #1683 | PR #2017
    for f in "$env_file" "$env_file.local"; do
        [[ "$f" != "$env_file.local" || "$scope" != only ]] || continue
        [[ ! -e "$f" ]] || files+=("$f")
    done
    if [[ ${#files[@]} -eq 0 ]]; then
        [[ "$mode" != exists ]]
        return
    fi
    out=$(awk -F= -v key="$key" -v mode="$mode" '
        $1 == key { sub(/^[^=]*=/, ""); last = $0; seen = 1; if (mode == "all" || mode == "nonempty") print }
        END { if (mode == "last" && seen) print last; if (mode == "exists" && seen) print 1 }' "${files[@]}") \
        || die "Failed to read $key from ${files[*]} (exit $?)."
    case "$mode" in
        exists) [[ -n "$out" ]]; return ;;
        # What: the last line with a non-empty parsed value
        # Why: repairs an empty later line; else the last
        # From: Issue #1683 | PR #1858
        nonempty)
            while IFS= read -r raw; do
                [[ -z "$(_compose_parse_env_value "$raw")" ]] || found="$raw"
            done <<< "$out"
            printf '%s' "$found"
            return 0
            ;;
    esac
    [[ -z "$out" ]] || printf '%s\n' "$out"
}

# What: the keys one env file assigns, each once, in order
# Why: one reader of KEY= lines for every walk over keys
# From: Issue #1683 | PR #2017
env_file_keys() {
    awk -F= '/^[A-Za-z_][A-Za-z0-9_]*=/ && !seen[$1]++ { print $1 }' "$1" \
        || die "Failed to list the keys of $1 (exit $?)."
}

# What: the parsed value compose uses for a key, or ""
# Why: setup must decide on the value the stack runs with
# From: Issue #1683 | PR #1858
get_env_var() {
    local raw
    raw=$(env_raw_assignments "$1" "$2" "${3:-last}") \
        || die "Cannot read $1 from $2 (exit $?)."
    _compose_parse_env_value "$raw"
}

# What: replaces all image pins in an env file
# Why: a stale channel pin must never shadow a chosen tag
# From: Issue #1683 | PR #1858
write_lancache_image_refs() {
    local env_file="$1" refs="$2" vars var line want current
    vars=$(lancache_image_ref_vars) \
        || die "Cannot list the first-party images to rewrite pins in ${env_file} (exit $?)."
    while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        [[ $'\n'"$vars"$'\n' == *$'\n'"${line%%=*} "* ]] \
            || die "${line%%=*} is no first-party image pin of $PROD_COMPOSE; ${env_file} was not changed."
        validate_env_value "${line%%=*}" "${line#*=}"
    done <<< "$refs"
    while read -r var _; do
        current=$(<"$env_file") || die "Failed to read ${env_file} (exit $?)."
        want=""
        while IFS= read -r line; do
            [[ "${line%%=*}" != "$var" ]] || want="${line#*=}"
        done <<< "$refs"
        if [[ -z "$want" ]]; then
            remove_env_key "$var" "$env_file" \
                || die "Failed to remove ${var} from ${env_file} (exit $?)."
        elif [[ $'\n'"$current"$'\n' != *$'\n'"${var}=${want}"$'\n'* ]]; then
            set_env_key "$var" "$want" "$env_file" \
                || die "Failed to write ${var} to ${env_file} (exit $?)."
        fi
    done <<< "$vars"
}
PROD_COMPOSE=x
lancache_image_ref_vars(){ echo "LANCACHE_IMAGE_REF_DNS dns"; }
validate_env_value(){ :; }
set_env_key(){ echo "AUFRUF set_env_key $*"; }
remove_env_key(){ echo "AUFRUF remove_env_key $*"; }
printf '%s\n' 'LANCACHE_IMAGE_REF_DNS=a' 'LANCACHE_IMAGE_REF_DNS=b' > pins.env
echo "vorher wirksam: $(get_env_var LANCACHE_IMAGE_REF_DNS pins.env)"
write_lancache_image_refs pins.env 'LANCACHE_IMAGE_REF_DNS=a'
echo "nachher wirksam: $(get_env_var LANCACHE_IMAGE_REF_DNS pins.env) (Soll a)"
