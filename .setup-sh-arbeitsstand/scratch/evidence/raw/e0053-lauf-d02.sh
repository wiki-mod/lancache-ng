set -euo pipefail; die(){ echo "DIE: $*" >&2; exit 1; }; print_ok(){ :; }; print_warn(){ echo "WARN: $*"; }
managed_secret_env_keys(){ printf "%s\n" KEA_CTRL_TOKEN; }
install_missing_tools(){ :; }
_ENV_LOCK_WAIT=10

# What: true if the value starts with /
# Why: cache and Kea data dirs must be absolute paths
# From: Issue #1683 | PR #1858
is_absolute_path() {
    [[ -n "${1:-}" && "$1" == /* ]]
}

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

# What: true if the key has a non-placeholder value
# Why: setup overwrites placeholders, never real secrets
# From: Issue #1683 | PR #1858
env_key_has_usable_secret() {
    local key="$1" env_file="$2" value
    value=$(get_env_var "$key" "$env_file") || exit $?
    ! secret_value_is_placeholder "$value"
}

# What: output of one SOT generator command, one line
# Why: runtime.secret_generators; ci.sh runs the same row
# From: Issue #1683 | PR #1858
secret_generator_output() {
    local name="$1" kind="$2" rows row value
    local -a cmd
    rows=$(lancache_sot_list secret_generators runtime) || exit $?
    row=$(awk -v k="$kind" '$1 == k { print; exit }' <<< "$rows") \
        || die "Failed to read the generator of $kind (exit $?)."
    [[ -n "$row" ]] || die "Unknown secret generator for $name: $kind"
    read -ra cmd <<< "${row#"$kind "}"
    value=$("${cmd[@]}") || die "Failed to generate $name with ${cmd[0]} (exit $?)."
    printf '%s\n' "${value//$'\n'/}"
}

# What: generate_secret_value fails on any generator error
# Why: an empty secret must never be written
# From: Issue #1683 | PR #1858
generate_secret_value() {
    local name="$1" kind="$2" value chunk managed
    # What: only a key on managed_secret_env_keys is made
    # Why: an unlisted key would ship unredacted in bundles
    # From: Issue #1683 | PR #1858
    managed=$(managed_secret_env_keys)
    list_has "$name" "$managed" \
        || die "Secret $name is not in managed_secret_env_keys; add it there so log bundles redact it."

    case "$kind" in
        alnum20)
            # What: alnum20: letters, digits of base64_32
            # Why: a UI password a person can type
            # From: Issue #1683 | PR #1858
            value=""
            while (( ${#value} < 20 )); do
                chunk=$(secret_generator_output "$name" base64_32) || exit $?
                chunk="${chunk//[^A-Za-z0-9]/}"
                value+="$chunk"
            done
            value="${value:0:20}"
            ;;
        *)
            value=$(secret_generator_output "$name" "$kind") || exit $?
            ;;
    esac

    [[ -n "$value" ]] || die "Generated empty secret for $name."
    printf '%s\n' "$value"
}

# What: keeps a usable secret, else makes one (SOT owner $3)
# Why: one keep-or-make rule; placeholders are replaced
# From: Issue #1683 | PR #1858
get_or_generate_secret() {
    local key="$1" env_file="$2" owner="$3"

    if [[ -n "$env_file" ]] && env_key_has_usable_secret "$key" "$env_file"; then
        get_env_var "$key" "$env_file"
    else
        generate_managed_secret "$key" "$owner"
    fi
}

# What: dies on values with shell or .env metachars
# Why: Compose .env parsing would change the value
# From: Issue #1683 | PR #1858
validate_env_value() {
    local key="$1" value="$2"

    # What: empty values are accepted
    # Why: optional settings are written as empty strings
    # From: Issue #1683 | PR #1858
    [[ -z "$value" ]] && return 0

    env_value_is_safe "$value" && return 0
    # What: a secret key is named without its value
    # Why: the value would show on the terminal
    # From: Issue #1683 | PR #2017
    local shown=" Value: $value"
    ! env_key_is_secret "$key" || shown=""
    die "$key contains unsafe characters for .env. Cannot proceed.${shown}"
}

# What: the characters env_value_is_safe rejects, as text
# Why: messages name the same set the check uses
# From: Issue #1683 | PR #2017
ENV_UNSAFE_CHARS_TEXT="line break, \$, \`, \", ', \\ or #"

# What: true when $1 holds a line feed or carriage return
# Why: either one breaks a KEY=VALUE line of the .env
# From: Issue #1683 | PR #2017
has_line_break() {
    [[ "$1" == *$'\n'* || "$1" == *$'\r'* ]]
}

# What: false on a line break, shell or .env metachars
# Why: Compose .env parsing would change the value
# From: Issue #1683 | PR #1858
env_value_is_safe() {
    ! has_line_break "$1" || return 1
    case "$1" in
        *'$'* | *'`'* | *'"'* | *"'"* | *\\* | *'#'* ) return 1 ;;
    esac
    return 0
}

# What: runs a command under flock of <env file>.lock
# Why: the ui writes the same .env; one writer at a time
# From: Issue #1683 | PR #2017
with_env_lock() {
    local env_file="$1" fd rc=0
    shift
    # What: a nested call runs under the lock it holds
    # Why: a second flock of the same file would deadlock
    # From: Issue #1683 | PR #2017
    if [[ "${_ENV_LOCK_HELD:-}" = "$env_file" ]]; then
        "$@"
        return
    fi
    # What: both helpers read no stdin
    # Why: the caller's stdin holds the file to write
    # From: Issue #1683 | PR #2017
    install_missing_tools flock </dev/null
    [[ -n "${_ENV_LOCK_WAIT:-}" ]] || _ENV_LOCK_WAIT=$(prod_env_default ENV_LOCK_WAIT_SECONDS </dev/null) || exit $?
    exec {fd}>>"${env_file}.lock" || die "Cannot open ${env_file}.lock (exit $?)."
    if ! flock -w "$_ENV_LOCK_WAIT" "$fd"; then
        exec {fd}>&-
        die "$env_file stayed locked by another writer (the Admin UI) for ${_ENV_LOCK_WAIT}s; rerun setup.sh."
    fi
    _ENV_LOCK_HELD="$env_file"
    "$@" || rc=$?
    _ENV_LOCK_HELD=""
    exec {fd}>&-
    return "$rc"
}

# What: appends KEY=VALUE to an env file under the lock
# Why: one owner of the append and its explicit die
# From: Issue #1683 | PR #2017
append_env_line() {
    with_env_lock "$1" append_env_line_locked "$@"
}

# What: the append itself; with_env_lock holds the lock
# Why: errexit is ignored in tested subshells
# From: Issue #1683 | PR #2017
append_env_line_locked() {
    local env_file="$1" key="$2" value="$3" last="" lead=""
    # What: a missing final newline is added first
    # Why: a hand-edited end would else glue to the new line
    # From: Issue #1683
    if [[ -s "$env_file" ]]; then
        last=$(tail -c 1 -- "$env_file") || die "Failed to read the end of $env_file (exit $?)."
        [[ -z "$last" ]] || lead=$'\n'
    fi
    printf '%s%s=%s\n' "$lead" "$key" "$value" >> "$env_file" \
        || die "Failed to append $key to $env_file."
}

# What: rewrites KEY= lines of an env file (set or remove)
# Why: a failed awk must never truncate or mangle the file
# From: Issue #1683 | PR #1858
rewrite_env_key() {
    with_env_lock "$1" rewrite_env_key_locked "$@"
}

# What: the rewrite itself; with_env_lock holds the lock
# Why: read and replace must see no other writer between
# From: Issue #1683 | PR #2017
rewrite_env_key_locked() {
    local env_file="$1" key="$2" value="$3" mode="$4" out
    out=$(ENV_KEY="$key" ENV_VALUE="$value" ENV_MODE="$mode" awk -F= '
        $1 == ENVIRON["ENV_KEY"] {
            if (ENVIRON["ENV_MODE"] == "set" && !seen) print ENVIRON["ENV_KEY"] "=" ENVIRON["ENV_VALUE"]
            seen = 1
            next
        }
        { print }' "$env_file" && printf x) \
        || die "Failed to rewrite $key in $env_file (exit $?); it was not changed."
    # What: a failed write ends the run in any context
    # Why: if/|| turn set -e off; a bare rc gets lost
    # From: Issue #1683 | PR #1858
    printf '%s' "${out%x}" | write_file_atomically "$env_file" \
        || die "Failed to write $key into $env_file (exit $?)."
}

# What: warns when <file>.local also sets the key
# Why: its value wins; the write alone changes nothing
# From: Issue #1683 | PR #2017
warn_env_key_overridden() {
    local key="$1" env_file="$2"
    env_raw_assignments "$key" "$env_file.local" exists only || return 0
    print_warn "$key is also set in $env_file.local, which wins over $env_file; remove it there to use the value of $env_file." >&2
}

# What: sets KEY=VALUE after validating its characters
# Why: the write is set_env_assignment's; one writer
# From: Issue #1683 | PR #1858
set_env_key() {
    local key="$1" value="$2" env_file="$3"
    validate_env_value "$key" "$value"
    set_env_assignment "$key" "$value" "$env_file"
}

# What: dies on a bad .env key or a line break in a value
# Why: one owner of the raw-assignment check
# From: Issue #1683 | PR #1858
validate_env_assignment() {
    local key="$1" assignment_value="$2"
    case "$key" in
        ""|*[!A-Za-z0-9_]*|[0-9]*)
            die "Invalid .env key: $key"
            ;;
    esac
    ! has_line_break "$assignment_value" \
        || die "$key contains a line break and cannot be copied into .env."
}

# What: writes KEY=raw value: one line stays for the key
# Why: raw values may contain ${VAR} interpolation
# From: Issue #1683 | PR #1858
set_env_assignment() {
    local key="$1" assignment_value="$2" env_file="$3"
    validate_env_assignment "$key" "$assignment_value"

    if env_raw_assignments "$key" "$env_file" exists only; then
        rewrite_env_key "$env_file" "$key" "$assignment_value" set
    else
        append_env_line "$env_file" "$key" "$assignment_value"
    fi
    warn_env_key_overridden "$key" "$env_file"
}

# What: fills an absent or empty key from $4 or key $5
# Why: one rule for defaults and renamed keys on update
# From: Issue #1683 | PR #1858
env_key_fill() {
    local key="$1" env_file="$2" when="$3" value="$4" source="${5:-}" existing
    validate_env_value "$key" "$value"
    # What: "absent" keeps any line, even an empty one
    # Why: an empty value keeps Compose's fallback alive
    # From: Issue #1683 | PR #1858
    if [[ "$when" = absent ]] && env_raw_assignments "$key" "$env_file" exists only; then
        return 0
    fi
    # What: "empty" keeps a non-empty value as the one line
    # Why: Compose interpolation and duplicates converge
    # From: Issue #1683 | PR #1858
    if [[ "$when" = empty ]]; then
        existing=$(env_raw_assignments "$key" "$env_file" nonempty) || exit $?
        if [[ -n "$existing" ]]; then
            set_env_assignment "$key" "$existing" "$env_file"
            return 0
        fi
    fi
    if [[ -n "$source" ]]; then
        # What: a renamed key takes the old key's raw text
        # Why: quoting and ${VAR} survive; no empty key
        # From: Issue #1683 | PR #1858
        existing=$(env_raw_assignments "$source" "$env_file" nonempty) || exit $?
        if [[ -n "$existing" ]]; then
            set_env_assignment "$key" "$existing" "$env_file"
        elif [[ -n "$value" ]] || env_raw_assignments "$key" "$env_file" exists only; then
            set_env_key "$key" "$value" "$env_file"
        fi
        return 0
    fi
    set_env_assignment "$key" "$value" "$env_file"
}

# What: renamed .env keys: add, move, or read (no write)
# Why: add keeps a rollback's old compose working
# From: Issue #1683 | PR #1912
env_key_or_old_name() {
    local env_file="$1" mode="$2" pair value file
    for pair in IP_HTTP:IP_STANDARD IP_HTTPS:IP_SSL HTTPS_ENABLED:SSL_ENABLED \
        PDNS_DIR:PDNS_STANDARD_DIR; do
        # What: "read KEY": KEY, else its old name; no write
        # Why: an old install's .env must stay as it is
        # From: Issue #1683 | PR #1912
        if [[ "$mode" = read ]]; then
            [[ "${pair%%:*}" = "$3" ]] || continue
            value=$(get_env_var "$3" "$env_file") || exit $?
            [[ -n "$value" ]] || value=$(get_env_var "${pair#*:}" "$env_file") || exit $?
            printf '%s\n' "$value"
            return 0
        fi
        # What: <env>.local is renamed in place as well
        # Why: compose lets the later file win
        # From: Issue #1683 | PR #2017
        for file in "$env_file" "$env_file.local"; do
            [[ "$file" = "$env_file" || -f "$file" ]] || continue
            env_key_fill "${pair%%:*}" "$file" absent "" "${pair#*:}"
            [[ "$mode" = add ]] || remove_env_key "${pair#*:}" "$file"
        done
    done
}

# What: sets strict proxy mode to default if no allowlist
# Why: no allowlist means no strict policy to preserve
# From: Issue #563 | PR #572
migrate_proxy_security_mode_for_update() {
    local env_file="$1" proxy_security_mode proxy_allowed_client_cidrs default_mode

    proxy_security_mode=$(get_env_var PROXY_SECURITY_MODE "$env_file") || exit $?
    default_mode=$(prod_env_default PROXY_SECURITY_MODE) || exit $?
    proxy_allowed_client_cidrs=$(get_env_var PROXY_ALLOWED_CLIENT_CIDRS "$env_file") || exit $?

    if [[ "$proxy_security_mode" = "strict" && -z "$proxy_allowed_client_cidrs" ]]; then
        set_env_key PROXY_SECURITY_MODE "$default_mode" "$env_file"
        print_ok "Migrated legacy PROXY_SECURITY_MODE=strict without PROXY_ALLOWED_CLIENT_CIDRS to $default_mode"
    fi
}

# What: a stored DHCP_MODE gets the answer spelling
# Why: the ui accepts only the SOT words
# From: Issue #1683 | PR #1980
migrate_dhcp_mode_for_update() {
    local env_file="$1" mode normalized
    mode=$(get_env_var DHCP_MODE "$env_file") || exit $?
    normalized=$(dhcp_mode_normalized "$mode") || exit $?
    if [[ "$normalized" != "$mode" ]] && is_valid_dhcp_mode "$normalized"; then
        set_env_key DHCP_MODE "$normalized" "$env_file"
        print_ok "Migrated legacy DHCP_MODE=$mode to $normalized"
    fi
}

# What: fixed pre-v0.1 state paths, used for migration
# Why: backup, update and restore must find legacy data
# From: Issue #1683 | PR #1858
readonly LEGACY_STATE_ROOT="/srv/lancache"
readonly -a LEGACY_STATE_CHILDREN=(cache pdns pdns-ssl pdns-filter-state kea nats nats-conf)
# What: the PowerDNS data folder name of 1.x installs
# Why: legacy move and PDNS_DIR rename read one name
# From: Issue #1683 | PR #2020
readonly LEGACY_PDNS_SUBDIR=pdns-standard

# What: the legacy path of state child $1, or the root
# Why: one place joins root and child; pdns differs
# From: Issue #1683 | PR #2017
legacy_state_path() {
    local child="${1:-}"

    # What: old installs keep PowerDNS data in pdns-standard
    # Why: the move must find the data where 1.x wrote it
    # From: Issue #1683 | PR #1912
    [[ "$child" != pdns ]] || child=$LEGACY_PDNS_SUBDIR
    if [[ -n "$child" ]]; then
        printf '%s/%s\n' "$LEGACY_STATE_ROOT" "$child"
    else
        printf '%s\n' "$LEGACY_STATE_ROOT"
    fi
}

# What: true if a known pre-v0.1 state subdirectory exists
# Why: an unrelated /srv/lancache dir is not legacy state
# From: Issue #1683 | PR #1858
legacy_state_root_has_known_children() {
    local child

    for child in "${LEGACY_STATE_CHILDREN[@]}"; do
        [[ -d "$(legacy_state_path "$child")" ]] && return 0
    done
    return 1
}

# What: legacy path if it holds legacy state, else default
# Why: the root counts by known children, a dir if present
# From: Issue #1683 | PR #1858
legacy_dir_or_default() {
    local legacy_dir="$1" default_dir="$2" held=0

    if [[ "$legacy_dir" = "$(legacy_state_path)" ]]; then
        ! legacy_state_root_has_known_children || held=1
    elif [[ -d "$legacy_dir" ]]; then
        held=1
    fi
    if [[ "$held" = 1 ]]; then
        printf '%s\n' "$legacy_dir"
    else
        printf '%s\n' "$default_dir"
    fi
}

# What: reconciles a per-service directory override
# Why: overrides matching the derived default are dropped
# From: Issue #1683 | PR #1858
set_optional_env_path_override_if_needed() {
    local key="$1" desired_path="$2" derived_path="$3" env_file="$4"
    local existing_assignment

    existing_assignment=$(env_raw_assignments "$key" "$env_file" nonempty) || exit $?
    if [[ -n "$existing_assignment" ]]; then
        if [[ "$existing_assignment" = "$derived_path" ]]; then
            remove_env_key "$key" "$env_file"
            return 0
        elif [[ "$existing_assignment" == *'$'* ]] || is_absolute_path "$existing_assignment"; then
            set_env_assignment "$key" "$existing_assignment" "$env_file"
            return 0
        fi
        # What: a broken value (e.g. 50) is dropped as unset
        # Why: one run converges; a rerun changes nothing
        # From: Issue #1683 | PR #1858
        remove_env_key "$key" "$env_file"
    fi

    # What: leaves optional keys absent at the derived root
    # Why: a later LANCACHE_STATE_DIR change still applies
    # From: Issue #1683 | PR #1858
    [[ "$desired_path" = "$derived_path" ]] && return 0
    set_env_key "$key" "$desired_path" "$env_file"
}

# What: deletes every assignment of the key
# Why: a missing key is a no-op
# From: Issue #1683 | PR #1858
remove_env_key() {
    local key="$1" env_file="$2"

    env_raw_assignments "$key" "$env_file" exists only || return 0
    rewrite_env_key "$env_file" "$key" "" remove
    warn_env_key_overridden "$key" "$env_file"
}

# What: writes stdin via a same-dir temp file and a rename
# Why: a torn write or a stray temp file must never remain
# From: Issue #1683 | PR #1858
write_file_atomically() (
    target="$1"
    shift
    mode=""
    if [[ $# -gt 0 && "$1" != "--" ]]; then
        mode="$1"
        shift
    fi
    [[ "${1:-}" != "--" ]] || shift
    dir=$(dirname "$target")
    tmp=$(mktemp "$dir/.$(basename "$target").tmp.XXXXXX") \
        || die "Failed to create a temporary file in $dir (exit $?)."
    trap 'rm -f -- "$tmp"' EXIT
    # What: mode $2, if given, is set on the file
    # Why: files that others read name their own mode
    # From: Issue #1683 | PR #2017
    if [[ -n "$mode" ]]; then
        chmod "$mode" "$tmp" || die "Failed to set mode $mode on $tmp (exit $?)."
    # What: an existing file keeps its owner and mode
    # Why: env files hold tokens and may be locked to 0600
    # From: Issue #1683 | PR #1858
    elif [[ -f "$target" ]]; then
        chown --reference="$target" "$tmp" || die "Failed to preserve the owner of $target (exit $?)."
        chmod --reference="$target" "$tmp" || die "Failed to preserve the mode of $target (exit $?)."
    else
        chmod 0600 "$tmp" || die "Failed to restrict $tmp (exit $?)."
    fi
    # What: a command after "--" writes the content
    # Why: if it fails the target stays as it was
    # From: Issue #1683 | PR #2017
    if [[ $# -gt 0 ]]; then
        "$@" > "$tmp" || die "Failed to produce the content of $target (exit $?); it was not changed."
    else
        cat > "$tmp" || die "Failed to write the temporary file for $target (exit $?)."
    fi
    mv -- "$tmp" "$target" || die "Failed to replace $target (exit $?)."
)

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

# What: true for integers above zero, base-10 forced
# Why: ask_checked takes a check with one argument
# From: Issue #1683 | PR #1858
is_positive_integer() {
    uint_in_range "${1:-}" 1
}
printf '%s\n' 'IP_HTTP=192.0.2.10' 'CACHE_MEM_MB=' > .env
printf '%s\n' 'CACHE_MEM_MB=999' 'DNS_DATA_DIR=/srv/probe' > .env.local
cp .env .env.vorher
env_key_fill CACHE_MEM_MB .env empty 500
set_optional_env_path_override_if_needed DNS_DATA_DIR /var/lib/x/dns /var/lib/x/dns .env
echo "--- .env vorher:"; cat .env.vorher; echo "--- .env nachher:"; cat .env; echo "--- .env.local:"; cat .env.local
