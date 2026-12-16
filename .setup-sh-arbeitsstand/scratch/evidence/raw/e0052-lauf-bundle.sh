set -euo pipefail; die(){ echo "DIE: $*" >&2; exit 1; }; print_skip(){ :; }

# What: true if $1 equals a non-empty item; text = lines
# Why: one membership owner for arrays, words and lines
# From: Issue #1683 | PR #2017
list_has() {
    local needle="$1" item
    local -a items=("${@:2}")
    if (( ${#items[@]} == 1 )) && [[ "${items[0]}" == *$'\n'* ]]; then
        mapfile -t items <<< "${items[0]}"
    fi
    for item in "${items[@]}"; do
        [[ -z "$item" || "$item" != "$needle" ]] || return 0
    done
    return 1
}
managed_secret_env_keys(){ printf "%s\n" KEA_CTRL_TOKEN UI_AUTH_PASSWORD_HASH; }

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

# What: true for empty, CHANGE_ME_*, <...> and alike
# Why: placeholders are replaced; real secrets are kept
# From: Issue #1683 | PR #1858
secret_value_is_placeholder() {
    local value="$1" normalized
    normalized=$(printf '%s' "$value" | tr '[:upper:]-' '[:lower:]_')
    case "$normalized" in
        ""|*change_me*|changeme*|your_*|*_here)
            return 0
            ;;
        lancache_*)
            case "$normalized" in
                *_secret) return 0 ;;
            esac
            ;;
    esac
    case "$value" in
        "<"*">") return 0 ;;
    esac
    return 1
}

# What: true for a managed secret or a secret-shaped key
# Why: one rule for redaction and for error texts
# From: Issue #762 | PR #2017
env_key_is_secret() {
    local key="$1" managed
    managed=$(managed_secret_env_keys) || exit $?
    list_has "$key" "$managed" && return 0
    # What: a key naming a property of a secret is plain
    # Why: redacting a value like "none" garbles the bundle
    # From: Issue #1683 | PR #1912
    [[ "$key" =~ _(PERSISTENCE|MODE|POLICY|ENABLED|TTL|SECONDS)$ ]] && return 1
    [[ "$key" =~ (PASSWORD|SECRET|TOKEN|TSIG|CREDENTIAL|_KEY) ]]
}

# What: each set secret value, one per line, longest first
# Why: values also leak in compose config and logs
# From: Issue #782
logbundle_collect_secret_values() {
    local -a env_files=("$@")
    local -A key_set=()
    local key env_file value

    local keys
    keys=$(managed_secret_env_keys) || die "Cannot list the secret env keys (exit $?)."
    while IFS= read -r key; do
        [[ -n "$key" ]] && key_set["$key"]=1
    done <<< "$keys"

    for env_file in "${env_files[@]}"; do
        [[ -f "$env_file" ]] || continue
        keys=$(env_file_keys "$env_file") \
            || die "Cannot list the keys of $env_file (exit $?); no log bundle was written."
        while IFS= read -r key; do
            [[ -n "$key" ]] || continue
            env_key_is_secret "$key" && key_set["$key"]=1
        done <<< "$keys"
    done

    for key in "${!key_set[@]}"; do
        for env_file in "${env_files[@]}"; do
            [[ -f "$env_file" ]] || continue
            value=$(get_env_var "$key" "$env_file" nonempty) \
                || die "Cannot read $key from $env_file (exit $?); no log bundle was written."
            [[ -n "$value" ]] || continue
            # What: skips default placeholder secrets
            # Why: redacting placeholders clutters logs
            # From: Issue #782
            secret_value_is_placeholder "$value" && continue
            printf '%s\n' "$value"
        done
    # What: sorts secrets longest first
    # Why: a shorter value would corrupt a longer one
    # From: Issue #782
    done | sort -u | awk '{ print length, $0 }' | sort -k1,1nr | awk '{ sub(/^[^ ]+ /, ""); print }'
}

# What: replaces every secret value with [REDACTED]
# Why: plain substitution; base64 punctuation is safe
# From: Issue #1683 | PR #1858
logbundle_redact_stream() {
    local secrets_file="$1"
    local content="" secret
    # What: reads all input; the dot keeps trailing newlines
    # Why: a failed read must stop the bundle, not cut it
    # From: Issue #1683 | PR #1912
    content=$(cat && printf .) || die "Cannot read the log bundle input for redaction (exit $?)."
    content="${content%.}"
    if [[ -f "$secrets_file" ]]; then
        while IFS= read -r secret; do
            [[ -n "$secret" ]] || continue
            content="${content//"$secret"/[REDACTED]}"
        done < "$secrets_file"
    fi
    printf '%s' "$content"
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
printf '%s\n' 'IP_HTTP=192.0.2.10' 'KEA_CTRL_TOKEN=token-in-env-abc' > .env
printf '%s\n' 'export UI_AUTH_PASSWORD_HASH=hash-geheim-123' ' KEA_CTRL_TOKEN = token-local-456' > .env.local
printf 'services:\n  ui:\n    image: busybox\n    environment:\n      UI_AUTH_PASSWORD_HASH: ${UI_AUTH_PASSWORD_HASH:-}\n      KEA_CTRL_TOKEN: ${KEA_CTRL_TOKEN:-}\n' > docker-compose.yml
logbundle_collect_secret_values .env .env.local > secrets.txt
echo "--- gesammelte Secrets:"; cat secrets.txt
echo "--- compose-config.txt (Compose-Ausgabe durch logbundle_redact_stream):"
env -i PATH="$PATH" HOME="$HOME" docker compose --env-file .env --env-file .env.local config | logbundle_redact_stream secrets.txt | grep -E 'UI_AUTH|KEA_CTRL'
for f in .env .env.local; do echo "--- env/${f} (redact_env_file | redact_stream):"; logbundle_redact_env_file "$f" | logbundle_redact_stream secrets.txt; done
