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

# What: prints env file $1; secret keys show [REDACTED]
# Why: placeholders are redacted too, defaults stay hidden
# From: Issue #1683 | PR #1858
logbundle_redact_env_file() {
    local src="$1" line key
    if [[ ! -f "$src" ]]; then
        print_skip "Redacting $src: the file does not exist; its copy stays empty"
        return 0
    fi
    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ ^([A-Za-z_][A-Za-z0-9_]*)= ]]; then
            key="${BASH_REMATCH[1]}"
            if env_key_is_secret "$key"; then
                printf '%s=[REDACTED]\n' "$key"
                continue
            fi
        fi
        printf '%s\n' "$line"
    done < "$src"
}
env_key_is_secret(){ [[ $1 != DUP ]]; }; print_skip(){ :; }
for k in PLAIN EXP LEAD SPACED COLON QUOT HASH DUP EMPTYLOCAL VARREF SQ ESC; do printf "%s=[%s]\n" "$k" "$(get_env_var "$k" .env)"; done; echo "keys: $(env_file_keys .env | paste -sd " ")"; echo "--- redact"; logbundle_redact_env_file .env
