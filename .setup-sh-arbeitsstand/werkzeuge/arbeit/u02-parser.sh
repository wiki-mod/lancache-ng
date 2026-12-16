# What: names stack_compose removes from compose's env
# Why: compose takes these from .env; readers must too
# From: Issue #1683
STACK_COMPOSE_UNSET_NAMES=(LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX LANCACHE_IMAGE_CHANNEL LANCACHE_IMAGE_TAG)

# What: the process value compose would see for name $1
# Why: compose lets the process env win over env files
# From: Issue #1683
# Sets _ENV_P_PROC; returns 1 when the process has no such name.
_env_process_value() {
    local name="$1" attrs
    [[ "$name" =~ ^[A-Za-z_][A-Za-z0-9_]*$ && -v "$name" ]] || return 1
    attrs="${!name@a}"
    [[ "$attrs" == *x* ]] || return 1
    ! list_has "$name" "${STACK_COMPOSE_UNSET_NAMES[@]}" || return 1
    _ENV_P_PROC="${!name}"
}

# What: value of $1 for interpolation: process, then file
# Why: compose's lookup order inside an env file
# From: Issue #1683
# Sets _ENV_P_LOOKUP; returns 1 when the name is unset.
_env_lookup() {
    _ENV_P_LOOKUP=""
    if _env_process_value "$1"; then
        _ENV_P_LOOKUP="$_ENV_P_PROC"
        return 0
    fi
    [[ -v "_ENV_P_MAP[$1]" ]] || return 1
    _ENV_P_LOOKUP="${_ENV_P_MAP[$1]}"
}

# What: expands $$, $NAME and ${NAME[op word]} like compose
# Why: compose interpolates unquoted and "..." values
# From: Issue #1683
# Sets _ENV_P_VALUE_OUT; returns 1 where compose fails.
_env_interpolate() {
    local text="$1" out="" name op word value set depth i c
    while [[ "$text" == *'$'* ]]; do
        out+="${text%%\$*}"
        text="${text#*\$}"
        case "$text" in
            '$'*)
                out+='$'
                text="${text:1}"
                ;;
            [A-Za-z_]*)
                [[ "$text" =~ ^[A-Za-z_][A-Za-z0-9_]* ]]
                name="${BASH_REMATCH[0]}"
                text="${text:${#name}}"
                _env_lookup "$name" || true
                out+="$_ENV_P_LOOKUP"
                ;;
            '{'*)
                # What: the closing brace counted like compose
                # Why: a default may hold ${...} itself
                # From: Issue #1683
                depth=0 i=0
                while (( i < ${#text} )); do
                    c="${text:i:1}"
                    if [[ "$c" = '}' ]]; then
                        depth=$((depth - 1))
                        (( depth != 0 )) || break
                    fi
                    if [[ "$c" = '{' ]]; then
                        depth=$((depth + 1))
                        i=$((i + 1))
                    fi
                    i=$((i + 1))
                done
                (( i < ${#text} )) || return 1
                [[ "${text:1:i-1}" =~ ^([A-Za-z_][A-Za-z0-9_]*)((:?[-+?])(.*))?$ ]] || return 1
                name="${BASH_REMATCH[1]}" op="${BASH_REMATCH[3]}" word="${BASH_REMATCH[4]}"
                text="${text:i+1}"
                set=1
                _env_lookup "$name" || set=0
                value="$_ENV_P_LOOKUP"
                case "$op" in
                    :-|-)
                        if [[ "$set" = 0 || ( "$op" = :- && -z "$value" ) ]]; then
                            _env_interpolate "$word" || return 1
                            value="$_ENV_P_VALUE_OUT"
                        fi
                        ;;
                    :+|+)
                        if [[ "$set" = 1 && ( "$op" = + || -n "$value" ) ]]; then
                            _env_interpolate "$word" || return 1
                            value="$_ENV_P_VALUE_OUT"
                        fi
                        ;;
                    :\?|\?)
                        [[ "$set" = 1 && ( "$op" = \? || -n "$value" ) ]] || return 1
                        ;;
                    *) ;;
                esac
                out+="$value"
                ;;
            *)
                out+='$'
                ;;
        esac
    done
    _ENV_P_VALUE_OUT="$out$text"
}

# What: \n, \t, \", \\, \$ and \0nnn in a "..." value
# Why: compose expands these escapes before interpolation
# From: Issue #1683
_env_unescape() {
    local text="$1" out="" c
    while [[ "$text" == *'\'* ]]; do
        out+="${text%%\\*}"
        text="${text#*\\}"
        c="${text:0:1}"
        case "$c" in
            a) out+=$'\a' ;; b) out+=$'\b' ;; f) out+=$'\f' ;; n) out+=$'\n' ;;
            r) out+=$'\r' ;; t) out+=$'\t' ;; v) out+=$'\v' ;; '"') out+='"' ;;
            '\') out+='\' ;; '$') out+='$$' ;;
            0)
                if [[ "$text" =~ ^0([0-3][0-7]{2}) ]]; then
                    printf -v c '%b' "\\0${BASH_REMATCH[1]}"
                    out+="$c"
                    text="${text:3}"
                elif [[ "$text" =~ ^0([0-9]{0,3}) ]]; then
                    out+="\\${BASH_REMATCH[1]}"
                    text="${text:${#BASH_REMATCH[1]}}"
                fi
                ;;
            *) out+="\\$c" ;;
        esac
        text="${text:1}"
    done
    _ENV_P_VALUE_OUT="$out$text"
}

# What: parses env file $1 the way Docker Compose does
# Why: one reader; setup.sh decides on the stack's values
# From: Issue #1683
# Fills _ENV_P_KEY/_RAW/_VALUE/_FIRST/_LAST/_SET per statement
# and _ENV_P_MAP (key -> value); _ENV_P_ERROR on failure.
# $2 non-empty keeps _ENV_P_MAP: a later file sees the earlier.
env_file_parse() {
    local LC_ALL=C
    local file="$1" keep_map="${2:-}" src n=0 total key c i quote raw chars value first esc bad
    local -a lines=()
    _ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_VALUE=() _ENV_P_FIRST=() _ENV_P_LAST=() _ENV_P_SET=() _ENV_P_ERROR=""
    [[ -n "$keep_map" ]] || { unset _ENV_P_MAP; declare -gA _ENV_P_MAP=(); }
    mapfile -t lines < "$file" || { _ENV_P_ERROR="cannot read the file"; return 1; }
    total=${#lines[@]}
    (( total == 0 )) || lines[0]="${lines[0]#$'\xef\xbb\xbf'}"
    src=""
    while :; do
        # What: skips blanks and # comment lines
        # Why: compose's getStatementStart
        # From: Issue #1683
        src="${src#"${src%%[![:space:]]*}"}"
        if [[ -z "$src" || "$src" == '#'* ]]; then
            (( n < total )) || return 0
            src="${lines[n]}"
            n=$((n + 1))
            continue
        fi
        first="$n"
        if [[ "$src" =~ ^export[[:space:]]+ ]]; then
            src="${src:${#BASH_REMATCH[0]}}"
        fi
        # What: the key ends at =, : or the line end
        # Why: compose accepts KEY: value and a bare KEY
        # From: Issue #1683
        key="${src%%[=:]*}"
        bad="${key//[A-Za-z0-9_.\[\]$' \t\v\f\r-']/}"
        bad="${bad%%[$'\x80'-$'\xff']*}"
        if [[ -n "$bad" ]]; then
            _ENV_P_ERROR="line $n: unexpected character \"${bad:0:1}\" in variable name \"$src\""
            return 1
        fi
        c="${src:${#key}:1}"
        src="${src:${#key}+1}"
        key="${key%"${key##*[![:space:]]}"}"
        [[ -n "$key" ]] || { _ENV_P_ERROR="line $n: key cannot be empty"; return 1; }
        [[ "$key" != *[[:space:]]* ]] || { _ENV_P_ERROR="line $n: key cannot contain a space"; return 1; }
        if [[ -z "$c" ]]; then
            # What: a bare KEY takes the process value, if any
            # Why: compose inherits it; no value, no key
            # From: Issue #1683
            _ENV_P_KEY+=("$key") _ENV_P_RAW+=("") _ENV_P_FIRST+=("$first") _ENV_P_LAST+=("$n") _ENV_P_SET+=(0)
            if _env_process_value "$key"; then
                _ENV_P_VALUE+=("$_ENV_P_PROC")
                _ENV_P_MAP[$key]="$_ENV_P_PROC"
            else
                _ENV_P_VALUE+=("")
            fi
            src=""
            continue
        fi
        src="${src#"${src%%[!$' \t\v\f\r']*}"}"
        quote="${src:0:1}"
        if [[ "$quote" != [\"\'] ]]; then
            raw="${src%% \#*}"
            raw="${raw%"${raw##*[![:space:]]}"}"
            src=""
            _env_interpolate "$raw" || { _ENV_P_ERROR="line $n: invalid interpolation in $key"; return 1; }
            _ENV_P_KEY+=("$key") _ENV_P_RAW+=("$raw") _ENV_P_VALUE+=("$_ENV_P_VALUE_OUT") _ENV_P_FIRST+=("$first")
            _ENV_P_LAST+=("$n") _ENV_P_SET+=(1)
            _ENV_P_MAP[$key]="$_ENV_P_VALUE_OUT"
            continue
        fi
        # What: a quoted value ends at its unescaped quote
        # Why: it may span lines; \<quote> keeps the quote
        # From: Issue #1683
        chars="" esc=0 i=1
        while :; do
            if (( i >= ${#src} )); then
                if (( n >= total )); then
                    _ENV_P_ERROR="line $first: unterminated quoted value of $key"
                    return 1
                fi
                src+=$'\n'"${lines[n]}"
                n=$((n + 1))
            fi
            c="${src:i:1}"
            if [[ "$c" != "$quote" ]]; then
                if [[ "$esc" = 0 && "$c" = '\' ]]; then
                    esc=1
                else
                    [[ "$esc" = 0 ]] || chars+='\'
                    esc=0
                    chars+="$c"
                fi
            elif [[ "$esc" = 1 ]]; then
                esc=0
                chars+="$c"
            else
                break
            fi
            i=$((i + 1))
        done
        raw="${src:0:i+1}"
        src="${src:i+1}"
        value="$chars"
        if [[ "$quote" = '"' ]]; then
            _env_unescape "$value"
            _env_interpolate "$_ENV_P_VALUE_OUT" || { _ENV_P_ERROR="line $first: invalid interpolation in $key"; return 1; }
            value="$_ENV_P_VALUE_OUT"
        fi
        _ENV_P_KEY+=("$key") _ENV_P_RAW+=("$raw") _ENV_P_VALUE+=("$value") _ENV_P_FIRST+=("$first")
        _ENV_P_LAST+=("$n") _ENV_P_SET+=(1)
        _ENV_P_MAP[$key]="$value"
    done
}
