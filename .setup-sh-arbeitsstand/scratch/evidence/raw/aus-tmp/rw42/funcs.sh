print_step() { printf "\n${BOLD}${CYAN}▶ %s${RESET}\n" "$*"; }
print_ok()   { printf "  ${GREEN}✓${RESET} %s\n" "$*"; }
print_warn() { printf "  ${YELLOW}⚠${RESET} %s\n" "$*"; }
print_error(){ printf "  ${RED}✗${RESET} %s\n" "$*" >&2; }
print_skip() { printf "  ${YELLOW}↷${RESET} SKIP: %s\n" "$*" >&2; }
die()        { print_error "$*"; exit 1; }

# What: prints a rule of $1 frame characters
# Why: both frames draw their lines one way; no locale
# From: Issue #1683 | PR #2017
rule_line() {
    local rule
    printf -v rule '%*s' "$1" ''
    printf '%s\n' "${rule// /═}"
}
print_title_box() {
    local title="$1" inner=39 rule pad
    (( ${#title} + 18 <= inner )) || inner=$(( ${#title} + 18 ))
    pad=$(( inner - 16 - ${#title} ))
    rule=$(rule_line "$inner")
    printf '\n%s╔%s╗%s\n' "${BOLD}" "$rule" "${RESET}"
    printf '%s║  LanCache-NG — %s%*s║%s\n' "${BOLD}" "$title" "$pad" '' "${RESET}"
    printf '%s╚%s╝%s\n\n' "${BOLD}" "$rule" "${RESET}"
}
print_result_banner() {
    local colour="$1" text="$2" rule
    rule=$(rule_line 50)
    printf '\n%s%s%s%s\n' "${BOLD}" "${GREEN}" "$rule" "${RESET}"
    printf '%s%s  %s%s\n' "${BOLD}" "$colour" "$text" "${RESET}"
    printf '%s%s%s%s\n\n' "${BOLD}" "${GREEN}" "$rule" "${RESET}"
}
list_items_into() {
    local -n _items_ref="$1"
    local _items_text="${2//,/ }"
    read -ra _items_ref <<< "${_items_text//$'\n'/ }"
}
lines_joined() {
    local sep="$1" out="" line first=1
    while IFS= read -r line; do
        if (( first )); then
            out="$line" first=0
        else
            out+="${sep}${line}"
        fi
    done <<< "$2"
    printf '%s\n' "$out"
}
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
utc_stamp() {
    local format='+%Y%m%dT%H%M%SZ'
    [[ "${1:-name}" = name ]] || format='+%Y-%m-%dT%H:%M:%SZ'
    date -u "$format" || die "date failed (exit $?)."
}
wizard_introspect_record_prompt() {
    local prompt="$1" default="$2" line="" answered=0
    printf 'PROMPT\t%s\t%s\n' "$prompt" "$default"
    # What: an unterminated last line still counts
    # Why: read fails at EOF even when it read text
    # From: Issue #1683 | PR #1858
    if [[ -n "$WIZARD_INTROSPECT_ANSWERS_FD" ]] \
        && { IFS= read -r line <&"$WIZARD_INTROSPECT_ANSWERS_FD" || [[ -n "$line" ]]; }; then
        answered=1
    fi
    # What: a re-asked prompt without a new answer fails
    # Why: a rejected default never changes; no endless walk
    # From: Issue #1683 | PR #1858
    [[ "$answered" = 1 || "$prompt" != "$WIZARD_INTROSPECT_LAST_PROMPT" ]] \
        || die "list-prompts: '$prompt' rejected its answer; add a valid one to the answers file."
    WIZARD_INTROSPECT_LAST_PROMPT="$prompt"
    REPLY="${line:-$default}"
}
terminal_available() {
    { : < /dev/tty; } 2>/dev/null
}
ask() {
    local prompt="$1" default="${2:-}"
    if [[ "$WIZARD_INTROSPECT_MODE" = "1" ]]; then
        wizard_introspect_record_prompt "$prompt" "$default"
        return
    fi
    local tty_fd
    # What: no terminal stops setup.sh with a clear error
    # Why: a failed tty read must not take the default
    # From: Issue #1683 | PR #1858
    terminal_available \
        || die "setup.sh needs a terminal to ask '$prompt'; run it in an interactive shell (for SSH: ssh -t)."
    exec {tty_fd}< /dev/tty || die "Failed to open /dev/tty to ask '$prompt' (exit $?)."
    printf '  %s%s%s [%s]: ' "${BOLD}" "$prompt" "${RESET}" "$default"
    local read_rc=0
    read -r REPLY <&"$tty_fd" || read_rc=$?
    exec {tty_fd}<&-
    # What: input that ends without an answer stops setup
    # Why: set -e would else end the run without a word
    # From: Issue #1683
    [[ "$read_rc" -eq 0 || -n "$REPLY" ]] \
        || die "No answer to '$prompt': the input ended (Ctrl-D?). setup.sh stops here; run it again to go on."
    REPLY="${REPLY:-$default}"
}
ask_checked() {
    local -n _ask_checked_ref="$1"
    local prompt="$2" default="$3" check="$4" error="$5" optional="${6:-0}" normalize="${7:-}" retry_default="$3"
    local reason reason_file
    shift $(( $# < 7 ? $# : 7 ))
    [[ "$optional" != 1 ]] || retry_default=""
    # What: a failed check may print its reason to stdout
    # Why: the error names it; the check runs in this shell
    # From: Issue #1683 | PR #2017
    reason_file=$(mktemp) || die "Cannot create a temporary file (exit $?)."
    ask "$prompt" "$default"
    while true; do
        _ask_checked_ref="$REPLY"
        # What: function $7 reshapes the answer first
        # Why: it is checked and stored in that one form
        # From: Issue #1683 | PR #2017
        [[ -z "$normalize" ]] || _ask_checked_ref=$("$normalize" "$REPLY") || exit $?
        [[ "$optional" = 1 && -z "$_ask_checked_ref" ]] && break
        "$check" "$_ask_checked_ref" "$@" > "$reason_file" && break
        reason=$(<"$reason_file")
        print_error "${error}: ${reason:-$_ask_checked_ref}"
        ask "$prompt" "$retry_default"
    done
    rm -f -- "$reason_file" || print_error "Failed to remove $reason_file (exit $?)."
}
_list_answer_ok() {
    local text="$1" label="$2" none_word="$3" optional="$4" check="$5" entry key problem=""
    local -a items=() seen=()
    shift 5
    [[ -n "$none_word" && "${text,,}" = "$none_word" ]] || list_items_into items "$text"
    (( ${#items[@]} > 0 || optional == 1 )) || problem="enter at least one ${label}"
    for entry in "${items[@]}"; do
        [[ -z "$problem" ]] || break
        problem=$("$check" "$entry" "$@") || exit $?
        # What: the same value twice is refused
        # Why: a list names each server or domain once
        # From: Issue #1683
        key=$(dns_name_normalized "$entry")
        [[ -n "$problem" ]] || ! list_has "$key" "${seen[@]}" || problem="'${entry}' is listed twice"
        seen+=("$key")
    done
    [[ -z "$problem" ]] && return 0
    printf '%s\n' "$problem"
    return 1
}
ask_list() {
    local optional=0 none_word="" answer
    while [[ "${1:-}" = --* ]]; do
        case "$1" in
            --optional) optional=1; shift ;;
            --none) none_word="$2"; optional=1; shift 2 ;;
            *) die "ask_list: unknown option $1" ;;
        esac
    done
    local -n _ask_list_ref="$1"
    local prompt="$2" default="$3" label="$4" check="$5"
    shift 5
    ask_checked answer "$prompt" "$default" _list_answer_ok "Invalid ${label}" 0 "" \
        "$label" "$none_word" "$optional" "$check" "$@"
    _ask_list_ref=()
    [[ -n "$none_word" && "${answer,,}" = "$none_word" ]] || list_items_into _ask_list_ref "$answer"
}
yn_default() {
    local value
    value=$(prod_env_default "$1") || exit $?
    case "$value" in
        1|true) printf 'Y\n' ;;
        0|false) printf 'N\n' ;;
        *) die "The SOT default of $1 is '$value', not 0/1 or true/false." ;;
    esac
}
require_root() {
    [[ "$(id -u)" = "0" ]] || die "This command must be run as root (sudo ./setup.sh $1)."
}
require_value() {
    local option="$1" value="${2:-}"
    if [[ -z "$value" || "$value" == --* ]]; then
        die "${option} requires a value"
    fi
}
is_valid_ipv4() {
    local ip="$1"
    local octet='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'
    [[ "$ip" =~ ^${octet}\.${octet}\.${octet}\.${octet}$ ]]
}
uint_in_range() {
    local value="${1:-}" min="$2" max="${3:-999999999999999999}" n
    [[ "$value" =~ ^[0-9]+$ ]] || return 1
    n="${value#"${value%%[!0]*}"}"
    n="${n:-0}"
    (( ${#n} <= ${#max} )) && (( 10#$n >= min && 10#$n <= 10#$max ))
}
is_positive_integer() {
    uint_in_range "${1:-}" 1
}
is_absolute_path() {
    [[ -n "${1:-}" && "$1" == /* ]]
}
is_dnsmasq_subnet_start() {
    local ip="$1"

    is_valid_ipv4 "$ip" && [[ "$ip" == *".0" ]]
}
is_valid_dhcp_proxy_interface() {
    [[ "${1:-}" =~ ^[A-Za-z0-9._-]{1,64}$ ]]
}
is_valid_dns_name() {
    local domain="${1:-}"
    [[ -n "$domain" && "${#domain}" -le 253 ]] || return 1
    local label
    local -a labels
    IFS='.' read -r -a labels <<< "$domain"
    for label in "${labels[@]}"; do
        [[ "$label" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] || return 1
    done
}
dns_name_normalized() {
    local name="${1,,}"
    printf '%s\n' "${name%.}"
}
is_valid_dhcp_ntp_server() {
    local entry="${1:-}"
    is_valid_ipv4 "$entry" && return 0
    [[ "$entry" =~ ^[0-9.]+$ ]] && return 1
    is_valid_dns_name "$entry"
}
is_valid_dhcp_ntp_list() {
    local entry
    local -a entries
    list_items_into entries "${1:-}"
    for entry in "${entries[@]}"; do
        entry="${entry//[[:space:]]/}"
        [[ -z "$entry" ]] || is_valid_dhcp_ntp_server "$entry" || return 1
    done
}
is_valid_ipv6() {
    local _v6_form
    [[ "${1:-}" == *:* ]] && ip_value_form "$1" _v6_form
}
ipv4_cidr_split() {
    local -n _cidr_net_ref="$2" _cidr_bits_ref="$3"
    [[ "$1" == */* ]] || return 1
    _cidr_net_ref="${1%/*}" _cidr_bits_ref="${1#*/}"
    is_valid_ipv4 "$_cidr_net_ref" && [[ "$_cidr_bits_ref" =~ ^(0|[1-9][0-9]?)$ ]] \
        && (( _cidr_bits_ref <= 32 ))
}
ip_value_form() {
    local -n _ipv_form_ref="$2"
    local _ipv_ip="${1:-}" _ipv_v4 _ipv_head _ipv_tail _ipv_g _ipv_n _ipv_fill _ipv_out="" _ipv_hi _ipv_lo
    local -a _ipv_parts=() _ipv_hg=() _ipv_tg=() _ipv_oct=()
    if is_valid_ipv4 "$_ipv_ip"; then
        _ipv_form_ref="$_ipv_ip"
        return 0
    fi
    [[ "$_ipv_ip" == *:* && "$_ipv_ip" =~ ^[0-9A-Fa-f:.]+$ && "$_ipv_ip" != *:::* ]] || return 1
    [[ ( "$_ipv_ip" != :* || "$_ipv_ip" == ::* ) && ( "$_ipv_ip" != *: || "$_ipv_ip" == *:: ) ]] || return 1
    # What: a dotted IPv4 tail is the last two groups
    # Why: ::ffff:192.0.2.1 is an IPv6 address too
    # From: Issue #1918
    if [[ "${_ipv_ip##*:}" == *.* ]]; then
        _ipv_v4="${_ipv_ip##*:}"
        is_valid_ipv4 "$_ipv_v4" || return 1
        IFS=. read -r -a _ipv_oct <<< "$_ipv_v4"
        _ipv_ip="${_ipv_ip%:*}:$(printf '%x:%x' $(( _ipv_oct[0] * 256 + _ipv_oct[1] )) $(( _ipv_oct[2] * 256 + _ipv_oct[3] )))"
    fi
    if [[ "$_ipv_ip" == *::* ]]; then
        _ipv_head="${_ipv_ip%%::*}" _ipv_tail="${_ipv_ip#*::}"
        [[ "$_ipv_tail" != *::* ]] || return 1
        [[ -z "$_ipv_head" ]] || IFS=: read -r -a _ipv_hg <<< "$_ipv_head"
        [[ -z "$_ipv_tail" ]] || IFS=: read -r -a _ipv_tg <<< "$_ipv_tail"
        _ipv_fill=$(( 8 - ${#_ipv_hg[@]} - ${#_ipv_tg[@]} ))
        (( _ipv_fill >= 1 )) || return 1
        _ipv_parts=("${_ipv_hg[@]}")
        for (( _ipv_n = 0; _ipv_n < _ipv_fill; _ipv_n++ )); do _ipv_parts+=(0); done
        _ipv_parts+=("${_ipv_tg[@]}")
    else
        IFS=: read -r -a _ipv_parts <<< "$_ipv_ip"
        (( ${#_ipv_parts[@]} == 8 )) || return 1
    fi
    for _ipv_g in "${_ipv_parts[@]}"; do
        [[ "$_ipv_g" =~ ^[0-9A-Fa-f]{1,4}$ ]] || return 1
        _ipv_out+="${_ipv_out:+:}$(printf '%x' "$(( 16#$_ipv_g ))")"
    done
    if [[ "$_ipv_out" != 0:0:0:0:0:ffff:* ]]; then
        _ipv_form_ref="$_ipv_out"
        return 0
    fi
    _ipv_lo="${_ipv_out##*:}" _ipv_hi="${_ipv_out%:*}"
    _ipv_hi="${_ipv_hi##*:}"
    printf -v _ipv_form_ref '%d.%d.%d.%d' $(( 16#$_ipv_hi >> 8 )) $(( 16#$_ipv_hi & 255 )) \
        $(( 16#$_ipv_lo >> 8 )) $(( 16#$_ipv_lo & 255 ))
}
ipv4_in_cidr() {
    local ip="$1" net bits a b c d n m
    is_valid_ipv4 "$ip" && ipv4_cidr_split "$2" net bits || return 1
    IFS=. read -r a b c d <<< "$ip"
    n=$(( (a << 24) | (b << 16) | (c << 8) | d ))
    IFS=. read -r a b c d <<< "$net"
    m=$(( (a << 24) | (b << 16) | (c << 8) | d ))
    (( bits == 0 || (n >> (32 - bits)) == (m >> (32 - bits)) ))
}
dns_upstream_split() {
    local entry="$1"
    local -n _split_host_ref="$2" _split_port_ref="$3"
    _split_host_ref="$entry" _split_port_ref=""
    if [[ "$entry" == \[*\]:* ]]; then
        _split_host_ref="${entry#\[}" _split_port_ref="${entry##*\]:}"
        _split_host_ref="${_split_host_ref%%\]*}"
    elif [[ "$entry" == *:* && "$entry" != *:*:* ]]; then
        _split_host_ref="${entry%:*}" _split_port_ref="${entry#*:}"
    else
        return 0
    fi
    # What: rc 1 when a colon is followed by no port
    # Why: the dns service rejects "9.9.9.9:" at render
    # From: Issue #1918 | PR #1858
    [[ -n "$_split_port_ref" ]]
}
dns_upstream_server_problem() {
    local entry="$1" own="$2" host port net nets addr="" other=""
    local -a loopback_nets own_ips
    local split_rc=0
    dns_upstream_split "$entry" host port || split_rc=$?
    nets=$(prod_env_default LOOPBACK_NETS) || exit $?
    read -r -a loopback_nets <<< "$nets"
    list_items_into own_ips "$own"
    if [[ "$split_rc" != 0 ]] || { [[ -n "$port" ]] && ! uint_in_range "$port" 1 65535; }; then
        printf "'%s' has no port from 1 to 65535\n" "$entry"
    elif ! ip_value_form "$host" addr; then
        printf "'%s' is no IPv4 or IPv6 address\n" "$entry"
    elif [[ "$addr" = 0.0.0.0 || "$addr" = 0:0:0:0:0:0:0:0 ]]; then
        printf "'%s' is the unspecified address, not a DNS server\n" "$entry"
    else
        # What: own IPs and loopback nets compare by value
        # Why: 0::1 is ::1; ::ffff:192.0.2.1 is 192.0.2.1
        # From: Issue #1918 | PR #2017
        for net in "${own_ips[@]}"; do
            if ip_value_form "$net" other && [[ "$other" = "$addr" ]]; then
                printf "'%s' is a LanCache-NG address; forwarding to it would loop\n" "$entry"
                return 0
            fi
        done
        for net in "${loopback_nets[@]}"; do
            if { ip_value_form "$net" other && [[ "$other" = "$addr" ]]; } || ipv4_in_cidr "$addr" "$net"; then
                printf "'%s' is this host itself, not an external DNS server\n" "$entry"
                break
            fi
        done
    fi
}
dns_upstream_zone_problem() {
    local raw="$1" lans="${2,,}" forwarded="${3:-}" zone inside=0 local_zone=0 item
    local -a forwarded_zones lan_zones
    zone=$(dns_name_normalized "$raw")
    list_items_into forwarded_zones "$forwarded"
    for item in "${forwarded_zones[@]}"; do
        [[ "$zone" = "$item" || "$zone" == *".$item" ]] && inside=1
    done
    # What: every LAN domain is answered here
    # Why: multi-domain: each one is a local zone
    # From: Issue #1683
    list_items_into lan_zones "$lans"
    for item in "${lan_zones[@]}"; do
        [[ "$zone" = "$item" || "$zone" == *".$item" ]] && local_zone=1
    done
    # What: "_" counts as a letter in zone names
    # Why: zone names like _msdcs.home.lan hold underscores
    # From: Issue #1918
    if ! is_valid_dns_name "${zone//_/a}"; then
        printf "'%s' is no valid domain name\n" "$raw"
    elif [[ "$local_zone" = 1 ]]; then
        printf "'%s' is answered by LanCache-NG itself\n" "$raw"
    elif [[ -n "$forwarded" && "$inside" = 0 ]]; then
        printf "'%s' is not inside a forwarded domain\n" "$raw"
    fi
}
dns_names_joined() {
    local item out=""
    for item in "$@"; do
        item=$(dns_name_normalized "$item")
        out+="${out:+,}${item}"
    done
    printf '%s\n' "$out"
}
dns_short_answer() {
    local server="$1" port="$2" type="$3" name="$4" answer rc=0
    local -a args=(+time=2 +tries=1 +short)
    [[ -z "$port" ]] || args+=(-p "$port")
    answer=$(dig "${args[@]}" @"$server" "$type" "$name" 2>&1) || rc=$?
    if [[ "$rc" -ne 0 || -z "$answer" || "$answer" == *";;"* ]]; then
        printf '%s\n' "${answer:-empty answer (exit $rc)}"
        return 1
    fi
    printf '%s\n' "$answer"
}
dns_upstream_answers() {
    local entry host port answer failed=0
    # What: list-prompts sends no query
    # Why: the walk must not touch the network
    # From: Issue #1918 | PR #1858
    if [[ "$WIZARD_INTROSPECT_MODE" = 1 ]]; then
        return 0
    fi
    install_missing_tools dig
    for entry in "$@"; do
        if ! dns_upstream_split "$entry" host port; then
            print_warn "$entry has no port after the colon; not queried"
            failed=1
        elif answer=$(dns_short_answer "$host" "$port" NS .); then
            print_ok "$entry answers DNS queries"
        else
            print_warn "$entry did not answer a DNS query: $answer"
            failed=1
        fi
    done
    [[ "$failed" = 0 ]]
}
is_dns_forward_scope() {
    [[ "${1,,}" = "all" || "${1,,}" = "domains" ]]
}
lan_domain_problem() {
    local entry main="${2:-}"
    entry=$(dns_name_normalized "$1")
    if ! is_valid_dns_name "$entry"; then
        printf "'%s' is no valid domain name\n" "$entry"
    elif [[ -n "$main" && "$entry" = "$main" ]]; then
        printf "'%s' is the main LAN domain\n" "$entry"
    elif [[ "${entry##*.}" = arpa ]]; then
        printf "'%s' is a reverse zone\n" "$entry"
    # What: localhost and invalid are special-use names
    # Why: RFC 6761; resolvers never ask a server for them
    # From: Issue #1683
    elif [[ "${entry##*.}" = localhost || "${entry##*.}" = invalid ]]; then
        printf "'%s' ends in the special name %s\n" "$entry" "${entry##*.}"
    fi
}
is_lan_domain() {
    local problem
    problem=$(lan_domain_problem "$1") || exit $?
    [[ -z "$problem" ]]
}
prompt_dns_upstream() {
    local servers="$1" zones="$2" unsigned="$3" own="$4" lan="$5"
    local use_yn="N" scope="all"
    local -a entries
    [[ -z "$servers" ]] || use_yn="Y"
    [[ -z "$zones" ]] || scope="domains"
    printf "  Names LanCache-NG does not know (for example your NAS) are\n"
    printf "  resolved from the internet. A router or firewall that knows\n"
    printf "  them can answer instead. Game CDN names stay with LanCache-NG.\n\n"
    DNS_UPSTREAM_SERVERS="" DNS_UPSTREAM_ZONES="" DNS_UPSTREAM_UNSIGNED_ZONES=""
    if ! confirm "Use an external DNS server?" "$use_yn"; then
        return 0
    fi
    while true; do
        ask_list entries "DNS server IPs (space or comma separated)" "$servers" "DNS server" dns_upstream_server_problem "$own"
        dns_upstream_answers "${entries[@]}" && break
        confirm "A server did not answer. Try it anyway (rolled back if still dead)?" "N" && break
    done
    DNS_UPSTREAM_SERVERS=$(dns_names_joined "${entries[@]}")
    printf "  all: every name LanCache-NG does not answer itself goes to\n"
    printf "  this server. domains: only the domains you list (for example\n"
    printf "  fritz.box or firma.local) go there; LanCache-NG looks up all\n"
    printf "  other names on the internet itself.\n"
    ask_checked scope "Forward all names, or only some domains? [all/domains]" "$scope" is_dns_forward_scope "Not 'all' or 'domains'"
    if [[ "${scope,,}" = "domains" ]]; then
        ask_list entries "Domains to forward (space or comma separated)" "$zones" "domain" dns_upstream_zone_problem "$lan"
        DNS_UPSTREAM_ZONES=$(dns_names_joined "${entries[@]}")
    fi
    printf "  DNSSEC checks stay on. Private domains of your network have\n"
    printf "  no signature; name them here, or their lookups fail.\n"
    printf "  Example: fritz.box lan.local. With none, such names stop\n"
    printf "  resolving. Your own LAN zones (%s) always work.\n" "$lan"
    ask_list --none none entries "Private domains without DNSSEC (space or comma, 'none')" "${unsigned:-none}" "private domain" \
        dns_upstream_zone_problem "$lan" "$DNS_UPSTREAM_ZONES"
    DNS_UPSTREAM_UNSIGNED_ZONES=$(dns_names_joined "${entries[@]}")
}
prompt_dns_local_reverse_zones() {
    local current="$1" dhcp_mode="$2" yn="N"
    if [[ "$dhcp_mode" = "kea" ]]; then
        DNS_LOCAL_REVERSE_ZONES=1
        print_ok "Local reverse zones on: Kea writes PTR records for its leases"
        return 0
    fi
    [[ "$current" != 1 ]] || yn="Y"
    printf "  Reverse lookups (IP to name, PTR) of private networks go to\n"
    printf "  the external DNS server or the internet. LanCache-NG can\n"
    printf "  answer them itself instead, from its own reverse zones.\n\n"
    DNS_LOCAL_REVERSE_ZONES=0
    confirm_flag DNS_LOCAL_REVERSE_ZONES "Answer private reverse lookups locally?" "$yn"
}
is_valid_dhcp_proxy_boot_filename() {
    local filename="${1:-}"
    [[ -n "$filename" && "${#filename}" -le 255 ]] || return 1
    [[ "$filename" != *[[:space:],]* ]] || return 1
    # What: rejects line breaks, shell or .env metachars
    # Why: a later .env write fails after earlier steps ran
    # From: Issue #1683 | PR #1858
    env_value_is_safe "$filename"
}
pxe_boot_pointer_answers_are_complete() {
    local server="$1" filename_bios="$2" filename_uefi="$3"
    [[ -n "$server" ]] || return 1
    [[ -n "$filename_bios" || -n "$filename_uefi" ]]
}
host_ipv4_addresses() {
    local scope="${1:-all}" addrs rows skip line dev prefix
    local -a prefixes
    addrs=$(ip -4 addr show) || return $?
    rows=$(awk '
        /^[0-9]+: / { dev = $2; sub(/:$/, "", dev); sub(/@.*/, "", dev) }
        $1 == "inet" { split($2, a, "/"); print a[1], a[2], dev }
    ' <<< "$addrs") || return $?
    if [[ "$scope" != lan ]]; then
        [[ -z "$rows" ]] || printf '%s\n' "$rows"
        return 0
    fi
    skip=$(prod_env_default STATS_HOST_IF_SKIP) || exit $?
    read -ra prefixes <<< "$skip"
    while read -r line; do
        [[ -n "$line" ]] || continue
        dev=${line##* }
        for prefix in "${prefixes[@]}"; do
            [[ "$dev" == "$prefix"* ]] && continue 2
        done
        printf '%s\n' "$line"
    done <<< "$rows"
}
print_host_addresses_failed() {
    local text="Failed to list the IPv4 addresses of this host (exit $1)."
    if [[ "${2:-}" = warn ]]; then
        print_warn "$text${3:+ $3}"
    else
        print_error "$text"
    fi
}
next_ipv4() {
    printf '%s.%s\n' "${1%.*}" "$((10#${1##*.} + 1))"
}
ensure_host_ipv4() {
    local ip="$1" ref="$2" assigned=0 link="" addrs prefix dev
    # What: $1 goes on the device and prefix of $2
    # Why: same link and subnet; no guessed device or mask
    # From: Issue #1683 | PR #1858
    if addrs=$(host_ipv4_addresses); then
        list_has "$ip" "$(cut -d" " -f1 <<< "$addrs")" && assigned=1
        link=$(awk -v ip="$ref" '$1 == ip { print $2, $3; exit }' <<< "$addrs")
    else
        print_host_addresses_failed "$?" warn
    fi
    if [[ "$assigned" = 1 ]]; then
        print_ok "$ip already assigned"
        return 0
    fi
    print_warn "$ip not yet assigned to an interface"
    if [[ -n "$link" ]]; then
        read -r prefix dev <<< "$link"
        if confirm "Add now? (ip addr add $ip/$prefix dev $dev)" "Y"; then
            if [[ "$WIZARD_INTROSPECT_MODE" = "1" ]]; then
                # What: introspection skips ip addr add
                # Why: list-prompts only walks the prompts
                # From: Issue #1176
                print_ok "$ip would be added (skipped: introspection mode)"
            elif ip addr add "$ip/$prefix" dev "$dev"; then
                print_ok "$ip added (not persistent)"
            else
                print_warn "Adding failed (exit $?) — please add manually"
            fi
        fi
    else
        print_warn "Add $ip to the interface that carries $ref."
    fi
    printf "\n"
    print_warn "For persistent configuration after reboot:"
    printf "    netplan:    sudo nano /etc/netplan/01-netcfg.yaml\n"
    printf "    interfaces: sudo nano /etc/network/interfaces\n"
}
detect_lan_ip() {
    local ip routes addrs probe

    # What: the SOT probe target without its port
    # Why: ip route get takes an address; nothing is sent
    # From: Issue #1683 | PR #2017
    probe=$(prod_env_default ROUTE_PROBE_TARGET) || exit $?
    if routes=$(ip -4 route get "${probe%:*}"); then
        ip=$(awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}' <<< "$routes")
        if [[ -n "$ip" ]] && is_valid_ipv4 "$ip"; then
            printf '%s\n' "$ip"
            return 0
        fi
    fi

    addrs=$(host_ipv4_addresses lan) \
        || { print_host_addresses_failed "$?"; return 2; }
    ip=$(awk 'NR == 1 { print $1 }' <<< "$addrs")
    if [[ -n "$ip" ]] && is_valid_ipv4 "$ip"; then
        printf '%s\n' "$ip"
        return 0
    fi

    return 1
}
port_holders() {
    local listen_ip="$1" port="$2" sockets

    sockets=$(ss -H -ltnup "( sport = :${port} )") \
        || die "Failed to list the port ${port} listeners of this host (exit $?)."
    awk -v ip="$listen_ip" '
        {
            local = $5
            sub(/:[0-9]+$/, "", local)
            if (ip == "0.0.0.0") {
                print
            } else if (local == ip || local == "0.0.0.0" || local == "*") {
                print
            }
        }
    ' <<< "$sockets"
}
free_bind_ip_suggestion() {
    local current="$1" port="$2" loopback="${3:-0}" candidate addrs conflicts loopback_ip n count

    addrs=$(host_ipv4_addresses lan) \
        || { print_host_addresses_failed "$?"; return 2; }
    while read -r candidate _; do
        [[ -n "$candidate" ]] || continue
        [[ "$candidate" = "$current" ]] && continue
        conflicts=$(port_holders "$candidate" "$port") || return 2
        [[ -z "$conflicts" ]] || continue
        printf '%s\n' "$candidate"
        return 0
    done <<< "$addrs"

    # What: loopback IPs only where the caller allows them
    # Why: primary clients reach the stack over the LAN only
    # From: Issue #1683 | PR #2017
    [[ "$loopback" = 1 ]] || return 1
    loopback_ip=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
    count=$(prod_env_default SECONDARY_LOOPBACK_CANDIDATES) || exit $?
    for (( n = 1; n <= count; n++ )); do
        candidate="${loopback_ip%.*}.${n}"
        [[ "$candidate" = "$current" ]] && continue
        conflicts=$(port_holders "$candidate" "$port") || return 2
        [[ -z "$conflicts" ]] || continue
        printf '%s\n' "$candidate"
        return 0
    done

    return 1
}
choose_bind_ip() {
    local -n _bind_ref="$1"
    local port="$2" keep="${3:-}" loopback="${4:-0}" conflicts suggestion

    while true; do
        # What: the stack's own bind IP is kept unchecked
        # Why: its running container holds that port
        # From: Issue #1683
        [[ -n "$keep" && "$_bind_ref" = "$keep" ]] && return 0
        conflicts="$(port_holders "$_bind_ref" "$port")" || exit $?
        [[ -z "$conflicts" ]] && return 0

        print_warn "Port ${port} is already in use for bind IP ${_bind_ref}."
        {
            printf '%s\n' "$conflicts" | sed 's/^/    /'
            # What: port holder details, raw output
            # Why: diagnostics only; exit code is no result
            # From: Issue #1683 | PR #1858
            if command_available fuser; then
                fuser -v "${port}/tcp" "${port}/udp" 2>&1 | sed 's/^/    /' || printf '    (fuser exit %s)\n' "$?"
            fi
            if command_available lsof; then
                lsof -nP "-iTCP:${port}" "-iUDP:${port}" -sTCP:LISTEN 2>&1 | sed 's/^/    /' || printf '    (lsof exit %s)\n' "$?"
            fi
        } >&2

        # What: without a terminal the conflict ends the run
        # Why: another bind IP can only be offered by asking
        # From: Issue #1683 | PR #2017
        if ! terminal_available; then
            return 1
        fi

        suggestion=$(free_bind_ip_suggestion "$_bind_ref" "$port" "$loopback") \
            || (( $? == 1 )) || exit 2
        ask_checked "$1" "Use another bind IP" "${suggestion:-$_bind_ref}" is_valid_ipv4 "Invalid IPv4 address"
    done
}
is_valid_cidr() {
    local net bits
    ipv4_cidr_split "$1" net bits && (( bits >= 1 ))
}
is_valid_dhcp_mode() {
    case "$1" in
        off|kea|dnsmasq-proxy|dnsmasq-relay) return 0 ;;
        *) return 1 ;;
    esac
}
dhcp_mode_normalized() {
    local mode="${1,,}"
    [[ "$mode" != "disabled" ]] || mode="off"
    printf '%s\n' "$mode"
}
validate_ui_session_ttl_seconds() {
    local value="$1" source="${2:-UI_SESSION_TTL_SECONDS}" max
    max=$(prod_env_default UI_SESSION_TTL_MAX_SECONDS) || exit $?
    uint_in_range "$value" 1 "$max" \
        || die "UI_SESSION_TTL_SECONDS in ${source} must be a whole number of seconds from 1 to ${max}."
}
set_compose_profiles() {
    local stack_dir="$1" env_file="$2" existing result
    if (( $# > 2 )); then
        existing="$3"
    else
        existing=$(get_env_var COMPOSE_PROFILES "$env_file") || exit $?
    fi
    result=$(compose_profiles_for "$stack_dir" "$existing") || exit $?
    set_env_key COMPOSE_PROFILES "$result" "$env_file"
    # What: the role itself, as one stored value
    # Why: install_dir_is reads it before path or LISTEN_IP
    # From: Issue #1683 | PR #2020
    set_env_key DNS_REPLICATION_ROLE "${result%%,*}" "$env_file"
}
compose_profiles_for() {
    local stack_dir="$1" existing="$2" profile result trimmed primary secondary
    local -a profiles
    # What: role names from the SOT; the .env tells which
    # Why: install_dir_is owns the role of a dir
    # From: Issue #1683 | PR #2017
    primary=$(prod_env_default DNS_REPLICATION_ROLE) || exit $?
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    result="$primary"
    ! install_dir_is secondary "$stack_dir" || result="$secondary"

    list_items_into profiles "$existing"
    for profile in "${profiles[@]}"; do
        trimmed="${profile#"${profile%%[![:space:]]*}"}"
        trimmed="${trimmed%"${trimmed##*[![:space:]]}"}"
        case "$trimmed" in
            ""|ssl|dhcp-kea|dhcp-proxy|ntp|logging|"$primary"|"$secondary") continue ;;
        esac
        case ",$result," in
            *",$trimmed,"*) ;;
            *) result+=",$trimmed" ;;
        esac
    done
    printf '%s\n' "$result"
}
confirm() {
    local prompt="$1" default="${2:-N}" hint="[y/N]"
    # What: the capital letter of the hint marks the default
    # Why: built here, so hint and default cannot disagree
    # From: Issue #1683 | PR #2017
    [[ "$default" != "Y" ]] || hint="[Y/n]"
    # What: ask again until the answer is y, yes, n or no.
    # Why: a typo must not count as no and skip the step.
    # From: Issue #1683
    local answer
    ask_checked answer "$prompt $hint" "$default" is_yes_no "Answer y or n" 0 lower_case
    [[ "$answer" = y || "$answer" = yes ]]
}
is_yes_no() {
    case "$1" in
        y|yes|n|no) return 0 ;;
    esac
    return 1
}
lower_case() {
    printf '%s\n' "${1,,}"
}
confirm_flag() {
    local -n _confirm_flag_ref="$1"
    ! confirm "$2" "$3" || _confirm_flag_ref=1
}
warn_experimental_channel() {
    print_warn "The $1 channel is experimental: untested daily builds that may break the stack; not for production use."
}
confirm_experimental_channel() {
    warn_experimental_channel "$1"
    confirm "Install from $1 anyway?" "N" || return 1
    export LANCACHE_CHANNEL_CONFIRMED=1
}
choose_lancache_channel() {
    local default="$1" role="$2" install_channel selectable channel_hint offered current
    install_channel=$(lancache_sot_value install_channel release) || exit $?
    selectable=$(lancache_selectable_channels) || exit $?
    if [[ -n "${LANCACHE_IMAGE_CHANNEL:-}" ]]; then
        validate_lancache_image_channel "$LANCACHE_IMAGE_CHANNEL"
        # What: a former channel name gets its new name
        # Why: a former name has no stack tag of its own
        # From: Issue #1683 | PR #1858
        current=$(lancache_stack_pointer_channel_for "$LANCACHE_IMAGE_CHANNEL") || exit $?
        if [[ "$current" != "$LANCACHE_IMAGE_CHANNEL" ]]; then
            print_warn "LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL} is now called ${current}; using ${current}."
            LANCACHE_IMAGE_CHANNEL="$current"
        fi
        print_ok "Using the channel already set via LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL}."
        # What: a preset channel takes the nightly path
        # Why: same warning and second yes as the prompt
        # From: Issue #1683
        if [[ "$role" = install && "$LANCACHE_IMAGE_CHANNEL" != "$install_channel" ]] \
            && list_has "$LANCACHE_IMAGE_CHANNEL" "$selectable" \
            && [[ -z "${LANCACHE_CHANNEL_CONFIRMED:-}" ]]; then
            confirm_experimental_channel "$LANCACHE_IMAGE_CHANNEL" \
                || die "Install cancelled; nothing was changed."
        fi
        return 0
    fi
    list_has "$default" "$selectable" \
        || die "The default channel '$default' is not a channel setup.sh offers."
    while IFS= read -r offered; do
        if [[ "$offered" = "$install_channel" ]]; then
            printf "  %s — tested releases; the recommended default.\n" "$offered"
        else
            printf "  %s — experimental daily builds; they may break; not for production.\n" "$offered"
        fi
    done <<< "$selectable"
    printf "\n"
    channel_hint=$(lines_joined / "$selectable")
    while true; do
        ask_checked LANCACHE_IMAGE_CHANNEL "Release channel [$channel_hint]" "$default" \
            is_offered_channel "Not a channel" 0 lower_case
        # What: install: another channel, a second yes
        # Why: untested builds never install unwarned
        # From: Issue #1683 | PR #1858
        if [[ "$role" = install && "$LANCACHE_IMAGE_CHANNEL" != "$install_channel" ]]; then
            confirm_experimental_channel "$LANCACHE_IMAGE_CHANNEL" || continue
        fi
        print_ok "Using the $LANCACHE_IMAGE_CHANNEL channel."
        return 0
    done
}
is_offered_channel() {
    local selectable reason
    selectable=$(lancache_selectable_channels) || exit $?
    list_has "$1" "$selectable" && return 0
    reason=$(retired_channel_reason "$1") || exit $?
    printf '%sanswer one of: %s\n' "${reason:+"'$1' is no longer supported ($reason); "}" "$(lines_joined / "$selectable")"
    return 1
}
retired_channel_reason() {
    local retired
    retired=$(lancache_release_rows retired) || exit $?
    awk -v c="$1" '$1 == c { sub(/^[^ ]+ /, ""); print; exit }' <<< "$retired"
}
run_kea_dhcp_activation_preflight() {
    local env_file="$1" output="" count="" error="" running svc server_identifier="" probe_rc=0

    if [[ "$DHCP_MODE" != "kea" ]]; then
        print_skip "DHCP activation preflight: DHCP_MODE is '$DHCP_MODE', not kea"
        return 0
    fi

    print_step "DHCP activation preflight"
    printf "  Probe-only check: the dhcp container probes the LAN once; no DHCP server starts.\n"

    # What: the dhcp container runs the probe
    # Why: only it is on the host network
    # From: Issue #1683 | PR #1985
    svc=$(prod_env_default DHCP_SERVICE) || exit $?
    running=$(stack_compose "$INSTALL_DIR" "$env_file" ps -q --status running "$svc") \
        || die "Failed to list the $svc container (exit $?)."
    if [[ -z "$running" ]]; then
        DHCP_RUNLEVEL=off stack_compose "$INSTALL_DIR" "$env_file" up -d --no-deps "$svc" \
            || die "Failed to start $svc for the DHCP probe (exit $?)."
    fi
    output=$(stack_compose "$INSTALL_DIR" "$env_file" exec -T "$svc" lancache-ng ui dhcp-probe) || probe_rc=$?
    if [[ -z "$running" ]]; then
        stack_compose "$INSTALL_DIR" "$env_file" stop "$svc" || die "Failed to stop $svc again (exit $?)."
    fi
    if [[ "$probe_rc" -ne 0 ]] || ! count=$(json_value '.servers | length' "$output") \
        || ! error=$(json_value .error "$output") || [[ -n "$error" ]]; then
        print_warn "DHCP discovery preflight did not complete: ${error:-no probe answer}"
        print_warn "Kea activation will require an explicit confirmation because the safety check did not complete."
        confirm "Continue with Kea activation anyway?" "N" \
            || die "Cancelled DHCP activation."
        return 0
    fi

    # What: the server address of the first DHCP offer
    # Why: names the existing server in the warning
    # From: Issue #1683 | PR #1912
    if [[ "$count" != 0 ]]; then
        server_identifier=$(json_value '.servers[0].server' "$output") || die "Cannot read the probe answer (exit $?)."
        print_warn "An existing DHCP server answered before Kea activation: ${server_identifier:-unknown}"
        print_warn "Kea would become a second active DHCP server if you continue."
        confirm "Continue with Kea activation anyway?" "N" \
            || die "Cancelled DHCP activation."
    else
        print_ok "No DHCP server answer was detected before Kea activation."
    fi
}
command_available() {
    local resolved
    resolved=$(command -v "$1") || return 1
    [[ -n "$resolved" ]]
}
host_package_manager() {
    local manager
    for manager in apt-get dnf yum pacman apk; do
        if command_available "$manager"; then
            printf '%s\n' "$manager"
            return 0
        fi
    done
}
apt_install() {
    apt-get install -y --no-install-recommends "$@"
}
announce_install() {
    local reason="$1"
    shift
    print_step "Installing requirements: $reason ($*)"
}
install_packages() {
    local reason="$1" manager
    shift
    local packages=("$@")

    announce_install "$reason" "${packages[@]}"
    manager=$(host_package_manager)
    case "$manager" in
        apt-get) apt-get update -y && apt_install "${packages[@]}" ;;
        dnf|yum) "$manager" install -y "${packages[@]}" ;;
        pacman) pacman -Syu --noconfirm "${packages[@]}" ;;
        apk) apk_install "${packages[@]}" ;;
        *) die "No supported package manager found. Please install these packages manually, then rerun setup.sh: ${packages[*]}" ;;
    esac
}
apk_install() {
    local out rc=0
    apk update || die "apk update failed (exit $?); nothing was installed."
    out=$(apk add "$@" 2>&1) || rc=$?
    printf '%s\n' "$out"
    [[ "$rc" -eq 0 ]] && return 0
    print_error "apk add $* failed (exit $rc). Docker needs the community repository enabled in /etc/apk/repositories."
    return 1
}
apt_package_available() {
    local version
    version=$(apt_package_candidate_version "$1") \
        || die "Cannot read the apt candidate of $1 (exit $?)."
    [[ -n "$version" && "$version" != "(none)" ]]
}
apt_package_candidate_version() {
    local policy
    policy=$(apt-cache policy "$1") || die "apt-cache policy $1 failed (exit $?)."
    awk '/^[[:space:]]*Candidate:/ {print $2; exit}' <<< "$policy"
}
apt_docker_compose_is_v2() {
    local version=""

    version=$(apt_package_candidate_version "$APT_LEGACY_COMPOSE") \
        || die "Cannot read the apt candidate of $APT_LEGACY_COMPOSE (exit $?)."
    [[ "$version" =~ ^2[.:-] ]]
}
apt_compose_package() {
    local package
    for package in "${APT_COMPOSE_PACKAGES[@]}"; do
        apt_package_available "$package" || continue
        # What: the legacy name counts only as Compose v2
        # Why: Trixie ships Compose v2 under that name
        # From: Issue #1683 | PR #1858
        if [[ "$package" = "$APT_LEGACY_COMPOSE" ]] && ! apt_docker_compose_is_v2; then
            continue
        fi
        printf '%s\n' "$package"
        return 0
    done
}
apt_buildx_package() {
    local package
    for package in "${APT_BUILDX_PACKAGES[@]}"; do
        if apt_package_available "$package"; then
            printf '%s\n' "$package"
            return 0
        fi
    done
}
verify_docker_installation() {
    local out
    command_available docker \
        || die "Docker client binary is missing after installation."

    out=$(compose_v2_version) \
        || die "Docker Compose v2 is missing after installation (exit $?): $out"
}
compose_v2_version() {
    docker compose version 2>&1
}
ensure_apt_docker_client() {
    if command_available docker; then
        return 0
    fi

    if apt_package_available "$APT_DOCKER_CLI"; then
        print_warn "$APT_DOCKER_ENGINE did not provide /usr/bin/docker; installing $APT_DOCKER_CLI for the Docker client."
        apt_install "$APT_DOCKER_CLI" || die "Failed to install $APT_DOCKER_CLI (exit $?)."
    fi

    command_available docker \
        || die "Docker client binary is missing after installation. Install ${APT_DOCKER_CLI} or ${DOCKER_CE_CLI} manually, then rerun setup.sh."
}
os_release_field() {
    [[ -r /etc/os-release ]] || return 0
    awk -F= -v k="$1" '$1 == k {
        v = substr($0, length(k) + 2); gsub(/^["\047]|["\047]$/, "", v); print v; exit
    }' /etc/os-release || die "Failed to read $1 from /etc/os-release (exit $?)."
}
install_docker_apt_repo() {
    local os_id="" codename="" repo_file="" dpkg_arch="" key_dir="" key_file=""

    os_id=$(os_release_field ID) || exit $?
    codename=$(os_release_field VERSION_CODENAME) || exit $?

    case "$os_id" in
        debian|ubuntu) ;;
        *)
            die "Docker's apt repository is only configured automatically on Debian and Ubuntu. Please install Docker and Docker Compose manually, then rerun setup.sh."
            ;;
    esac

    # What: lsb_release gives the codename if it is empty
    # Why: the apt source line of Docker needs the codename
    # From: Issue #1683 | PR #1912
    if [[ -z "$codename" ]] && command_available lsb_release; then
        codename=$(lsb_release -cs) || die "lsb_release -cs failed (exit $?)."
    fi
    [[ -n "$codename" ]] \
        || die "Could not determine the apt distribution codename. Please install Docker and Docker Compose manually, then rerun setup.sh."

    repo_file="/etc/apt/sources.list.d/docker.list"
    key_dir="/etc/apt/keyrings"
    key_file="$key_dir/docker.gpg"
    # What: each repo setup step dies with its own cause
    # Why: set -e is off under the caller's || die
    # From: Issue #1683 | PR #1858
    apt-get update -y || die "apt-get update failed (exit $?); Docker's repository was not added."
    apt_install ca-certificates curl gnupg \
        || die "Failed to install ca-certificates, curl and gnupg (exit $?)."
    install -m 0755 -d "$key_dir" || die "Failed to create $key_dir (exit $?)."
    # What: gpg replaces an existing key without asking
    # Why: a rerun has no terminal for gpg's question
    # From: Issue #1683
    curl -fsSL "$DOCKER_REPO_URL/$os_id/gpg" \
        | gpg --batch --yes --dearmor -o "$key_file" \
        || die "Failed to install Docker's apt signing key (exit $?)."
    chmod a+r "$key_file" || die "Failed to make Docker's apt signing key readable (exit $?)."
    dpkg_arch=$(dpkg --print-architecture) || die "dpkg --print-architecture failed (exit $?)."
    printf 'deb [arch=%s signed-by=%s] %s/%s %s stable\n' \
        "$dpkg_arch" "$key_file" "$DOCKER_REPO_URL" "$os_id" "$codename" > "$repo_file" \
        || die "Failed to write $repo_file (exit $?)."
    apt-get update -y || die "apt-get update failed after adding Docker's repository (exit $?)."
}
resolve_apt_compose_package() {
    local -n _compose_package_ref="$1"
    local manual="$2"

    _compose_package_ref=$(apt_compose_package) || die "Cannot look up the Compose v2 apt package (exit $?)."
    [[ -z "$_compose_package_ref" ]] || return 0
    print_warn "No Compose v2 package was found in the configured apt repositories. Adding Docker's official apt repository."
    install_docker_apt_repo
    _compose_package_ref=$(apt_compose_package) || die "Cannot look up the Compose v2 apt package (exit $?)."
    [[ -n "$_compose_package_ref" ]] \
        || die "No Docker Compose v2 package found. Please install $manual manually, then rerun setup.sh."
}
install_docker_apt() {
    local part="$1" what="Docker and the Docker Compose plugin" compose_package="" buildx_package=""
    local -a docker_packages=()

    [[ "$part" = all ]] || what="the Docker Compose plugin"
    apt-get update -y || die "apt-get update failed (exit $?); $what was not installed."
    resolve_apt_compose_package compose_package "$what"
    # What: a Compose-only install stops after the plugin
    # Why: Docker itself is already on the host
    # From: Issue #1683 | PR #1858
    if [[ "$part" = compose ]]; then
        apt_install "$compose_package" || die "Failed to install $compose_package (exit $?)."
        return 0
    fi

    # What: installs buildx when the apt index has it
    # Why: docker buildx is needed before the first pull
    # From: Issue #1683 | PR #1858
    buildx_package=$(apt_buildx_package) || die "Cannot look up the Buildx apt package (exit $?)."

    # What: Docker's plugin picks Docker CE, else the distro
    # Why: engine and plugin come from one package source
    # From: Issue #1683 | PR #1858
    if [[ "$compose_package" = "$DOCKER_COMPOSE_PLUGIN" ]]; then
        docker_packages=("${DOCKER_CE_PACKAGES[@]}")
    else
        docker_packages=("$APT_DOCKER_ENGINE")
    fi
    docker_packages+=("$compose_package")
    [[ -n "$buildx_package" ]] && docker_packages+=("$buildx_package")
    apt_install "${docker_packages[@]}" || die "Failed to install ${docker_packages[*]} (exit $?)."
    # What: falls back to docker-cli for the distro engine
    # Why: Trixie ships the client in docker-cli
    # From: Issue #1683 | PR #1858
    if [[ "${docker_packages[0]}" = "$APT_DOCKER_ENGINE" ]]; then
        ensure_apt_docker_client
    fi
}
rpm_installed_package_list() {
    local installed package

    installed=$(rpm -qa --qf '%{NAME}\n') \
        || die "Failed to read the rpm package database (exit $?)."
    for package in "$@"; do
        if list_has "$package" "$installed"; then
            printf '%s\n' "$package"
        fi
    done
}
rpm_legacy_docker_package_list() {
    rpm_installed_package_list \
        docker \
        docker-client \
        docker-client-latest \
        docker-common \
        docker-latest \
        docker-latest-logrotate \
        docker-logrotate \
        docker-selinux \
        docker-engine-selinux \
        docker-engine
}
rpm_conflicting_docker_packages() {
    local os_id
    os_id=$(os_release_field ID) || exit $?
    rpm_conflicting_docker_packages_for "$os_id"
}
rpm_conflicting_docker_packages_for() {
    local os_id="$1"
    if [[ "$os_id" = fedora ]]; then
        # What: Fedora: only Docker-family packages must go
        # Why: stock podman and runc stay allowed
        # From: Issue #1683 | PR #1858
        rpm_installed_package_list podman-docker
        rpm_legacy_docker_package_list
    else
        # What: RHEL-family also rejects podman and runc
        # Why: repo config must not change before the check
        # From: Issue #1683 | PR #1858
        rpm_legacy_docker_package_list
        rpm_installed_package_list \
            podman \
            runc
    fi
}
guard_rpm_docker_conflicts() {
    local package list
    local -a conflicts=()

    list=$(rpm_conflicting_docker_packages) \
        || die "Cannot list the installed rpm packages that conflict with Docker (exit $?)."
    while IFS= read -r package; do
        [[ -n "$package" ]] && conflicts+=("$package")
    done <<< "$list"

    (( ${#conflicts[@]} == 0 )) && return 0

    die "Docker's RPM packages conflict with these installed packages: ${conflicts[*]}. Remove them first (for example: dnf remove ${conflicts[*]}), then rerun setup.sh."
}
docker_rpm_repo_url() {
    local dir
    case "$1" in
        fedora|rhel) dir="$1" ;;
        *) dir=centos ;;
    esac
    printf '%s/%s/docker-ce.repo\n' "$DOCKER_REPO_URL" "$dir"
}
install_docker_rpm() {
    local manager="$1"
    shift
    local repo_url os_id needs_engine=0 package
    local packages=("$@")

    if (( ${#packages[@]} == 0 )); then
        # What: default set adds buildx and compose plugins
        # Why: full install satisfies the buildx check
        # From: Issue #1683 | PR #1858
        packages=("${DOCKER_RPM_PACKAGES[@]}")
    fi

    # What: only an engine package needs the conflict check
    # Why: a plugin alone joins a Docker that already runs
    # From: Issue #1683
    for package in "${packages[@]}"; do
        if list_has "$package" "${DOCKER_CE_PACKAGES[@]}"; then
            needs_engine=1
        fi
    done
    if (( needs_engine )); then
        guard_rpm_docker_conflicts
    fi

    os_id=$(os_release_field ID) || exit $?
    repo_url=$(docker_rpm_repo_url "$os_id")
    # What: each package step dies with its own cause
    # Why: set -e is off under the caller's || die
    # From: Issue #1683 | PR #1858
    if [[ "$manager" = dnf ]]; then
        dnf install -y dnf-plugins-core || die "Failed to install dnf-plugins-core (exit $?)."
        # What: dnf5 replaces an existing Docker repo file
        # Why: a rerun would else fail on the file it wrote
        # From: Issue #1683
        dnf config-manager --add-repo "$repo_url" \
            || dnf config-manager addrepo --overwrite --from-repofile="$repo_url" \
            || die "Failed to add Docker's dnf repository $repo_url (exit $?)."
        dnf install -y "${packages[@]}" || die "Failed to install ${packages[*]} (exit $?)."
    else
        yum install -y yum-utils || die "Failed to install yum-utils (exit $?)."
        yum-config-manager --add-repo "$repo_url" || die "Failed to add Docker's yum repository $repo_url (exit $?)."
        yum install -y "${packages[@]}" || die "Failed to install ${packages[*]} (exit $?)."
    fi
}
install_docker_parts() {
    local part="$1" manager reason="Docker is missing" what="Docker" manual="Docker and the Docker Compose plugin"
    local -a rpm_packages=() pacman_packages=("${PACMAN_DOCKER_PACKAGES[@]}") apk_packages=("${APK_DOCKER_PACKAGES[@]}")
    local apt_list="$APT_DOCKER_ENGINE, one of ${APT_COMPOSE_PACKAGES[*]}, Buildx when the index has one"
    local rpm_list="${DOCKER_RPM_PACKAGES[*]}"
    if [[ "$part" = compose ]]; then
        reason="Docker Compose plugin missing" what="Docker Compose" manual="the Docker Compose plugin"
        rpm_packages=("$DOCKER_COMPOSE_PLUGIN") pacman_packages=("$PACMAN_COMPOSE") apk_packages=("$APK_COMPOSE")
        apt_list="one of ${APT_COMPOSE_PACKAGES[*]}" rpm_list="$DOCKER_COMPOSE_PLUGIN"
    fi
    manager=$(host_package_manager)
    case "$manager" in
        apt-get)
            announce_install "$reason" "$apt_list"
            install_docker_apt "$part" || die "Failed to install $what."
            ;;
        dnf|yum)
            announce_install "$reason, from Docker's RPM repository" "$rpm_list"
            install_docker_rpm "$manager" "${rpm_packages[@]}" || die "Failed to install $what."
            ;;
        pacman)
            install_packages "$reason." "${pacman_packages[@]}" || die "Failed to install $what."
            ;;
        apk)
            install_packages "$reason." "${apk_packages[@]}" || die "Failed to install $what."
            ;;
        *)
            die "No supported package manager found. Please install $manual manually, then rerun setup.sh."
            ;;
    esac
    verify_docker_installation
}
poll_until() {
    # What: own names only; the check sees the caller's vars
    # Why: bash scope is dynamic; a shared rc gets clobbered
    # From: Issue #1683 | PR #2017
    local _poll_limit="$1" _poll_every="$2" _poll_start=$SECONDS _poll_rc
    shift 2
    while true; do
        if "$@"; then
            return 0
        else
            _poll_rc=$?
        fi
        [[ "$_poll_rc" -ne 2 ]] || return 2
        (( SECONDS - _poll_start < _poll_limit )) || return 1
        sleep "$_poll_every"
    done
}
_docker_info_round() {
    info=$(docker info 2>&1)
}
wait_for_docker_daemon() {
    local why="$1" wait poll info=""
    wait=$(prod_env_default SETUP_DOCKER_WAIT_SECONDS) || exit $?
    poll=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    poll_until "$wait" "$poll" _docker_info_round \
        || die "$why (no answer within ${wait} s): ${info##*$'\n'}"
}
ensure_docker_userland_proxy() {
    local file want current new
    file=$(lancache_sot_value docker_daemon_json runtime) || exit $?
    want=$(lancache_sot_value docker_userland_proxy runtime) || exit $?
    current="unset"
    if [[ -f "$file" ]]; then
        current=$(jq -r 'if has("userland-proxy") then ."userland-proxy" | tostring else "unset" end' "$file") \
            || die "Cannot read $file as JSON (exit $?); Docker was not changed."
    fi
    [[ "$current" == "$want" ]] && return 0
    print_step "Docker userland-proxy: ${current} -> ${want}"
    # What: no init to restart Docker leaves it unchanged
    # Why: a file without a restart reads as done next run
    # From: Issue #1683
    if [[ -z "$(host_service_manager)" ]]; then
        print_warn "Neither systemd nor OpenRC runs here, so setup.sh cannot restart Docker; Docker unchanged. Set \"userland-proxy\": ${want} in $file and restart Docker yourself."
        return 0
    fi
    printf "  Docker restarts once; every container on this host restarts with it.\n"
    # What: no terminal leaves Docker as it is
    # Why: install, secondary, update run unattended too
    # From: Issue #1683 | PR #2017
    if ! terminal_available; then
        print_warn "No terminal: Docker unchanged. Run this setup.sh command again in a terminal to apply it."
        return 0
    fi
    confirm "Change it and restart Docker now?" "Y" || {
        print_warn "Skipped; Docker unchanged."
        return 0
    }
    local had_file=0
    mkdir -p -- "${file%/*}" || die "Cannot create ${file%/*} (exit $?)."
    if [[ -f "$file" ]]; then
        had_file=1
        cp -p -- "$file" "${file}.bak" || die "Cannot back up $file (exit $?)."
        new=$(jq --argjson v "$want" '."userland-proxy" = $v' "$file") \
            || die "Cannot update $file (exit $?); Docker was not changed."
    else
        new=$(jq -n --argjson v "$want" '{"userland-proxy": $v}') \
            || die "Cannot write $file (exit $?)."
    fi
    write_file_atomically "$file" 0644 <<< "$new" || die "Cannot replace $file (exit $?)."
    # What: a failed restart puts the old file back
    # Why: the setting and the running Docker must agree
    # From: Issue #1683
    if ! ( host_unit_action "$DOCKER_UNIT" restart ); then
        if [[ "$had_file" = 1 ]]; then
            cp -p -- "${file}.bak" "$file" || die "Docker did not restart, and putting ${file}.bak back failed (exit $?)."
        else
            rm -f -- "$file" || die "Docker did not restart, and removing the new $file failed (exit $?)."
        fi
        die "Docker did not restart; $file is as before. Check Docker, then rerun setup.sh."
    fi
    wait_for_docker_daemon "Docker does not answer after the restart; the old file is ${file}.bak"
    print_ok "Docker userland-proxy is ${want}"
}
ensure_stack_requirements_installed() {
    local info out
    require_root "install-requirements"
    # What: refuses an unsupported arch before any install
    # Why: no host change on a host the stack cannot run on
    # From: Issue #1683 | PR #1858
    assert_prebuilt_image_platform_supported

    # What: curl and the GNU tools; realpath means coreutils
    # Why: BusyBox lacks realpath -m, grep -P and ss
    # From: Issue #1683 | PR #1858
    install_missing_tools curl realpath grep tar ss

    # What: jq reads every JSON answer this script gets
    # Why: primary, Kea and DNS replies need a real parser
    # From: Issue #1683 | PR #1858
    install_missing_tools jq
    # What: the health gate's tools, as update installs them
    # Why: install runs the same gate after its first start
    # From: Issue #1683 | PR #1980
    install_health_gate_tools
    # What: ip, flock and the SOT secret generator tools
    # Why: minimal hosts lack them; flock guards the .env
    # From: Issue #1683 | PR #2017
    install_missing_tools ip flock
    install_secret_generator_tools

    if ! command_available docker; then
        install_docker_parts all
        print_ok "Docker installed"
    fi

    if ! info=$(docker info 2>&1); then
        print_warn "Docker daemon not reachable (${info##*$'\n'}) — starting now..."
        host_unit_action "$DOCKER_UNIT" enable
        host_unit_action "$DOCKER_UNIT" start
        wait_for_docker_daemon "Docker daemon is still not reachable after starting it"
    fi

    if ! out=$(compose_v2_version); then
        print_warn "Docker Compose plugin not usable (${out##*$'\n'}) — installing..."
        install_docker_parts compose
    fi
    ensure_docker_userland_proxy
}
install_health_gate_tools() {
    install_missing_tools curl dig jq
}
install_secret_generator_tools() {
    local generators tools_text
    local -a generator_tools=()
    generators=$(lancache_sot_list secret_generators runtime) || exit $?
    tools_text=$(awk 'NF { print $2 }' <<< "$generators" | sort -u) \
        || die "Failed to read the secret generator tools (exit $?)."
    mapfile -t generator_tools <<< "$tools_text"
    install_missing_tools "${generator_tools[@]}"
}
cmd_install_requirements() {
    ensure_stack_requirements_installed
    print_ok "Requirements installed ($(lines_joined ' ' "$REQUIREMENTS_TEXT")). Next: ./setup.sh install (primary) or ./setup.sh secondary."
}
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
env_file_keys() {
    awk -F= '/^[A-Za-z_][A-Za-z0-9_]*=/ && !seen[$1]++ { print $1 }' "$1" \
        || die "Failed to list the keys of $1 (exit $?)."
}
get_env_var() {
    local raw
    raw=$(env_raw_assignments "$1" "$2" "${3:-last}") \
        || die "Cannot read $1 from $2 (exit $?)."
    _compose_parse_env_value "$raw"
}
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
env_key_has_usable_secret() {
    local key="$1" env_file="$2" value
    value=$(get_env_var "$key" "$env_file") || exit $?
    ! secret_value_is_placeholder "$value"
}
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
get_or_generate_secret() {
    local key="$1" env_file="$2" owner="$3"

    if [[ -n "$env_file" ]] && env_key_has_usable_secret "$key" "$env_file"; then
        get_env_var "$key" "$env_file"
    else
        generate_managed_secret "$key" "$owner"
    fi
}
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
has_line_break() {
    [[ "$1" == *$'\n'* || "$1" == *$'\r'* ]]
}
env_value_is_safe() {
    ! has_line_break "$1" || return 1
    case "$1" in
        *'$'* | *'`'* | *'"'* | *"'"* | *\\* | *'#'* ) return 1 ;;
    esac
    return 0
}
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
append_env_line() {
    with_env_lock "$1" append_env_line_locked "$@"
}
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
rewrite_env_key() {
    with_env_lock "$1" rewrite_env_key_locked "$@"
}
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
warn_env_key_overridden() {
    local key="$1" env_file="$2"
    env_raw_assignments "$key" "$env_file.local" exists only || return 0
    print_warn "$key is also set in $env_file.local, which wins over $env_file; remove it there to use the value of $env_file." >&2
}
set_env_key() {
    local key="$1" value="$2" env_file="$3"
    validate_env_value "$key" "$value"
    set_env_assignment "$key" "$value" "$env_file"
}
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
migrate_dhcp_mode_for_update() {
    local env_file="$1" mode normalized
    mode=$(get_env_var DHCP_MODE "$env_file") || exit $?
    normalized=$(dhcp_mode_normalized "$mode") || exit $?
    if [[ "$normalized" != "$mode" ]] && is_valid_dhcp_mode "$normalized"; then
        set_env_key DHCP_MODE "$normalized" "$env_file"
        print_ok "Migrated legacy DHCP_MODE=$mode to $normalized"
    fi
}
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
legacy_state_root_has_known_children() {
    local child

    for child in "${LEGACY_STATE_CHILDREN[@]}"; do
        [[ -d "$(legacy_state_path "$child")" ]] && return 0
    done
    return 1
}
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
remove_env_key() {
    local key="$1" env_file="$2"

    env_raw_assignments "$key" "$env_file" exists only || return 0
    rewrite_env_key "$env_file" "$key" "" remove
    warn_env_key_overridden "$key" "$env_file"
}
drop_non_positive_env_key() {
    local key="$1" env_file="$2" value
    value=$(get_env_var "$key" "$env_file") || exit $?
    [[ -n "$value" ]] && ! is_positive_integer "$value" || return 0
    remove_env_key "$key" "$env_file"
    print_warn "$key '$value' is no positive number; removed, the build-manifest.yml default applies"
}
install_state_root() {
    local install_dir="$1" env_file="$2" state
    state=$(get_env_var LANCACHE_STATE_DIR "$env_file") \
        || die "Cannot read LANCACHE_STATE_DIR from $env_file (exit $?)."
    [[ -z "$state" ]] || { printf '%s\n' "$state"; return 0; }
    # What: deploy/prod keeps state outside the checkout
    # Why: state must not live in the Git checkout, any role
    # From: Issue #1683 | PR #2020
    if [[ "${install_dir%/}" = "$PROD_STACK_REL" || "${install_dir%/}" = */"$PROD_STACK_REL" ]]; then
        state=$(prod_env_default LANCACHE_STATE_DIR) || exit $?
        [[ "$state" =~ ^/[^[:space:]]*$ ]] \
            || die "The SOT runtime default LANCACHE_STATE_DIR is no absolute path: ${state}"
    else
        state="$install_dir"
    fi
    # What: quickstart and secondary keep their own dir
    # Why: their state never lived in the legacy root
    # From: Issue #1683 | PR #1858
    if install_dir_is quickstart "$install_dir" || install_dir_is secondary "$install_dir"; then
        printf '%s\n' "$state"
        return 0
    fi
    legacy_dir_or_default "$(legacy_state_path)" "$state"
}
stack_env_context() {
    local install_dir="$1"
    local -n _env_ref="$2" _state_ref="$3"
    _env_ref=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    _state_ref=$(install_state_root "$install_dir" "$_env_ref") \
        || die "Cannot resolve the state root of $install_dir (exit $?)."
}
resolve_stack_dir_checked() {
    local dir
    dir=$(resolve_stack_dir "$1") || exit $?
    [[ -f "$dir/docker-compose.yml" ]] || die_no_stack_found "$dir"
    printf '%s\n' "$dir"
}
install_dir_is() {
    local role="$1" dir="${2%/}" found=none stored secondary
    # What: the role setup.sh stored in this .env, if any
    # Why: one stored value; .env.local never sets it
    # From: Issue #1683 | PR #2020
    stored=$(_compose_parse_env_value "$(env_raw_assignments DNS_REPLICATION_ROLE "$dir/.env" last only)")
    secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    # What: deploy/prod is the primary unless stored else
    # Why: a hand-set LISTEN_IP must not change its role
    # From: Issue #1683 | PR #2017
    if [[ "$dir" = "$PROD_STACK_REL" || "$dir" = */"$PROD_STACK_REL" ]]; then
        found=prod
        [[ "$stored" != "$secondary" ]] || found=secondary
    elif [[ "$stored" = "$secondary" ]] || env_raw_assignments LISTEN_IP "$dir/.env" exists only; then
        found=secondary
    elif [[ -f "$dir/docker-compose.yml" && -f "$PROD_COMPOSE" ]]; then
        found=quickstart
    fi
    [[ "$found" = "$role" ]]
}
runtime_env_file_for_install_dir() {
    local env_file="$1/.env" tracked
    # What: a lone .env.local is renamed to .env
    # Why: v0.4.0 kept all settings in .env.local
    # From: Issue #1683 | PR #2017
    if [[ -f "$env_file.local" && ! -e "$env_file" ]]; then
        mv -- "$env_file.local" "$env_file" \
            || die "Failed to rename $env_file.local to $env_file (exit $?)."
        print_warn "Renamed $env_file.local to $env_file: .env holds the settings, a new .env.local only overrides single keys." >&2
    fi
    # What: next to a .env git tracks, .env.local counts
    # Why: v0.3 kept .env as template; a write blocks git
    # From: Issue #1683 | PR #2020
    if [[ -f "$env_file.local" && -e "${1%/"$PROD_STACK_REL"}/.git" ]]; then
        tracked=$(git -C "$1" ls-files -- .env) \
            || die "Failed to read the git index of $1 (exit $?)."
        [[ -z "$tracked" ]] || env_file="$env_file.local"
    fi
    printf '%s\n' "$env_file"
}
note_env_overrides() {
    local env_file="$1" keys
    [[ -f "$env_file.local" ]] || return 0
    keys=$(env_file_keys "$env_file.local") || exit $?
    keys=$(lines_joined ' ' "$keys")
    print_warn "$env_file.local overrides ${keys:-no key} of $env_file; delete it to run with $env_file alone."
}
docker_volume_exists() {
    local names
    names=$(docker volume ls -q) || {
        print_error "Failed to list Docker volumes (exit $?)."
        return 2
    }
    list_has "$1" "$names"
}
stack_compose() {
    local install_dir="$1" env_file="$2" rows state override existing local_profiles profiles
    local -a files=(-f "$install_dir/docker-compose.yml") sot_env=() env_args=() role_env=()
    shift 2
    # What: the setup.sh of other code runs its compose
    # Why: rolled-back compose files need their own SOT
    # From: Issue #1683 | PR #2020
    if [[ -n "${STACK_SETUP_SH:-}" ]] && grep -q '^cmd_compose()' "$STACK_SETUP_SH"; then
        bash "$STACK_SETUP_SH" compose "$install_dir" "$@"
        return
    fi
    # What: the base file plus the first operator override
    # Why: any -f disables compose's own file discovery
    # From: Issue #1683 | PR #1858
    for override in "$install_dir"/docker-compose.override.{yml,yaml}; do
        [[ -f "$override" ]] || continue
        files+=(-f "$override")
        break
    done
    state=$(install_state_root "$install_dir" "$env_file") \
        || die "Cannot resolve the state root of $install_dir (exit $?)."
    rows=$(sot_compose_env "$env_file" "$state") || exit $?
    mapfile -t sot_env <<< "$rows"
    # What: <file>.local as the second env file
    # Why: compose takes a key from the later file
    # From: Issue #1683 | PR #2017
    env_args=(--env-file "$env_file")
    [[ ! -f "$env_file.local" ]] || env_args+=(--env-file "$env_file.local")
    # What: the role profile goes with every compose run
    # Why: an .env from before the profiles names no role
    # From: Issue #1683 | PR #2020
    existing=$(get_env_var COMPOSE_PROFILES "$env_file") || exit $?
    if [[ -f "$env_file.local" ]]; then
        local_profiles=$(get_env_var COMPOSE_PROFILES "$env_file.local") || exit $?
        [[ -z "$local_profiles" ]] || existing="$local_profiles"
    fi
    profiles=$(compose_profiles_for "$install_dir" "$existing") || exit $?
    # What: ROLE_* values of a secondary for the prod file
    # Why: a primary keeps them empty, its own values hold
    # From: Issue #1683 | PR #2020
    if install_dir_is secondary "$install_dir"; then
        role_env_into role_env "$env_file"
    fi
    # What: compose takes the image values from .env only
    # Why: a shell value would start old code on new images
    # From: Issue #1683 | PR #2020
    env -u LANCACHE_IMAGE_REGISTRY -u LANCACHE_IMAGE_PREFIX -u LANCACHE_IMAGE_CHANNEL -u LANCACHE_IMAGE_TAG \
        "${sot_env[@]}" "${role_env[@]}" COMPOSE_PROFILES="$profiles" docker compose "${env_args[@]}" "${files[@]}" "$@"
}
role_env_into() {
    local -n _role_out="$1"
    local env_file="$2" primary listen listen_https https_port name
    primary=$(get_env_var IP_HTTP "$env_file") || exit $?
    name=$(get_env_var DNS_SECONDARY_NAME "$env_file") || exit $?
    listen=$(get_env_var LISTEN_IP "$env_file") || exit $?
    listen_https=$(get_env_var LISTEN_IP_HTTPS "$env_file") || exit $?
    https_port=$(get_env_var DNS_HTTPS_HOST_PORT "$env_file") || exit $?
    _role_out=("ROLE_LOG_HOST=$primary" "ROLE_DNS_IP=$listen" "ROLE_DNS_HTTPS_IP=$listen_https"
        "ROLE_DNS_HTTPS_HOST_PORT=$https_port" "ROLE_CONFIG_MODE=rw"
        "ROLE_LOG_SUFFIX=${name:+-$name}")
}
stack_services_into() {
    local -n _stack_services_ref="$1"
    local list
    list=$(stack_compose "$2" "$3" config --services) || return $?
    mapfile -t _stack_services_ref <<< "$list"
}
manifest_mismatch_die() {
    local what="$1" want="$2" have="$3" i
    local -a w h
    mapfile -t w <<< "$want"
    mapfile -t h <<< "$have"
    for (( i = 0; i < ${#w[@]} || i < ${#h[@]}; i++ )); do
        if [[ "${w[i]-}" != "${h[i]-}" ]]; then
            die "$what: entry $(( i + 1 )) differs: source '${w[i]-<none>}', copy '${h[i]-<none>}'."
        fi
    done
    die "$what: the entry lists differ."
}
volume_copy_recorded() {
    local record="$1" volume="$2" dir="$3" state
    [[ -e "$record" ]] || return 1
    state=$(awk -F'|' -v v="$volume" -v d="$dir" '
        $1 == "rolledback" { ok = 0 }
        $1 == "copied" && $2 == v && $3 == d { ok = 1 }
        END { print ok + 0 }' "$record") \
        || die "Failed to read $record (exit $?)."
    [[ "$state" = "1" ]]
}
dir_first_entry() {
    find -H "$1" -mindepth 1 -maxdepth 1 -print -quit
}
copy_volume_to_dir() {
    local volume="$1" dir="$2" record="$3" rc=0 want have stage parent entries digest src
    local -a lines
    docker_volume_exists "$volume" || rc=$?
    if [[ "$rc" -eq 1 ]]; then
        print_skip "Copying Docker volume $volume: the volume does not exist"
        return 0
    fi
    [[ "$rc" -eq 0 ]] || die "Cannot check the Docker volume $volume; nothing was copied."
    if volume_copy_recorded "$record" "$volume" "$dir"; then
        print_ok "Kept $dir: its copy of $volume is already verified"
        return 0
    fi
    want=$(path_manifest "$volume") \
        || die "Cannot list the Docker volume $volume (exit $?); nothing was copied."
    entries=""
    if [[ -e "$dir" ]]; then
        entries=$(dir_first_entry "$dir") || die "Cannot read $dir (exit $?); nothing was copied."
    fi
    if [[ -n "$entries" ]]; then
        have=$(path_manifest "$dir") || die "Cannot list $dir (exit $?); nothing was copied."
        [[ "$have" == "$want" ]] \
            || manifest_mismatch_die "$dir already holds other data than $volume and was not changed" "$want" "$have"
    else
        parent=$(dirname -- "$dir")
        stage="$parent/.${dir##*/}.quickstart-copy"
        mkdir -p -- "$parent" || die "Failed to create $parent (exit $?)."
        rm -rf -- "$stage" || die "Failed to remove the unfinished copy $stage (exit $?)."
        src=$(volume_dir "$volume") || exit $?
        cp -a -- "$src" "$stage" \
            || die "Failed to copy the Docker volume $volume to $stage (exit $?); $dir was not changed."
        have=$(path_manifest "$stage") || die "Cannot list $stage (exit $?); $dir was not changed."
        [[ "$have" == "$want" ]] \
            || manifest_mismatch_die "The copy of $volume in $stage is incomplete; $dir was not changed" "$want" "$have"
        if [[ -e "$dir" ]]; then
            rmdir -- "$dir" || die "Failed to replace the empty $dir (exit $?)."
        fi
        mv -- "$stage" "$dir" || die "Failed to move $stage to $dir (exit $?)."
    fi
    digest=$(sha256sum <<< "$want") || die "Failed to hash the entry list of $volume (exit $?)."
    mapfile -t lines <<< "$want"
    printf 'copied|%s|%s|%s|%s\n' "$volume" "$dir" "${digest%% *}" "${#lines[@]}" >> "$record" \
        || die "Failed to record the copy of $volume in $record (exit $?)."
    print_ok "Copied $volume into $dir (${#lines[@]} entries, verified)"
}
prod_state_subdir() {
    local key="$1" rows row_key name sub
    rows=$(lancache_sot_list state_dir_keys runtime) || exit $?
    while read -r row_key name; do
        [[ "$row_key" == "$key" ]] || continue
        sub=$(prod_env_default "$name") || exit $?
        [[ "$sub" =~ ^[a-z0-9-]+$ ]] \
            || die "The SOT default of $name is no directory name: $sub"
        printf '%s\n' "$sub"
        return 0
    done <<< "$rows"
    die "The SOT runtime.state_dir_keys names no directory for $key."
}
prod_state_keys() {
    local rows row_key name
    rows=$(lancache_sot_list state_dir_keys runtime) || exit $?
    while read -r row_key name; do
        printf '%s\n' "$row_key"
    done <<< "$rows"
}
quickstart_volume_dirs() {
    local env_file="$1" rows volume key dir
    rows=$(lancache_sot_list quickstart_volume_keys runtime) || exit $?
    while read -r volume key; do
        dir=$(prod_state_dir_for_key "$key" "$env_file") || die "Cannot resolve the directory of $key (exit $?)."
        printf '%s %s\n' "$volume" "$dir"
    done <<< "$rows"
}
prod_state_dir_for_key() {
    local key="$1" env_file="$2" state="${3:-}" dir="" sub role_sub entry=""
    [[ -z "$env_file" ]] || dir=$(get_env_var "$key" "$env_file") \
        || die "Cannot read $key from $env_file (exit $?)."
    if [[ -z "$dir" ]]; then
        [[ -n "$state" || -z "$env_file" ]] || state=$(install_state_root "${env_file%/*}" "$env_file") \
            || die "Cannot resolve the state root of $env_file (exit $?)."
        [[ -n "$state" ]] || die "No LANCACHE_STATE_DIR for $key (env file: ${env_file:-none})."
        sub=$(prod_state_subdir "$key") || die "Cannot read the default directory of $key (exit $?)."
        dir="$state/$sub"
        role_sub=$(prod_state_role_sub "$key" "$env_file") || exit $?
        # What: old data in the flat dir stays put.
        # Why: a new default must not hide old zones.
        # From: Issue #1683 | PR #2020
        if [[ -n "$role_sub" && ! -d "$dir$role_sub" && -d "$dir" ]]; then
            entry=$(dir_first_entry "$dir") || die "Cannot read $dir (exit $?)."
        fi
        [[ -n "$entry" ]] || dir="$dir$role_sub"
    fi
    printf '%s\n' "$dir"
}
prod_state_role_sub() {
    local key="$1" env_file="$2" keys name role
    local -a role_keys=()
    keys=$(prod_env_default STATE_ROLE_KEYS) || exit $?
    read -ra role_keys <<< "$keys"
    list_has "$key" "${role_keys[@]}" || return 0
    if [[ -z "$env_file" ]] || ! install_dir_is secondary "${env_file%/*}"; then
        role=$(prod_env_default DNS_REPLICATION_ROLE) || exit $?
        printf '/%s\n' "$role"
        return 0
    fi
    role=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    name=$(secondary_name_of "${env_file%/*}") || exit $?
    printf '/%s/%s\n' "$role" "$name"
}
secondary_name_of() {
    local dir="${1%/}" name
    name=$(get_env_var DNS_SECONDARY_NAME "$dir/.env") || exit $?
    if [[ -z "$name" && "$dir" != "$PROD_STACK_REL" && "$dir" != */"$PROD_STACK_REL" ]]; then
        name="${dir##*/}"
    fi
    is_secondary_name "$name" \
        || die "No valid secondary name for $dir: set DNS_SECONDARY_NAME ($(secondary_name_rule)) or run setup.sh secondary --rotate."
    printf '%s\n' "$name"
}
migrate_legacy_ca() {
    local src env_file="$2" remove="${3:-0}" dest f to ca_file
    src=$(realpath -m "$1")
    [[ -f "$src/ca.crt" ]] || return 0
    dest=$(prod_state_dir_for_key CA_DIR "$env_file") || exit $?
    ca_file=$(prod_env_default CA_CERT_FILE) || exit $?
    mkdir -p "$dest" || die "Failed to create the CA state dir $dest (exit $?)."
    for f in "$src/ca."*; do
        # What: a legacy CA file's name in the SOT layout
        # Why: legacy names are fixed; the SOT owns the new
        # From: Issue #1683 | PR #1858
        case "${f##*/}" in
            ca.crt) to=$ca_file ;;
            ca.key) to=$(prod_env_default CA_KEY_FILE) || exit $? ;;
            ca.srl) to=$(prod_env_default CA_SERIAL_FILE) || exit $? ;;
            *) to=${f##*/} ;;
        esac
        if [[ ! -f "$dest/$ca_file" ]] || [[ ! -e "$dest/$to" ]]; then
            cp -p -- "$f" "$dest/$to" \
                || die "Failed to copy $f to $dest/$to (exit $?)."
        fi
        # What: the serial counter is not compared
        # Why: the running CA moves it on with each new cert
        # From: Issue #1683 | PR #1858
        if [[ "${f##*/}" = ca.srl ]]; then
            continue
        fi
        cmp -- "$f" "$dest/$to" \
            || die "Postcondition failed: $dest/$to is not the CA file $f; nothing counts as migrated."
    done
    # What: the source goes only after a good update
    # Why: a rollback to the old checkout still mounts it
    # From: Issue #1683 | PR #1858
    [[ "$remove" = 1 ]] || return 0
    rm -f -- "$src/ca."* || die "Failed to remove the legacy CA in $src (exit $?)."
    remove_empty_dirs_up "${src%/*}" "${src##*/}"
    print_ok "CA moved from $src to $dest"
}
resolve_stack_dir() {
    local dir out
    dir=$(realpath -m -- "$1") || die "Cannot resolve the path $1 (exit $?)."
    # What: <root>/current wins over an old root checkout
    # Why: after a move, the old code must not run again
    # From: Issue #1683 | PR #1858
    if [[ ! -f "$dir/docker-compose.yml" && -f "$dir/current/$PROD_COMPOSE_REL" ]]; then
        out="$dir/current/$PROD_STACK_REL"
    elif [[ ! -f "$dir/docker-compose.yml" && -f "$dir/$PROD_COMPOSE_REL" ]]; then
        out="$dir/$PROD_STACK_REL"
    else
        out="$dir"
    fi
    realpath -m -- "$out" || die "Cannot resolve the path $out (exit $?)."
}
restore_quickstart_mounts() {
    local old_dir="$1" old_env="$2" record="$3" json sources src rel commit entry empty_dir inside
    local missing="" tree meta path item perms
    local -a plan=()
    # What: only a git checkout can lose mount sources
    # Why: git history holds the files that were dropped
    # From: Issue #1683 | PR #1858
    [[ -e "$old_dir/.git" ]] || return 0
    install_missing_tools jq
    json=$(stack_compose "$old_dir" "$old_env" config --format json) \
        || die "Cannot read the compose config of $old_dir (exit $?); nothing was changed."
    sources=$(jq -r '.services[].volumes[]? | select(.type == "bind") | .source' <<< "$json") \
        || die "Cannot list the bind mounts of $old_dir (exit $?); nothing was changed."
    while IFS= read -r src; do
        # What: only mount sources inside the old checkout
        # Why: git does not touch paths outside of it
        # From: Issue #1683 | PR #1858
        [[ "$src" = "$old_dir"/* ]] || continue
        # What: an empty dir is missing if git had a file
        # Why: docker makes a missing mount source a dir
        # From: Issue #1683 | PR #1858
        empty_dir=0
        if [[ -d "$src" && ! -L "$src" ]]; then
            inside=$(dir_first_entry "$src") || die "Failed to list $src (exit $?)."
            [[ -z "$inside" ]] || continue
            empty_dir=1
        elif [[ -e "$src" ]]; then
            continue
        fi
        rel="${src#"$old_dir"/}"
        # What: first-parent commit on HEAD that dropped it
        # Why: its parent holds the copy the old stack used
        # From: Issue #1683 | PR #1858
        commit=$(git -C "$old_dir" log -1 --format=%H -m --first-parent --diff-filter=D -- "$rel") \
            || die "Failed to search the git history of $old_dir for $rel (exit $?)."
        entry=""
        if [[ -n "$commit" ]]; then
            entry=$(git -C "$old_dir" ls-tree "${commit}^" -- "$rel") \
                || die "Failed to read $rel in ${commit}^ (exit $?)."
        fi
        # What: plans a file or a whole dir found in git
        # Why: no write before every source is known
        # From: Issue #1683
        case "$entry" in
            100*" blob "*)
                plan+=("$commit|${entry%% *}|$rel|$empty_dir")
                ;;
            040000" tree "*)
                tree=$(git -C "$old_dir" ls-tree -r "${commit}^" -- "$rel") \
                    || die "Failed to read the tree $rel in ${commit}^ (exit $?)."
                while IFS=$'\t' read -r meta path; do
                    case "$meta" in
                        100644" blob "*|100755" blob "*) plan+=("$commit|${meta%% *}|$path|0") ;;
                        *) missing+=" $old_dir/$path (git mode ${meta%% *})" ;;
                    esac
                done <<< "$tree"
                ;;
            *)
                [[ "$empty_dir" = 1 ]] || missing+=" $src"
                ;;
        esac
    done <<< "$sources"
    [[ -z "$missing" ]] \
        || die "These mount sources are missing and git has no older copy:$missing. Restore them, then rerun setup.sh update. Nothing was changed."
    for item in "${plan[@]}"; do
        IFS='|' read -r commit perms rel empty_dir <<< "$item"
        src="$old_dir/$rel"
        # What: the restored file gets the mode git recorded
        # Why: git keeps only the executable bit of a file
        # From: Issue #1683 | PR #1858
        if [[ "$perms" = 100755 ]]; then perms=0755; else perms=0644; fi
        if [[ "$empty_dir" = 1 ]]; then
            rmdir -- "$src" || die "Failed to remove the empty dir $src (exit $?)."
        fi
        mkdir -p "${src%/*}" || die "Failed to create ${src%/*} (exit $?)."
        git -C "$old_dir" show "${commit}^:$rel" > "$src" || die "Failed to restore $src from git (exit $?)."
        chmod "$perms" "$src" || die "Failed to set the mode of $src (exit $?)."
        printf 'restored|%s\n' "$rel" >> "$record" || die "Failed to record $rel in $record (exit $?)."
        print_ok "Restored $rel for the old stack from git ${commit}^"
    done
}
remove_empty_dirs_up() {
    local root="$1" dir="$2"
    while [[ -n "$dir" ]]; do
        if [[ -d "$root/$dir" ]]; then
            rmdir --ignore-fail-on-non-empty -- "$root/$dir" || die "Failed to remove $root/$dir (exit $?)."
        fi
        if [[ "$dir" = */* ]]; then
            dir="${dir%/*}"
        else
            dir=""
        fi
    done
}
rollback_quickstart_migration() {
    local old_dir="$1" record="$2" stack_dir="$3" env_file="$4" stamp copies dir
    print_warn "Rolling back the migration; restarting the quickstart stack in $old_dir"
    stack_compose "$stack_dir" "$env_file" stop \
        || { print_error "Failed to stop the migrated stack (exit $?)."; return 1; }
    stamp=$(utc_stamp)
    copies=$(awk -F'|' '$1 == "rolledback" { delete c } $1 == "copied" { c[$3] = 1 } END { for (d in c) print d }' "$record") \
        || { print_error "Failed to read $record (exit $?)."; return 1; }
    while IFS= read -r dir; do
        [[ -n "$dir" && -e "$dir" ]] || continue
        mv -- "$dir" "$dir.rolledback-$stamp" \
            || { print_error "Failed to move $dir aside (exit $?)."; return 1; }
        print_warn "Moved the migrated copy $dir aside to $dir.rolledback-$stamp"
    done <<< "$copies"
    printf 'rolledback|%s\n' "$stamp" >> "$record" \
        || { print_error "Failed to record the rollback in $record (exit $?)."; return 1; }
    # What: "runs again" only for a healthy quickstart stack
    # Why: a restart that did not come up is a failure
    # From: Issue #1683 | PR #1858
    local rc=0
    stack_up "$old_dir" "$old_dir/.env" -d --wait-healthy || rc=$?
    case "$rc" in
        0) ;;
        3) print_error "Failed to restart the quickstart stack in $old_dir."; return 1 ;;
        *) print_error "The quickstart stack in $old_dir did not become healthy."; return 1 ;;
    esac
    print_ok "The quickstart stack in $old_dir runs again"
}
write_lancache_host_services() {
    local stack_dir="$1" manager
    manager=$(host_service_manager)
    HOST_SERVICES_AVAILABLE=1
    case "$manager" in
        systemd) write_lancache_systemd_units "$stack_dir" ;;
        openrc) write_lancache_openrc_services "$stack_dir" ;;
        *)
            HOST_SERVICES_AVAILABLE=0
            print_warn "Neither systemd nor OpenRC found — host services were not written."
            print_warn "Start the stack after a reboot with: $SCRIPT_DIR/setup.sh compose $stack_dir up -d"
            ;;
    esac
}
enable_stack_units() {
    host_unit_action "$STACK_UNIT" enable
    host_unit_action "$CONVERGE_TIMER_UNIT" enable
    print_ok "$(host_unit_name "$STACK_UNIT") enabled for boot"
    print_ok "$(host_unit_name "$CONVERGE_TIMER_UNIT") enabled for boot"
}
start_stack_units() {
    host_unit_action "$STACK_UNIT" start
    host_unit_action "$CONVERGE_TIMER_UNIT" start
}
stack_unit_install_dir() {
    local init_file out rc=0
    host_unit_exists "$STACK_UNIT" || return 0
    case "$(host_service_manager)" in
        systemd)
            out=$(systemctl show -p WorkingDirectory --value "$STACK_UNIT" 2>&1) || rc=$?
            [[ "$rc" -eq 0 ]] || die "Failed to read the directory of $STACK_UNIT (exit $rc): $out"
            [[ -z "$out" ]] || printf '%s\n' "$out"
            ;;
        openrc)
            init_file="$(prod_env_default OPENRC_INIT_DIR)/$(openrc_service_for_unit "$STACK_UNIT")" || exit $?
            sed -n 's/^[[:space:]]*[^[:space:]]* compose \(.*\) up -d$/\1/p' "$init_file" \
                || die "Failed to read $init_file (exit $?)."
            ;;
    esac
}
write_lancache_openrc_services() {
    local stack_dir="$1" setup_sh="$SCRIPT_DIR/setup.sh" defaults init_dir log_dir stop_seconds
    local name job
    defaults=$(runtime_defaults_list) || exit $?
    init_dir=$(runtime_default_in "$defaults" OPENRC_INIT_DIR) || exit $?
    log_dir=$(runtime_default_in "$defaults" OPENRC_LOG_DIR) || exit $?
    stop_seconds=$(runtime_default_in "$defaults" OPENRC_STOP_TIMEOUT_SECONDS) || exit $?
    local compose="${setup_sh} compose ${stack_dir}"
    cat > "$init_dir/$OPENRC_STACK_SERVICE" <<EOF || die "Failed to write $init_dir/$OPENRC_STACK_SERVICE."
#!/sbin/openrc-run
description="LanCache-NG"

depend() {
	need ${OPENRC_DOCKER_SERVICE}
}
start() {
	ebegin "Starting LanCache-NG"
	${compose} up -d
	eend \$?
}
stop() {
	ebegin "Stopping LanCache-NG"
	${compose} down
	eend \$?
}
depend() {
	need ${OPENRC_DOCKER_SERVICE}
}
write_lancache_systemd_units() {
    local stack_dir="$1" setup_sh="$SCRIPT_DIR/setup.sh" unit_dir
    local docker_unit="$DOCKER_UNIT" timer_target="timers.target" defaults
    local converge_minutes boot_minutes restart_seconds update_calendar update_spread
    defaults=$(runtime_defaults_list) || exit $?
    unit_dir=$(runtime_default_in "$defaults" SYSTEMD_UNIT_DIR) || exit $?
    converge_minutes=$(runtime_default_in "$defaults" CONVERGE_TIMER_INTERVAL_MINUTES) || exit $?
    boot_minutes=$(runtime_default_in "$defaults" CONVERGE_TIMER_BOOT_DELAY_MINUTES) || exit $?
    restart_seconds=$(runtime_default_in "$defaults" STACK_UNIT_RESTART_SECONDS) || exit $?
    update_calendar=$(runtime_default_in "$defaults" AUTO_UPDATE_TIMER_CALENDAR) || exit $?
    update_spread=$(runtime_default_in "$defaults" AUTO_UPDATE_TIMER_SPREAD) || exit $?
    # What: units run compose through setup.sh at run time
    # Why: overrides may change after the unit is written
    # From: Issue #1683 | PR #1858
    local compose="${setup_sh} compose ${stack_dir}"
    cat > "$unit_dir/$STACK_UNIT" <<EOF || die "Failed to write $STACK_UNIT."
[Unit]
Description=LanCache-NG
After=${docker_unit}
Requires=${docker_unit}

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=${stack_dir}
ExecStart=${compose} up -d
ExecStop=${compose} down
Restart=on-failure
RestartSec=${restart_seconds}

[Install]
WantedBy=multi-user.target
EOF
    # What: one convergence run per start
    # Why: converge-tick owns the steps; OpenRC runs it too
    # From: Issue #819
    cat > "$unit_dir/$CONVERGE_SERVICE_UNIT" <<EOF || die "Failed to write $CONVERGE_SERVICE_UNIT."
[Unit]
Description=LanCache-NG Convergence Check
After=${docker_unit}

[Service]
Type=oneshot
WorkingDirectory=${stack_dir}
ExecStart=${setup_sh} converge-tick ${stack_dir}
EOF
    cat > "$unit_dir/$CONVERGE_TIMER_UNIT" <<EOF || die "Failed to write $CONVERGE_TIMER_UNIT."
[Unit]
Description=LanCache-NG Convergence Timer

[Timer]
OnBootSec=${boot_minutes}min
OnUnitActiveSec=${converge_minutes}min
Unit=${CONVERGE_SERVICE_UNIT}

[Install]
WantedBy=${timer_target}
EOF
    # What: daily host-side update runs the on-disk setup.sh
    # Why: no container gets Docker socket write access
    # From: Issue #819
    cat > "$unit_dir/$AUTO_UPDATE_SERVICE_UNIT" <<EOF || die "Failed to write $AUTO_UPDATE_SERVICE_UNIT."
[Unit]
Description=LanCache-NG Scheduled Automatic Update
After=${docker_unit}
Requires=${docker_unit}

[Service]
Type=oneshot
WorkingDirectory=${stack_dir}
ExecStart=${setup_sh} auto-update ${stack_dir}
EOF
    # What: calendar with a spread; missed runs caught up
    # Why: installs must not all hit GHCR at the same minute
    # From: Issue #819
    cat > "$unit_dir/$AUTO_UPDATE_TIMER_UNIT" <<EOF || die "Failed to write $AUTO_UPDATE_TIMER_UNIT."
[Unit]
Description=LanCache-NG Scheduled Automatic Update Timer

[Timer]
OnCalendar=${update_calendar}
RandomizedDelaySec=${update_spread}
Persistent=true
Unit=${AUTO_UPDATE_SERVICE_UNIT}

[Install]
WantedBy=${timer_target}
EOF
    systemctl daemon-reload || die "systemctl daemon-reload failed (exit $?)."
}
git_tracked_changes() {
    git -C "$1" status --porcelain --untracked-files=no -- . "${@:2}" \
        || die "Failed to read the git status of $1 (exit $?)."
}
require_clean_repo() {
    local repo_dir="$1" changes
    changes=$(git_tracked_changes "$repo_dir") || exit $?
    [[ -z "$changes" ]] \
        || die "Existing repository at $repo_dir has local changes. Clean it first or remove $repo_dir, then rerun setup.sh."
}
sync_repo_to_code_ref() {
    local repo_dir="$1" ref="$2" commit

    require_clean_repo "$repo_dir"
    pin_channel_stack "$repo_dir" "$ref"
    commit=$(channel_ref_commit "$repo_dir" "$ref") || exit $?
    if git -C "$repo_dir" rev-parse --verify --quiet "refs/remotes/origin/$ref" > /dev/null; then
        git -C "$repo_dir" checkout -B "$ref" "$commit" \
            || die "Failed to set $ref of $repo_dir to $commit."
    else
        git -C "$repo_dir" checkout --detach "$commit" \
            || die "Failed to detach $repo_dir at $ref ($commit)."
    fi
}
channel_ref_commit() {
    local repo_dir="$1" ref="$2"
    git -C "$repo_dir" fetch --prune --tags origin \
        || die "Failed to refresh repository metadata for $repo_dir."
    # What: a channel branch: the commit of its images
    # Why: its tip may hold code no promoted image has
    # From: Issue #1683 | PR #2020
    if channel_follows_images "$ref"; then
        channel_stack_commit "$repo_dir" "$ref"
        return
    fi
    git -C "$repo_dir" rev-parse --verify --quiet "refs/remotes/origin/${ref}^{commit}" && return 0
    git -C "$repo_dir" rev-parse --verify --quiet "${ref}^{commit}" && return 0
    # What: a commit no branch or tag holds is fetched by id
    # Why: LANCACHE_SETUP_GIT_REF may name such a commit
    # From: Issue #1683
    git -C "$repo_dir" fetch --quiet origin "$ref" \
        && git -C "$repo_dir" rev-parse --verify --quiet "FETCH_HEAD^{commit}" && return 0
    die "Branch, tag or commit '$ref' is not on origin of $repo_dir; check LANCACHE_IMAGE_TAG or LANCACHE_SETUP_GIT_REF."
}
resolve_setup_bootstrap_ref() {
    printf '%s\n' "${LANCACHE_SETUP_GIT_REF:-}"
}
deploy_prod_repo_root() {
    local install_dir="$1"
    realpath -m "$install_dir/../.."
}
legacy_repo_root() {
    local root
    root=$(deploy_prod_repo_root "$1") || exit $?
    if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" && "$root" = "$(realpath -m "${LANCACHE_UPDATE_REPO:-}")" ]]; then
        root="$LANCACHE_UPDATE_SWITCHED_FROM"
    fi
    printf '%s\n' "$root"
}
deploy_prod_repo_input_paths() {
    local install_dir="$1" repo_root rels rel
    local -a composes
    install_dir_is prod "$install_dir" || return 0
    repo_root=$(deploy_prod_repo_root "$install_dir") || exit $?
    composes=("$install_dir"/docker-compose*.y*ml)
    [[ -e "${composes[0]}" ]] || return 0
    rels=$(awk '!/^[[:space:]]*#/ {
            while (match($0, /\.\.\/\.\.\/[^:" ]+/)) { print substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH) }
        }' "${composes[@]}") || die "Failed to read the compose files of $install_dir (exit $?)."
    rels=$(sort -u <<< "$rels")
    while IFS= read -r rel; do
        [[ -n "$rel" && -e "$repo_root/${rel#../../}" ]] && printf '%s\n' "$repo_root/${rel#../../}"
    done <<< "$rels"
    # What: success even when the last test is false
    # Why: a false && test would become its return value
    # From: Issue #1683 | PR #1858
    true
}
psl_file_is_valid() {
    local file="$1" markers marker
    local -a list=()
    [[ -s "$file" ]] || return 1
    markers=$(prod_env_default NGINX_PSL_MARKERS) || exit $?
    IFS=, read -ra list <<< "$markers"
    for marker in "${list[@]}"; do
        grep -qF -- "$marker" "$file" || return 1
    done
}
psl_backup_dir() {
    local sub
    sub=$(prod_env_default NGINX_PSL_BACKUP_SUBDIR) || exit $?
    printf '%s/%s\n' "$BACKUP_ROOT" "$sub"
}
psl_backup_list() {
    local dir="$1" f
    for f in "$dir"/*.gz; do
        if [[ -f "$f" ]]; then
            ls -1t -- "$dir"/*.gz
        fi
        break
    done
}
psl_backup() {
    local file="$1" name dir keep sum gz n=0 f list
    name=$(prod_env_default NGINX_PSL_FILE) || exit $?
    keep=$(prod_env_default NGINX_PSL_BACKUP_KEEP) || exit $?
    dir=$(psl_backup_dir) || exit $?
    mkdir -p "$dir" || die "Failed to create the PSL backup dir $dir (exit $?)."
    sum=$(sha256sum "$file") || die "Failed to hash $file (exit $?)."
    gz="$dir/${name%.*}-${sum%% *}.${name##*.}.gz"
    if [[ ! -s "$gz" ]]; then
        write_file_atomically "$gz" 0644 -- gzip -c "$file" \
            || die "Failed to back up $file to $gz (exit $?)."
    fi
    touch "$gz" || die "Failed to mark $gz as newest backup (exit $?)."
    list=$(psl_backup_list "$dir") || die "Failed to list the PSL backups in $dir (exit $?)."
    while IFS= read -r f; do
        [[ -n "$f" ]] || continue
        n=$((n + 1))
        [[ "$n" -le "$keep" ]] || rm -f -- "$f" || die "Failed to remove the old PSL backup $f (exit $?)."
    done <<< "$list"
    print_ok "Old Public Suffix List backed up to $gz"
}
psl_restore_backup() {
    local dest="$1" tmp="$2" dir f list
    dir=$(psl_backup_dir) || exit $?
    list=$(psl_backup_list "$dir") || die "Failed to list the PSL backups in $dir (exit $?)."
    while IFS= read -r f; do
        [[ -n "$f" ]] || continue
        gzip -dc "$f" > "$tmp" || continue
        psl_file_is_valid "$tmp" || continue
        write_file_atomically "$dest" 0644 < "$tmp" || die "Failed to restore $f to $dest (exit $?)."
        print_warn "Public Suffix List restored from backup $f"
        return 0
    done <<< "$list"
    return 1
}
ensure_public_suffix_list() {
    local repo_root="$1" name url rel dir dest tmp
    name=$(prod_env_default NGINX_PSL_FILE) || exit $?
    url=$(prod_env_default NGINX_PSL_URL) || exit $?
    rel=$(prod_env_default NGINX_PSL_REPO_DIR) || exit $?
    dir="$repo_root/$rel"
    dest="$dir/$name"
    print_step "Loading the Public Suffix List"
    install_missing_tools curl
    tmp=$(mktemp) || die "Failed to create a temporary file (exit $?)."
    if curl -fsSL --retry 3 -o "$tmp" "$url" && psl_file_is_valid "$tmp"; then
        if [[ -f "$dest" ]] && cmp -s "$tmp" "$dest"; then
            rm -f -- "$tmp"
            print_ok "Public Suffix List is current"
            return 0
        fi
        if psl_file_is_valid "$dest"; then
            psl_backup "$dest"
        fi
        write_file_atomically "$dest" 0644 < "$tmp" \
            || die "Failed to put the Public Suffix List in $dest (exit $?)."
        rm -f -- "$tmp"
        print_ok "Public Suffix List updated from $url"
        return 0
    fi
    if psl_file_is_valid "$dest"; then
        rm -f -- "$tmp"
        print_warn "No valid Public Suffix List from $url; the current list stays."
        return 0
    fi
    if psl_restore_backup "$dest" "$tmp"; then
        rm -f -- "$tmp"
        return 0
    fi
    rm -f -- "$tmp"
    die "No valid Public Suffix List: the download from $url failed and no backup exists. Check network access and run setup.sh again."
}
phc_env_form() {
    printf '%s' "$1" | base64 -w 0 | tr '+/' '-_' | tr -d '='
}
set_ui_password_hash() {
    local env_file="$1" password="$2" salt args phc hash
    local -a argon_args=()
    # What: the argon2 tool takes at most 127 bytes
    # Why: a clear text before any step, not its error
    # From: Issue #1683 | PR #2020
    [[ "${#password}" -le 127 ]] \
        || die "The Admin UI password is longer than 127 characters; choose a shorter one."
    install_missing_tools argon2
    args=$(prod_env_default SETUP_ARGON2_ARGS) || exit $?
    read -ra argon_args <<< "$args"
    salt=$(secret_generator_output UI_AUTH_PASSWORD_HASH hex32) || exit $?
    phc=$(printf '%s' "$password" | argon2 "${salt:0:32}" -id -e "${argon_args[@]}") \
        || die "Failed to hash the Admin UI password (exit $?); ${env_file} holds no password hash."
    hash=$(phc_env_form "$phc") || die "Failed to encode the Admin UI password hash (exit $?)."
    set_env_key UI_AUTH_PASSWORD_HASH "$hash" "$env_file"
}
ensure_ui_password_hash() {
    local env_file="$1" password user hash
    if env_key_has_usable_secret UI_AUTH_PASSWORD "$env_file"; then
        password=$(get_env_var UI_AUTH_PASSWORD "$env_file") || exit $?
        set_ui_password_hash "$env_file" "$password"
        remove_env_key UI_AUTH_PASSWORD "$env_file"
        print_ok "Admin UI password stored as an Argon2id hash; the plaintext value was removed"
        return 0
    fi
    # What: drops an empty or placeholder plaintext key
    # Why: only the hash is kept; the key must not linger
    # From: Issue #1683 | PR #1912
    remove_env_key UI_AUTH_PASSWORD "$env_file"
    user=$(get_env_var UI_AUTH_USER "$env_file") || exit $?
    hash=$(get_env_var UI_AUTH_PASSWORD_HASH "$env_file") || exit $?
    # What: a user without a hash gets a new password
    # Why: the UI needs both; the plaintext is shown once
    # From: Issue #1683 | PR #1912
    [[ -n "$user" && -z "$hash" ]] || return 0
    password=$(generate_managed_secret UI_AUTH_PASSWORD ui) || exit $?
    set_ui_password_hash "$env_file" "$password"
    print_ok "Generated missing Admin UI password because UI_AUTH_USER is set"
    print_ok "Admin UI user $user, password: ${BOLD}${password}${RESET}"
    print_warn "Note the password now; only its hash is stored."
}
prod_env_default() {
    local list
    list=$(runtime_defaults_list) || exit $?
    runtime_default_in "$list" "$1"
}
env_or_sot_default() {
    local value
    value=$(get_env_var "$1" "$2") || exit $?
    [[ -n "$value" ]] || value=$(prod_env_default "$1") || exit $?
    printf '%s\n' "$value"
}
shell_or_env_value() {
    local key="$1" env_file="${2:-}" value="${!1:-}"
    if [[ -z "$value" && -n "$env_file" && -f "$env_file" ]]; then
        value=$(get_env_var "$key" "$env_file") || exit $?
    fi
    printf '%s\n' "$value"
}
ensure_default_install_dir() {
    [[ -n "${DEFAULT_INSTALL_DIR:-}" ]] && return 0
    DEFAULT_INSTALL_DIR=$(prod_env_default LANCACHE_STATE_DIR) || exit $?
}
runtime_defaults_list() {
    local rows
    # What: rows parsed once per loaded SOT text
    # Why: a parse costs ~20 ms; a run asks dozens of times
    # From: Issue #1683 | PR #2017
    if [[ -n "${RUNTIME_DEFAULTS_ROWS:-}" ]]; then
        printf '%s\n' "$RUNTIME_DEFAULTS_ROWS"
        return 0
    fi
    rows=$(lancache_sot_list defaults runtime) || exit $?
    runtime_defaults_expand <<< "$rows"
}
runtime_defaults_expand() {
    awk '
        function ex(k, d,   v, n, s, l) {
            if (k in done) return val[k]
            if (d > 16) { print "runtime.defaults: @" k "@ refers to itself" > "/dev/stderr"; bad = 1; return "" }
            v = raw[k]
            while (match(v, /@[A-Za-z0-9_]+@/)) {
                s = RSTART; l = RLENGTH; n = substr(v, s + 1, l - 2)
                if (!(n in raw)) { print "runtime.defaults: " k " names @" n "@, which is no entry" > "/dev/stderr"; bad = 1; return v }
                v = substr(v, 1, s - 1) ex(n, d + 1) substr(v, s + l)
            }
            done[k] = 1; val[k] = v
            return v
        }
        NF { i = index($0, "="); k = substr($0, 1, i - 1); raw[k] = substr($0, i + 1); ord[++c] = k }
        END {
            for (j = 1; j <= c; j++) print ord[j] "=" ex(ord[j], 0)
            exit bad
        }' || die "The SOT runtime.defaults holds an unresolved @KEY@ reference."
}
runtime_default_in() {
    awk -v p="$2=" 'index($0, p) == 1 && !f { print substr($0, length(p) + 1); f = 1 } END { exit !f }' <<< "$1" \
        || die "The SOT runtime.defaults holds no default for $2."
}
sot_compose_env() {
    local env_file="${1:-}" state="${2:-}" keys key value list dir
    local -a words=()
    keys=$(lancache_sot_value compose_keys runtime) || exit $?
    list=$(runtime_defaults_list) || exit $?
    # What: key lists split by read -a, no glob
    # Why: an unquoted loop word would expand * or ?
    # From: Issue #1683 | PR #1858
    list_items_into words "$keys"
    for key in "${words[@]}"; do
        value=$(runtime_default_in "$list" "$key") || exit $?
        printf 'SOT_%s=%s\n' "$key" "$value"
    done
    # What: the first host machine-id file that exists.
    # Why: a missing bind source would become a directory.
    # From: Issue #871
    value=$(runtime_default_in "$list" HOST_MACHINE_ID_SOURCES) || exit $?
    read -ra words <<< "$value"
    for dir in "${words[@]}" ""; do
        [[ -z "$dir" || -f "$dir" || -c "$dir" ]] && break
    done
    [[ -n "$dir" ]] || die "No file of the SOT HOST_MACHINE_ID_SOURCES exists: $value."
    printf 'SOT_HOST_MACHINE_ID_SOURCE=%s\n' "$dir"
    keys=$(prod_state_keys) || exit $?
    list_items_into words "$keys"
    for key in "${words[@]}"; do
        dir=$(prod_state_dir_for_key "$key" "$env_file" "$state") || exit $?
        printf '%s=%s\n' "$key" "$dir"
    done
}
config_prod_moved_keys() {
    printf '%s\n' 'dns-standard PROXY_IP IP_HTTP' 'dns-ssl PROXY_IP IP_HTTPS' 'watchdog SSL_ENABLED' \
        'proxy CACHE_MAX_SIZE' 'proxy CACHE_MEM_MB' 'proxy CACHE_SLICE_SIZE' 'proxy CACHE_VALID_HIT' \
        'proxy CACHE_VALID_ANY' 'proxy CACHE_INACTIVE' 'proxy NGINX_UPSTREAM_RESOLVER' \
        'proxy PROXY_SECURITY_MODE' 'proxy PROXY_ALLOWED_CLIENT_CIDRS' 'dhcp DHCP_SUBNET' \
        'dhcp DHCP_RANGE_START' 'dhcp DHCP_RANGE_END' 'dhcp DHCP_GATEWAY' 'dhcp-proxy DHCP_SUBNET_START' \
        'dhcp-proxy DHCP_DNS_PRIMARY' 'dhcp-proxy DHCP_DNS_SECONDARY' 'dhcp-proxy UPSTREAM_DHCP_IP' \
        'dhcp-proxy DHCP_RELAY_LOCAL_ADDR' 'dhcp-proxy DHCP_PROXY_INTERFACE' 'dhcp-proxy DHCP_PROXY_ROUTER' \
        'dhcp-proxy DHCP_NTP_SERVERS' 'dhcp-proxy DHCP_PROXY_DOMAIN' 'dhcp-proxy DHCP_PROXY_BOOT_FILENAME' \
        'dhcp-proxy DHCP_PROXY_BOOT_SERVER' 'dhcp-proxy DHCP_PROXY_CUSTOM_OPTIONS' \
        'dhcp-proxy DHCP_PROXY_PXE_BOOT_SERVER' 'dhcp-proxy DHCP_PROXY_PXE_BOOT_FILENAME_BIOS' \
        'dhcp-proxy DHCP_PROXY_PXE_BOOT_FILENAME_UEFI' \
        'watchdog CACHE_VALID_DAYS' 'ntp NTP_UPSTREAM_SERVERS' 'ntp NTP_ALLOWED_CLIENT_CIDRS' \
        'cachehamster CACHEHAMSTER_URLS' 'proxy CACHE_MIN_FREE' 'dns-standard LOG_QUERIES' \
        'dns-standard ROOT_ZONE_MIRROR' 'dhcp DHCP_DOMAIN' 'dhcp DHCP_NTP_SERVERS' 'dhcp DHCP_DDNS_ENABLED'
}
adopt_moved_config_prod_keys() {
    local install_dir="$1" env_file="$2" step="$3" repo_root rows svc key target local_env raw current
    install_dir_is prod "$install_dir" || return 0
    repo_root=$(legacy_repo_root "$install_dir") \
        || die "Cannot resolve the repository root of $install_dir (exit $?)."
    rows=$(config_prod_moved_keys)
    # What: copy runs in the update, drop after it succeeds
    # Why: a failed update must never lose an operator value
    # From: Issue #1683 | PR #1858
    while read -r svc key target; do
        local_env="$repo_root/config/prod/$svc.local.env"
        env_raw_assignments "$key" "$local_env" exists only || continue
        if [[ "$step" = drop ]]; then
            remove_env_key "$key" "$local_env"
            print_ok "Moved $key from ${local_env##*/} into ${env_file##*/}${target:+ as $target}"
            continue
        fi
        raw=$(env_raw_assignments "$key" "$local_env" last) \
            || die "Cannot read $key from $local_env (exit $?)."
        if [[ -z "$target" ]]; then
            set_env_assignment "$key" "$raw" "$env_file"
            continue
        fi
        current=$(env_raw_assignments "$target" "$env_file" last) \
            || die "Cannot read $target from $env_file (exit $?)."
        [[ "$raw" == "$current" ]] \
            || die "$key=$raw in $local_env differs from $target=$current in $env_file; both must be the same address. Set $target, remove $key from $local_env, then rerun setup.sh update."
    done <<< "$rows"
    [[ "$step" = drop ]] || return 0
    # What: an emptied legacy <svc>.local.env is deleted
    # Why: AG-SETUP-001: config/prod files must be deleted
    # From: Issue #1683 | PR #1858
    local dir="$repo_root/config/prod" file left
    [[ -d "$dir" ]] || return 0
    for file in "$dir"/*.local.env; do
        [[ -f "$file" ]] || continue
        left=$(env_file_keys "$file") || exit $?
        if [[ -n "$left" ]]; then
            print_warn "Kept ${file##*/}: it still sets $(lines_joined ', ' "$left"), which no container reads. Move them into ${env_file##*/} or delete the file."
            continue
        fi
        # What: the file goes with its lock file
        # Why: only setup.sh writes config/prod; dir can go
        # From: Issue #1683 | PR #2020
        rm -f -- "$file" "$file.lock" || die "Failed to delete $file (exit $?)."
        print_ok "Deleted the emptied legacy file ${file##*/}"
    done
    remove_empty_dirs_up "${dir%/*}" "${dir##*/}"
}
config_prod_edited_files() {
    local repo_root="$1"
    [[ -e "$repo_root/.git" ]] || return 0
    git -C "$repo_root" diff --name-only HEAD -- 'config/prod/*.env' \
        || die "Failed to list edited config/prod files in $repo_root (exit $?)."
}
adopt_config_prod_edits() {
    local repo_root="$1" rel template local_env key raw head_raw head list in_head keys
    local -a changed
    list=$(config_prod_edited_files "$repo_root") || exit $?
    mapfile -t changed <<< "$list"
    for rel in "${changed[@]}"; do
        [[ -n "$rel" && "$rel" != *.local.env ]] || continue
        template="$repo_root/$rel"
        local_env="${template%.env}.local.env"
        in_head=$(git -C "$repo_root" ls-tree --name-only HEAD -- "$rel") \
            || die "Failed to look up $rel in HEAD of $repo_root (exit $?)."
        if [[ -z "$in_head" ]]; then
            print_warn "Leaving $rel unchanged: it is not part of the checkout"
            continue
        fi
        head=$(git -C "$repo_root" show "HEAD:$rel") \
            || die "Failed to read HEAD:$rel in $repo_root (exit $?)."
        if [[ ! -e "$template" ]]; then
            print_warn "Restoring $rel, which was deleted locally"
        else
            keys=$(env_file_keys "$template") || exit $?
            while IFS= read -r key; do
                [[ -n "$key" ]] || continue
                raw=$(env_raw_assignments "$key" "$template" last) \
                    || die "Cannot read $key from $template (exit $?)."
                head_raw=$(env_raw_assignments "$key" /dev/stdin last <<< "$head") \
                    || die "Cannot read $key from HEAD:$rel (exit $?)."
                if [[ "$raw" != "$head_raw" ]] || ! env_raw_assignments "$key" /dev/stdin exists only <<< "$head"; then
                    set_env_assignment "$key" "$raw" "$local_env"
                fi
            done <<< "$keys"
        fi
        git -C "$repo_root" checkout HEAD -- "$rel" \
            || die "Failed to restore $rel after moving its edits to ${local_env##*/}."
        print_ok "Moved local edits of $rel into ${local_env##*/}"
    done
}
replace_literal_in_file() {
    local file="$1" text
    [[ -n "$2" ]] || die "Refusing to replace an empty string in $file."
    # What: the new text is complete before it is written
    # Why: a failed awk must leave the file as it was
    # From: Issue #1683 | PR #2017
    text=$(OLD_TEXT="$2" NEW_TEXT="$3" awk '{
        old = ENVIRON["OLD_TEXT"]; new = ENVIRON["NEW_TEXT"]; out = ""
        while ((i = index($0, old)) > 0) { out = out substr($0, 1, i - 1) new; $0 = substr($0, i + length(old)) }
        print out $0
    }' "$file" && printf x) || die "Failed to rewrite $file (exit $?); it was not changed."
    printf '%s' "${text%x}" | write_file_atomically "$file" \
        || die "Failed to write $file (exit $?)."
}
require_env_value_for_update() {
    local key="$1" env_file="$2" value
    value=$(get_env_var "$key" "$env_file") || exit $?
    [[ -n "$value" ]] \
        || die "$key is missing or empty in $env_file. Set it before running setup.sh update."
}
require_separate_lan_ips() {
    local first="${3:-IP_HTTP}" second="${4:-IP_HTTPS}"
    is_valid_ipv4 "$1" || die "$first is not a valid IPv4 address: $1"
    is_valid_ipv4 "$2" || die "$second is not a valid IPv4 address: $2"
    [[ "$1" != "$2" ]] || die "$first and $second must be different."
}
secondary_https_bind() {
    local -n _hb_ref="$1"
    local http_bind="$2" keep="$3" dns_port
    dns_port=$(prod_env_default DNS_PORT) || exit $?
    choose_bind_ip "$1" "$dns_port" "$keep" 1 \
        || die "No usable secondary https bind IP on port ${dns_port} (exit $?; see above). Re-run with --listen-ip-https <ip> after freeing the port."
    require_separate_lan_ips "$http_bind" "$_hb_ref" "the http bind IP" "the https bind IP"
    print_ok "Secondary https DNS bind IP: ${_hb_ref}"
}
ensure_secret_env_key() {
    local key="$1" env_file="$2" owner="$3" value current
    current=$(get_env_var "$key" "$env_file") || exit $?
    value=$(get_or_generate_secret "$key" "$env_file" "$owner") || exit $?
    [[ "$value" != "$current" ]] || return 0
    set_env_key "$key" "$value" "$env_file"
    print_ok "Generated missing or placeholder secret: $key"
}
cache_size_gb_from_env() {
    local cache_max_size="$1"
    cache_max_size="${cache_max_size,,}"
    cache_max_size="${cache_max_size%g}"
    uint_in_range "$cache_max_size" 1 || return 1
    printf '%s\n' "$(( 10#$cache_max_size ))"
}
assert_prebuilt_image_platform_supported() {
    local arch platform
    host_arch_and_platform arch platform
    print_ok "Host architecture ${arch} maps to image platform ${platform}"
}
require_docker_buildx() {
    local purpose="$1" out
    command_available docker || die "docker is required to ${purpose}."
    out=$(docker buildx version 2>&1) \
        || die "docker buildx is required to ${purpose} (exit $?: ${out}). Install the ${DOCKER_BUILDX_PLUGIN} package, then rerun setup.sh."
}
host_arch_and_platform() {
    local -n _arch_ref="$1" _platform_ref="$2"
    _arch_ref=$(uname -m) || die "uname -m failed (exit $?)."
    _platform_ref=$(host_image_platform "$_arch_ref") \
        || die "This host's architecture '${_arch_ref}' has no container image platform; LanCache-NG cannot run here."
}
host_image_platform() {
    case "$1" in
        x86_64|amd64) printf 'linux/amd64\n' ;;
        aarch64|arm64) printf 'linux/arm64\n' ;;
        armv7l|armv7) printf 'linux/arm/v7\n' ;;
        armv6l|armv6) printf 'linux/arm/v6\n' ;;
        i386|i686) printf 'linux/386\n' ;;
        ppc64le|s390x|riscv64) printf 'linux/%s\n' "$1" ;;
        *) return 1 ;;
    esac
}
assert_resolved_image_tag_platform_supported() {
    local registry="$1" prefix="$2" tag="$3"
    local arch platform image single_platform inspect_text discovered_platforms plat_line plat_found=0

    host_arch_and_platform arch platform

    require_docker_buildx "verify that image tag '${tag}' publishes a ${platform} image before continuing"

    image="${registry}/${prefix}/dns:${tag}"

    single_platform=$(docker buildx imagetools inspect "$image" --format '{{if .Image}}{{.Image.OS}}/{{.Image.Architecture}}{{end}}' 2>&1) \
        || die "Failed to inspect ${image} to verify it publishes a ${platform} image (${single_platform}). Check network access and registry reachability, then rerun setup.sh."

    if [[ -n "$single_platform" && "$single_platform" != "<no value>/<no value>" && "$single_platform" != "unknown/unknown" ]]; then
        discovered_platforms="$single_platform"
    else
        inspect_text=$(docker buildx imagetools inspect "$image" 2>&1) \
            || die "Failed to inspect ${image} manifest to verify it publishes a ${platform} image (${inspect_text}). Check network access and registry reachability, then rerun setup.sh."
        discovered_platforms=$(printf '%s\n' "$inspect_text" | awk '$1 == "Platform:" && $2 != "unknown/unknown" { print $2 }' | sort -u)
    fi

    [[ -n "$discovered_platforms" ]] \
        || die "${image} did not expose any usable platform metadata; cannot verify ${platform} support for tag '${tag}'."

    # What: a line equal to the platform or below it counts
    # Why: a loop reads the whole list; no early-exit pipe
    # From: Issue #1377
    while IFS= read -r plat_line; do
        if [[ "$plat_line" == "$platform" || "$plat_line" == "$platform"/* ]]; then plat_found=1; fi
    done <<<"$discovered_platforms"
    [[ "$plat_found" -eq 1 ]] \
        || die "Image tag '${tag}' does not publish a ${platform} image for this ${arch} host (published: $(printf '%s' "$discovered_platforms" | tr '\n' ',' | sed 's/,$//')). Choose a tag or channel that publishes ${platform}, then rerun setup.sh."
}
host_service_manager() {
    if command_available systemctl && [[ -d /run/systemd/system ]]; then
        printf 'systemd\n'
    elif command_available rc-service && command_available rc-update && [[ -d /run/openrc ]]; then
        printf 'openrc\n'
    fi
}
openrc_service_for_unit() {
    case "$1" in
        "$STACK_UNIT") printf '%s\n' "$OPENRC_STACK_SERVICE" ;;
        "$CONVERGE_TIMER_UNIT") printf '%s\n' "$OPENRC_CONVERGE_SERVICE" ;;
        "$AUTO_UPDATE_TIMER_UNIT") printf '%s\n' "$OPENRC_AUTO_UPDATE_SERVICE" ;;
        "$DOCKER_UNIT") printf '%s\n' "$OPENRC_DOCKER_SERVICE" ;;
    esac
}
host_unit_exists() {
    local unit="$1" manager name init_dir out rc=0
    manager=$(host_service_manager)
    case "$manager" in
        systemd)
            out=$(systemctl list-unit-files --no-legend "$unit" 2>&1) || rc=$?
            [[ -n "$out" ]] || return 1
            [[ "$rc" -eq 0 ]] || die "Failed to look up the systemd unit $unit (exit $rc): $out"
            ;;
        openrc)
            name=$(openrc_service_for_unit "$unit")
            [[ -n "$name" ]] || return 1
            init_dir=$(prod_env_default OPENRC_INIT_DIR) || exit $?
            [[ -x "$init_dir/$name" ]]
            ;;
        *) return 1 ;;
    esac
}
host_unit_active() {
    local unit="$1" manager name out rc=0
    manager=$(host_service_manager)
    case "$manager" in
        systemd) systemctl is-active --quiet "$unit" ;;
        openrc)
            name=$(openrc_service_for_unit "$unit")
            [[ -n "$name" ]] || return 1
            out=$(rc-service "$name" status 2>&1) || rc=$?
            [[ "$rc" -eq 0 || "$rc" -eq 3 ]] \
                || print_warn "rc-service $name status ended with exit $rc: $out"
            [[ "$rc" -eq 0 ]]
            ;;
        *) return 1 ;;
    esac
}
host_unit_enabled() {
    local unit="$1" manager name runlevel
    manager=$(host_service_manager)
    case "$manager" in
        systemd) systemctl is-enabled --quiet "$unit" ;;
        openrc)
            name=$(openrc_service_for_unit "$unit")
            [[ -n "$name" ]] || return 1
            runlevel=$(rc-update show default) || die "rc-update show default failed (exit $?)."
            awk -v s="$name" '$1 == s && $2 == "|" { found = 1 } END { exit !found }' <<< "$runlevel"
            ;;
        *) return 1 ;;
    esac
}
host_unit_action() {
    local unit="$1" action="$2" manager name out rc=0 limit
    manager=$(host_service_manager)
    # What: a start or stop ends after the SOT stop limit
    # Why: a hung stop must not hold up setup.sh update
    # From: Issue #1683 | PR #1858
    limit=$(prod_env_default OPENRC_STOP_TIMEOUT_SECONDS) || exit $?
    limit=$(( limit + 60 ))
    case "$manager" in
        systemd) out=$(timeout "$limit" systemctl "$action" "$unit" 2>&1) || rc=$? ;;
        openrc)
            name=$(openrc_service_for_unit "$unit")
            [[ -n "$name" ]] || die "No OpenRC service stands for $unit."
            case "$action" in
                start|stop|restart) out=$(timeout "$limit" rc-service "$name" "$action" 2>&1) || rc=$? ;;
                enable) out=$(rc-update add "$name" default 2>&1) || rc=$? ;;
                disable) out=$(rc-update del "$name" default 2>&1) || rc=$? ;;
                *) die "Unknown service action: $action" ;;
            esac
            ;;
        *) die "Neither systemd nor OpenRC runs here; cannot $action $unit." ;;
    esac
    [[ "$rc" -ne 124 ]] || die "Could not $action ${name:-$unit} within $limit s: $out"
    [[ "$rc" -eq 0 ]] || die "Failed to $action ${name:-$unit} (exit $rc): $out"
}
host_unit_name() {
    local name=""
    [[ "$(host_service_manager)" != openrc ]] || name=$(openrc_service_for_unit "$1")
    printf '%s\n' "${name:-$1}"
}
host_unit_command() {
    local unit="$1" action="$2" manager name
    manager=$(host_service_manager)
    if [[ "$manager" = openrc ]]; then
        name=$(host_unit_name "$unit")
        case "$action" in
            enable) printf 'rc-update add %s default\n' "$name" ;;
            disable) printf 'rc-update del %s default\n' "$name" ;;
            *) printf 'rc-service %s %s\n' "$name" "$action" ;;
        esac
    else
        printf 'systemctl %s %s\n' "$action" "$unit"
    fi
}
pause_lancache_convergence_for_update() {
    CONVERGENCE_TIMER_WAS_ACTIVE=0
    CONVERGENCE_TIMER_WAS_ENABLED=0
    CONVERGENCE_SERVICE_WAS_ACTIVE=0

    local timer_exists=0 service_exists=0
    host_unit_exists "$CONVERGE_TIMER_UNIT" && timer_exists=1
    host_unit_exists "$CONVERGE_SERVICE_UNIT" && service_exists=1
    if [[ "$timer_exists" = "0" && "$service_exists" = "0" ]]; then
        return 0
    fi

    if [[ "$timer_exists" = "1" ]] && host_unit_active "$CONVERGE_TIMER_UNIT"; then
        CONVERGENCE_TIMER_WAS_ACTIVE=1
        print_step "Pausing convergence timer"
        host_unit_action "$CONVERGE_TIMER_UNIT" stop
    fi

    if [[ "$service_exists" = "1" ]] && host_unit_active "$CONVERGE_SERVICE_UNIT"; then
        CONVERGENCE_SERVICE_WAS_ACTIVE=1
        print_step "Stopping active convergence service"
        host_unit_action "$CONVERGE_SERVICE_UNIT" stop
        if host_unit_active "$CONVERGE_SERVICE_UNIT"; then
            die "$(host_unit_name "$CONVERGE_SERVICE_UNIT") is still active after stop; refusing to update concurrently."
        fi
    fi

    if [[ "$timer_exists" = "1" ]] && host_unit_enabled "$CONVERGE_TIMER_UNIT"; then
        CONVERGENCE_TIMER_WAS_ENABLED=1
        host_unit_action "$CONVERGE_TIMER_UNIT" disable
    fi
}
start_update_convergence_pause() {
    UPDATE_CONVERGENCE_PAUSED=0
    UPDATE_CONVERGENCE_COMPLETED=0
    trap resume_lancache_convergence_after_failed_update EXIT
    UPDATE_CONVERGENCE_PAUSED=1
    pause_lancache_convergence_for_update
}
resume_lancache_convergence_after_update() {
    local restart_service="${1:-false}"

    if [[ "$restart_service" = "true" ]] \
        && [[ "$CONVERGENCE_SERVICE_WAS_ACTIVE" = "1" ]] \
        && host_unit_exists "$CONVERGE_SERVICE_UNIT"; then
        host_unit_action "$CONVERGE_SERVICE_UNIT" start
    fi

    if ! host_unit_exists "$CONVERGE_TIMER_UNIT"; then
        return 0
    fi

    if [[ "$CONVERGENCE_TIMER_WAS_ENABLED" = "1" ]]; then
        host_unit_action "$CONVERGE_TIMER_UNIT" enable
    fi

    if [[ "$CONVERGENCE_TIMER_WAS_ACTIVE" = "1" ]]; then
        host_unit_action "$CONVERGE_TIMER_UNIT" start
    fi
}
resume_lancache_convergence_after_failed_update() {
    local exit_code=$?

    trap - EXIT
    if [[ "${UPDATE_CONVERGENCE_PAUSED:-0}" = "1" ]] \
        && [[ "${UPDATE_CONVERGENCE_COMPLETED:-0}" != "1" ]]; then
        print_warn "Update failed after pausing convergence; restoring convergence state."
        resume_lancache_convergence_after_update true
    fi

    exit "$exit_code"
}
pause_convergence_for_command() {
    [[ "${UPDATE_CONVERGENCE_PAUSED:-0}" != "1" ]] || return 0
    # What: sets the resume flag before the pause call
    # Why: a die inside pause still triggers the resume
    # From: Issue #1683 | PR #1858
    COMMAND_PAUSED_CONVERGENCE=1
    pause_lancache_convergence_for_update
}
resume_convergence_for_command() {
    [[ "${COMMAND_PAUSED_CONVERGENCE:-0}" = "1" ]] || return 0
    COMMAND_PAUSED_CONVERGENCE=0
    resume_lancache_convergence_after_update
}
pause_convergence_until_exit() {
    trap resume_convergence_for_command EXIT
    pause_convergence_for_command
}
rollback_update_after_env_failure() {
    local exit_code=$?

    trap - EXIT
    UPDATE_CONVERGENCE_COMPLETED=1
    rollback_stack_update "$_UPDATE_ROLLBACK_DIR" \
        || die_convergence_kept_paused "Preparing .env for the new code failed, and the rollback to the pre-update backup failed too." "$_UPDATE_ROLLBACK_DIR"
    resume_lancache_convergence_after_update
    print_error "Preparing .env for the new code failed (exit $exit_code); the update was rolled back."
    print_recovery_help "$_UPDATE_ROLLBACK_DIR"
    exit "$exit_code"
}
die_convergence_kept_paused() {
    local resume
    resume=$(convergence_resume_command) || exit $?
    die_with_recovery_help "$1 Manual recovery required.${resume:+ Convergence stays paused; after recovery run: $resume}" "$2"
}
print_recovery_help() {
    local dir="${1:-$DEFAULT_INSTALL_DIR}"
    print_error "Logs for a bug report: sudo $SCRIPT_DIR/setup.sh create-logs-for-issue $dir"
    print_error "Report the problem with that file at ${LANCACHE_REPO_URL}/issues"
}
die_with_recovery_help() {
    print_error "$1"
    print_recovery_help "${2:-}"
    exit 1
}
convergence_resume_command() {
    local resume="" cmd
    if [[ "$CONVERGENCE_TIMER_WAS_ENABLED" = "1" ]]; then
        resume=$(host_unit_command "$CONVERGE_TIMER_UNIT" enable)
    fi
    if [[ "$CONVERGENCE_TIMER_WAS_ACTIVE" = "1" ]]; then
        cmd=$(host_unit_command "$CONVERGE_TIMER_UNIT" start)
        resume="${resume:+$resume && }$cmd"
    fi
    printf '%s\n' "$resume"
}
is_release_tag() {
    local tag="$1" final pre
    final=$(lancache_sot_value tag_final release) || exit $?
    pre=$(lancache_sot_value tag_prerelease release) || exit $?
    [[ "$tag" =~ $final || "$tag" =~ $pre ]]
}
is_commit_image_tag() {
    local tag="$1" commit
    commit=$(lancache_sot_value tag_commit release) || exit $?
    [[ "$tag" =~ $commit ]]
}
validate_lancache_image_tag() {
    local tag="$1"

    case "$tag" in
        sha-*)
            # What: short or malformed sha- pin stops
            # Why: AG-REL-015: full 40-hex SHA only
            # From: Issue #1683 | PR #1912
            is_commit_image_tag "$tag" \
                || die "LANCACHE_IMAGE_TAG '$tag' is not sha-<40-hex commit SHA>. Set the full commit SHA, a vX.Y.Z tag or a channel."
            return 0
            ;;
    esac

    is_release_tag "$tag" \
        || die "LANCACHE_IMAGE_TAG must be sha-<40-hex commit SHA> or a vX.Y.Z / vX.Y.Z-rc.N release tag."
}
lancache_release_rows() {
    local kind="$1" sot="$LANCACHE_SOT" text="$LANCACHE_SOT_TEXT" rows counts n_channel n_release
    rows=$(awk '
        /^[^ #]/ { top = $0; sub(/:.*/, "", top); next }
        top != "release" || /^ *#/ || /^ *$/ { next }
        { depth = match($0, /[^ ]/) - 1; line = substr($0, depth + 1)
          key = line; sub(/:.*/, "", key); val = line; sub(/^[^:]*: */, "", val) }
        depth == 2 { sec = key; next }
        depth == 4 && sec == "channels" { ch = key; print "channel", ch; next }
        depth == 4 && sec == "retired_channels" { gsub(/^"|"$/, "", val); print "retired", key, val; next }
        depth == 6 && sec == "channels" && key == "release_tags" && val == "true" { print "release", ch; next }
        depth == 6 && sec == "channels" && key == "ref" { print "ref", ch, val; next }
        depth == 6 && sec == "channels" && key == "source_ref" { print "source", ch, val; next }
        depth == 6 && sec == "channels" && key == "former_names" {
            gsub(/^\[|\] *$/, "", val); n = split(val, list, / *, */)
            for (i = 1; i <= n; i++) if (list[i] != "") print "former", list[i], ch
        }' <<< "$text") || die "Failed to read the release block of ${sot}."
    counts=$(awk '$1 == "channel" { c++ } $1 == "release" { r++ }
        END { print c + 0, r + 0 }' <<< "$rows") || die "Failed to count the release rows of ${sot}."
    read -r n_channel n_release <<< "$counts"
    [[ "$n_channel" -ge 1 && "$n_release" -eq 1 ]] \
        || die "${sot} needs release channels and one release_tags channel."
    awk -v k="$kind" '$1 == k { sub(/^[^ ]+ /, ""); print }' <<< "$rows"
}
lancache_channel_words() {
    local channels formers
    channels=$(lancache_release_rows channel) || exit $?
    formers=$(lancache_release_rows former) || exit $?
    printf '%s\n' "$channels"
    awk '{ print $1 }' <<< "$formers"
}
validate_lancache_image_channel() {
    local channel="$1" accepted reason valid
    accepted=$(lancache_channel_words) || exit $?
    [[ -z "$channel" ]] || ! list_has "$channel" "$accepted" || return 0
    valid=$(lancache_release_rows channel) || exit $?
    valid=$(lines_joined ' ' "$valid")
    reason=$(retired_channel_reason "$channel") || exit $?
    [[ -z "$reason" ]] \
        || die "LANCACHE_IMAGE_CHANNEL=$channel is no longer supported ($reason). Set LANCACHE_IMAGE_CHANNEL to one of: $valid; then re-run setup.sh."
    die "LANCACHE_IMAGE_CHANNEL must be one of: $valid."
}
derive_release_archive_image_tag() {
    local version tag tags line git_stderr git_status
    local -a safe_dir_opt=()

    # What: a .git entry means a real git checkout
    # Why: git errors must not read as no checkout
    # From: Issue #1683 | PR #1858
    if [[ -e "$SCRIPT_DIR/.git" ]]; then
        if git_stderr=$(git -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree 2>&1); then
            git_status=0
        else
            git_status=$?
        fi

        if [[ "$git_status" -ne 0 ]]; then
            if [[ "$git_stderr" == *"detected dubious ownership"* ]]; then
                # What: trusts the path git names on stderr
                # Why: bind mounts trigger dubious ownership
                # From: Issue #1683 | PR #1858
                local dubious_path="$SCRIPT_DIR"
                local dubious_first_line="${git_stderr%%$'\n'*}"
                if [[ "$dubious_first_line" =~ dubious\ ownership\ in\ repository\ at\ \'(.+)\' ]]; then
                    dubious_path="${BASH_REMATCH[1]}"
                fi
                safe_dir_opt=(-c "safe.directory=$dubious_path")
                printf 'Note: %s has different file ownership than the current user; trusting it for this run only (see: git help safe.directory).\n' "$dubious_path" >&2
            else
                printf 'Warning: %s contains a .git directory but git rejected it:\n%s\nSet LANCACHE_IMAGE_TAG or LANCACHE_IMAGE_CHANNEL to override.\n' "$SCRIPT_DIR" "$git_stderr" >&2
            fi
        fi

        if git_stderr=$(git "${safe_dir_opt[@]}" -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree 2>&1); then
            if ! tags=$(git "${safe_dir_opt[@]}" -C "$SCRIPT_DIR" tag --points-at HEAD); then
                printf 'Failed to list the tags at HEAD of %s.\n' "$SCRIPT_DIR" >&2
                return 2
            fi
            [[ -n "$tags" ]] || return 1
            tag=""
            while IFS= read -r line; do
                is_release_tag "$line" && tag+="${tag:+$'\n'}$line"
            done <<< "$tags"
            if [[ -z "$tag" ]]; then
                printf 'Invalid release tag from git checkout: %s\n' "$(lines_joined ' ' "$tags")" >&2
                return 2
            fi
            if [[ "$tag" == *$'\n'* ]]; then
                printf 'Several release tags point at HEAD: %s\n' "$(lines_joined ' ' "$tag")" >&2
                return 2
            fi
            printf '%s\n' "$tag"
            return 0
        fi
        # What: falls through to the archive tag below
        # Why: git still refuses the .git after the retry
        # From: Issue #1683 | PR #1858
        printf 'Warning: git still rejects %s:\n%s\nUsing the archive tag, if any.\n' "$SCRIPT_DIR" "$git_stderr" >&2
    fi

    # What: the tag git wrote into this source archive
    # Why: the version is the tag; no SOT copy of it
    # From: Issue #1683 | PR #1858
    tag="$LANCACHE_ARCHIVE_REF"
    [[ "$tag" != *"Format:"* ]] || return 1
    is_release_tag "$tag" || return 1
    printf '%s\n' "$tag"
}
validate_lancache_image_registry() {
    local registry="$1"
    [[ "$registry" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*(:[0-9]+)?$ ]] \
        || die "LANCACHE_IMAGE_REGISTRY must be a registry hostname with an optional port."
}
validate_lancache_image_prefix() {
    local prefix="$1"
    [[ "$prefix" =~ ^[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*$ ]] \
        || die "LANCACHE_IMAGE_PREFIX must be a slash-separated image namespace."
}
resolve_lancache_image_registry() {
    local env_file="${1:-}" registry

    registry=$(shell_or_env_value LANCACHE_IMAGE_REGISTRY "$env_file") || exit $?
    if [[ -z "$registry" ]]; then
        registry=$(lancache_sot_value registry release) || exit $?
    fi
    validate_lancache_image_registry "$registry"
    printf '%s\n' "$registry"
}
resolve_lancache_image_prefix() {
    local env_file="${1:-}" prefix

    prefix=$(shell_or_env_value LANCACHE_IMAGE_PREFIX "$env_file") || exit $?
    prefix="${prefix:-${LANCACHE_REPO_URL#https://github.com/}}"
    validate_lancache_image_prefix "$prefix"
    printf '%s\n' "$prefix"
}
resolve_lancache_image_channel() {
    local env_file="${1:-}" channel tag release

    channel=$(shell_or_env_value LANCACHE_IMAGE_CHANNEL "$env_file") || exit $?
    tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
    channel=$(lancache_channel_of "$channel" "$tag") || exit $?

    release=$(lancache_release_rows release) || exit $?
    channel="${channel:-$release}"
    validate_lancache_image_channel "$channel"
    lancache_stack_pointer_channel_for "$channel"
}
lancache_channel_of() {
    local channel="$1" tag="$2" kind
    if [[ -z "$channel" ]]; then
        kind=$(lancache_tag_kind "$tag") || exit $?
        [[ "$kind" != channel ]] || channel="$tag"
    fi
    printf '%s\n' "$channel"
}
lancache_tag_kind() {
    local tag="$1" words
    [[ -n "$tag" ]] || return 0
    words=$(lancache_channel_words) || exit $?
    if list_has "$tag" "$words"; then
        printf 'channel\n'
    elif [[ "$tag" == sha-* || "$tag" == v[0-9]* ]]; then
        printf 'fixed\n'
    fi
}
lancache_stack_pointer_channel_for() {
    local channel="$1" formers target
    formers=$(lancache_release_rows former) || exit $?
    target=$(awk -v a="$channel" '$1 == a { print $2; exit }' <<< "$formers")
    printf '%s\n' "${target:-$channel}"
}
lancache_channel_source_branches() {
    local sources
    sources=$(lancache_release_rows source) || exit $?
    awk '{ sub(/^refs\/heads\//, "", $2); print $1, $2 }' <<< "$sources"
}
lancache_channel_branches() {
    local pairs
    pairs=$(lancache_channel_source_branches) || exit $?
    awk '{ print $2 }' <<< "$pairs"
}
is_channel_branch() {
    local branches
    branches=$(lancache_channel_branches) || exit $?
    list_has "$1" "$branches"
}
lancache_channel_branch_words() {
    local pairs words
    pairs=$(lancache_channel_source_branches) || exit $?
    words=$(awk '{ print $2 " (" $1 ")" }' <<< "$pairs") || die "Failed to format the channel branches (exit $?)."
    lines_joined ' or ' "$words"
}
lancache_channel_code_ref() {
    local channel="$1" tag="$2" pairs ref kind
    kind=$(lancache_tag_kind "$tag") || exit $?
    if [[ "$kind" = fixed ]]; then
        # What: sha-<commit> is a commit, vX.Y.Z a tag
        # Why: the image tag says which tree built it
        # From: Issue #1683 | PR #1858
        printf '%s\n' "${tag#sha-}"
        return 0
    fi
    channel=$(lancache_stack_pointer_channel_for "$channel") || exit $?
    pairs=$(lancache_channel_source_branches) || exit $?
    ref=$(awk -v c="$channel" '$1 == c { print $2; exit }' <<< "$pairs")
    [[ -n "$ref" ]] || die "${LANCACHE_SOT} defines no release.channels.${channel}.source_ref."
    printf '%s\n' "$ref"
}
lancache_image_ref_vars() {
    local vars text
    # What: the compose text from the checkout or the ref
    # Why: a curl|bash secondary has no $PROD_COMPOSE file
    # From: Issue #1683
    text=$(lancache_repo_file_text "$PROD_COMPOSE_REL") || exit $?
    vars=$(sed -nE 's/^ *image: \$\{(LANCACHE_IMAGE_REF_([A-Z_]+)):\?.*$/\1 \2/p' <<< "$text" \
        | awk '{ print $1, tolower($2) }' | sort -u) \
        || die "Failed to read the first-party image refs from $PROD_COMPOSE."
    [[ -n "$vars" ]] || die "$PROD_COMPOSE declares no LANCACHE_IMAGE_REF_* image; cannot pin a channel."
    printf '%s\n' "$vars"
}
lancache_sot_read() {
    local kind="$1" key="$2" block="$3" sot="$LANCACHE_SOT" text="$LANCACHE_SOT_TEXT" value
    value=$(awk -v b="${block}:" -v k="  ${key}:" -v kind="$kind" '
        function unq(s) { sub(/^"/, "", s); sub(/"$/, "", s); return s }
        $0 == b { f = 1; next }
        f && /^[^ #]/ { exit }
        f && !l && kind == "value" && index($0, k) == 1 {
            v = substr($0, length(k) + 1); sub(/^ +/, "", v); print unq(v); exit
        }
        f && !l && kind == "list" && $0 == k { l = 1; next }
        l && /^    - / { print unq(substr($0, 7)); next }
        l && /^    #/ { next }
        l { exit }' <<< "$text") \
        || die "Failed to read ${block}.${key} from ${sot}."
    [[ -n "$value" ]] || die "${sot} defines no ${block}.${key} ${kind}."
    printf '%s\n' "$value"
}
lancache_sot_value() {
    lancache_sot_read value "$1" "$2"
}
lancache_sot_list() {
    lancache_sot_read list "$1" "$2"
}
volume_dir() {
    local rows dir
    rows=$(docker volume inspect --format '{{.Mountpoint}}|{{with .Options}}{{index . "device"}}{{end}}' "$1") \
        || die "Cannot read the Docker volume $1 (exit $?)."
    # What: the device of a bind volume, else its mountpoint
    # Why: Docker mounts a bind volume only while it is used
    # From: Issue #1683 | PR #2020
    dir="${rows#*|}"
    [[ "$dir" = /* ]] || dir="${rows%%|*}"
    [[ -d "$dir" && -r "$dir" && -x "$dir" ]] \
        || die "The Docker volume $1 is at $dir, which is not readable here. Run setup.sh as root on the Docker host."
    printf '%s\n' "$dir"
}
volume_file() {
    local dir
    dir=$(volume_dir "$1") || return $?
    [[ ! -e "$dir/$2" ]] || cat -- "$dir/$2"
}
lancache_promote_lock_held() {
    local lock_ref="$1" out
    out=$(git -C "${LOCK_REPO:-$SCRIPT_DIR}" ls-remote origin "$lock_ref") \
        || die "Failed to read the promote lock ${lock_ref} from origin (exit $?). A channel install needs the git checkout's origin; set LANCACHE_IMAGE_TAG to a vX.Y.Z tag otherwise."
    [[ -n "$out" ]]
}
plain_digest() {
    local text="$1"
    if [[ ! "$text" =~ ^sha256:[0-9a-f]{64}$ && "$text" =~ (^|$'\n')Digest:[[:space:]]+(sha256:[0-9a-f]{64}) ]]; then
        text="${BASH_REMATCH[2]}"
    fi
    printf '%s\n' "$text"
}
lancache_channel_ref_pass() {
    local registry="$1" prefix="$2" pointer_channel="$3" vars="$4" var slug ref digest
    local release testing
    release=$(lancache_release_rows release) || exit $?
    testing=$(lancache_testing_channel) || exit $?
    while read -r var slug; do
        ref="${registry}/${prefix}/${slug}:${pointer_channel}"
        if ! digest=$(docker buildx imagetools inspect "$ref" --format '{{.Manifest.Digest}}' 2>&1); then
            # What: a missing image is no network fault.
            # Why: not found: the channel lacks this image.
            # From: Issue #1683 | PR #1980
            [[ "$digest" != *"not found"* ]] \
                || die "${ref} does not exist: channel '${pointer_channel}' has no '${slug}' image. This checkout may need another channel, e.g. LANCACHE_IMAGE_CHANNEL=${testing} ./setup.sh install."
            if [[ "$pointer_channel" = "$release" ]]; then
                cat >&2 <<EOF

${RED}✗${RESET} Cannot resolve the '${release}' release channel.

To proceed, choose one of these options:

  1. Check the network access to the registry, then run setup.sh again.

  2. Pin to a specific release version or commit (immutable):
     LANCACHE_IMAGE_TAG=vX.Y.Z ./setup.sh install
     LANCACHE_IMAGE_TAG=sha-<40-hex commit SHA> ./setup.sh install

  3. Use the '${testing}' channel (experimental, may break, not for production):
     LANCACHE_IMAGE_CHANNEL=${testing} ./setup.sh install

For details on release channels and their stability, see:
  docs/combined-release-and-checklist.md

EOF
                die "Cannot resolve the ${release} channel image ${ref} (${digest})."
            fi
            die "Failed to resolve ${ref} to a digest (${digest}). Check registry access or set LANCACHE_IMAGE_TAG to an immutable sha-* / vX.Y.Z tag."
        fi
        digest=$(plain_digest "$digest")
        [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] \
            || die "${ref} returned an invalid digest: ${digest:-<empty>}."
        printf '%s=%s/%s/%s@%s\n' "$var" "$registry" "$prefix" "$slug" "$digest"
    done <<< "$vars"
}
lancache_channel_image_refs() {
    local env_file="$1" channel="$2"
    local registry prefix pointer_channel vars max backoff lock_ref n=1 first second reason line changed
    local install_channel
    pointer_channel=$(lancache_stack_pointer_channel_for "$channel") || exit $?
    registry=$(resolve_lancache_image_registry "$env_file") \
        || die "Cannot resolve the image registry for channel ${channel} (exit $?)."
    prefix=$(resolve_lancache_image_prefix "$env_file") \
        || die "Cannot resolve the image prefix for channel ${channel} (exit $?)."
    vars=$(lancache_image_ref_vars) \
        || die "Cannot list the first-party images for channel ${channel} (exit $?)."
    max=$(lancache_sot_value install_lock_tries release) \
        || die "Cannot read release.install_lock_tries (exit $?)."
    backoff=$(lancache_sot_value install_lock_poll_seconds release) \
        || die "Cannot read release.install_lock_poll_seconds (exit $?)."
    lock_ref=$(lancache_sot_value promote_lock_ref release) \
        || die "Cannot read release.promote_lock_ref (exit $?)."
    lock_ref="${lock_ref}/${pointer_channel}"

    require_docker_buildx "resolve LANCACHE_IMAGE_CHANNEL=${channel}"

    printf '\n%s%s▶ Resolving image channel %s%s\n' "${BOLD}" "${CYAN}" "$channel" "${RESET}" >&2
    # What: every non-default pointer warns on each run
    # Why: the other channels are untested daily builds
    # From: Issue #1683 | PR #1858
    install_channel=$(lancache_sot_value install_channel release) \
        || die "Cannot read release.install_channel (exit $?)."
    install_channel=$(lancache_stack_pointer_channel_for "$install_channel") || exit $?
    if [[ "$pointer_channel" != "$install_channel" ]]; then
        warn_experimental_channel "$channel" >&2
    fi
    while [[ "$n" -le "$max" ]]; do
        reason="promote lock ${lock_ref} is held"
        if ! lancache_promote_lock_held "$lock_ref"; then
            first=$(lancache_channel_ref_pass "$registry" "$prefix" "$pointer_channel" "$vars") \
                || die "First read of channel ${channel} failed (exit $?)."
            if ! lancache_promote_lock_held "$lock_ref"; then
                second=$(lancache_channel_ref_pass "$registry" "$prefix" "$pointer_channel" "$vars") \
                    || die "Second read of channel ${channel} failed (exit $?)."
                if ! lancache_promote_lock_held "$lock_ref"; then
                    if [[ "$first" == "$second" ]]; then
                        printf '%s\n' "$first"
                        return 0
                    fi
                    changed=""
                    while IFS= read -r line; do
                        [[ $'\n'"$first"$'\n' == *$'\n'"$line"$'\n'* ]] || changed+=" ${line}"
                    done <<< "$second"
                    reason="digests changed between two reads:${changed}"
                fi
            fi
        fi
        print_warn "Channel ${channel}: ${reason}; retry in ${backoff}s (${n}/${max})." >&2
        sleep "$backoff"
        n=$((n + 1))
    done
    die "Channel ${channel}: ${reason}; no consistent stack after ${max} attempts."
}
lancache_image_refs_fingerprint() {
    local refs="$1" sum
    [[ -n "$refs" ]] || return 0
    sum=$(LC_ALL=C sort <<< "$refs" | sha256sum) || die "Failed to fingerprint the image pins (exit $?)."
    printf 'refs-%s\n' "${sum:0:12}"
}
channel_follows_images() {
    [[ -z "${LANCACHE_SETUP_GIT_REF:-}" ]] && is_channel_branch "$1"
}
channel_pins_head() {
    local channel registry prefix
    channel=$(lancache_stack_pointer_channel_for "$1") || exit $?
    registry=$(resolve_lancache_image_registry "${2:-}") || exit $?
    prefix=$(resolve_lancache_image_prefix "${2:-}") || exit $?
    printf '%s %s %s\n' "$channel" "$registry" "$prefix"
}
pin_channel_stack() {
    local LOCK_REPO="$1" branch="$2" env_file="${3:-}" pairs channel head rows
    channel_follows_images "$branch" || return 0
    pairs=$(lancache_channel_source_branches) || exit $?
    channel=$(awk -v b="$branch" '$2 == b { print $1; exit }' <<< "$pairs")
    # What: without an env file any pins of it count
    # Why: the plan read them with the stored registry
    # From: Issue #1683 | PR #2020
    [[ -n "$env_file" || "${LANCACHE_CHANNEL_PINS:-}" != "$channel "* ]] || return 0
    head=$(channel_pins_head "$channel" "$env_file") || exit $?
    [[ "${LANCACHE_CHANNEL_PINS:-}" != "$head"$'\n'* ]] || return 0
    rows=$(lancache_channel_image_refs "$env_file" "$channel") || exit $?
    export LANCACHE_CHANNEL_PINS="$head"$'\n'"$rows"
}
channel_stack_commit() {
    local repo="$1" tip newest="" rows ref json revs rev commit commits fits digest max
    tip=$(git -C "$repo" rev-parse --verify "refs/remotes/origin/$2^{commit}") \
        || die "Failed to read origin/$2 of $repo (exit $?)."
    rows="${LANCACHE_CHANNEL_PINS#*$'\n'}"
    while IFS= read -r ref; do
        ref="${ref#*=}"
        json=$(docker buildx imagetools inspect "$ref" --format '{{json .Image}}') \
            || die "Failed to read the labels of $ref (exit $?)."
        # What: no JSON: a buildx that ignores --format
        # Why: without labels the tip stays, with a warning
        # From: Issue #1683 | PR #2020
        revs=""
        if jq -e . <<< "$json" >/dev/null 2>&1; then
            revs=$(jq -r '[.. | objects | .Labels? | objects | .["org.opencontainers.image.revision"] // empty] | unique[]' <<< "$json") \
                || die "Failed to read the revision label of $ref (exit $?)."
        fi
        # What: no label: an image not built by the CI
        # Why: its commit is unknown; the tip stays
        # From: Issue #1683 | PR #2020
        if [[ -z "$revs" ]]; then
            print_warn "$ref names no build commit; the code follows the tip of $2." >&2
            printf '%s\n' "$tip"
            return 0
        fi
        while IFS= read -r rev; do
            git -C "$repo" merge-base --is-ancestor "$rev" "$tip" \
                || die "$ref was built from $rev, which is not on $2; the channel does not fit its branch."
            [[ -n "$newest" ]] && git -C "$repo" merge-base --is-ancestor "$rev" "$newest" || newest="$rev"
        done <<< "$revs"
    done <<< "$rows"
    # What: later commits count when their tags are the pins
    # Why: such a commit changed no image, only other files
    # From: Issue #1683 | PR #2020
    max=$(prod_env_default SETUP_CHANNEL_COMMITS_MAX) || exit $?
    commits=$(git -C "$repo" rev-list --first-parent --max-count="$max" "$tip" "^$newest") \
        || die "Failed to list the commits of $2 (exit $?)."
    while IFS= read -r commit; do
        [[ -n "$commit" ]] || continue
        fits=1
        while IFS= read -r ref; do
            ref="${ref#*=}"
            # What: only "not found" means: not this commit
            # Why: a registry fault must not pick older code
            # From: Issue #1683 | PR #2020
            if ! digest=$(docker buildx imagetools inspect "${ref%@*}:sha-$commit" --format '{{.Manifest.Digest}}' 2>&1); then
                [[ "$digest" == *"not found"* ]] \
                    || die "Failed to read ${ref%@*}:sha-$commit ($digest)."
                fits=0
                break
            fi
            digest=$(plain_digest "$digest")
            if [[ "$digest" != "${ref#*@}" ]]; then
                fits=0
                break
            fi
        done <<< "$rows"
        if [[ "$fits" = 1 ]]; then
            newest="$commit"
            break
        fi
    done <<< "$commits"
    [[ "$newest" = "$tip" ]] \
        || print_warn "The images are of $newest; the code follows them, not the newer tip of $2." >&2
    printf '%s\n' "$newest"
}
lancache_image_refs_for_tag() {
    local env_file="$1" tag="$2" channels registry prefix vars var slug head pinned
    channels=$(lancache_release_rows channel) || exit $?
    if list_has "$tag" "$channels"; then
        # What: the pins the code was chosen by, if complete
        # Why: a second read could meet a newer promotion
        # From: Issue #1683 | PR #2020
        head=$(channel_pins_head "$tag" "$env_file") || exit $?
        if [[ "${LANCACHE_CHANNEL_PINS:-}" = "$head"$'\n'* ]]; then
            pinned="${LANCACHE_CHANNEL_PINS#*$'\n'}"
            vars=$(lancache_image_ref_vars) || exit $?
            if [[ "$(cut -d= -f1 <<< "$pinned" | sort)" = "$(cut -d' ' -f1 <<< "$vars" | sort)" ]]; then
                printf '%s\n' "$pinned"
                return
            fi
        fi
        lancache_channel_image_refs "$env_file" "$tag"
        return
    fi
    registry=$(resolve_lancache_image_registry "$env_file") || exit $?
    prefix=$(resolve_lancache_image_prefix "$env_file") || exit $?
    vars=$(lancache_image_ref_vars) || exit $?
    while read -r var slug; do
        printf '%s=%s/%s/%s:%s\n' "$var" "$registry" "$prefix" "$slug" "$tag"
    done <<< "$vars"
}
lancache_expected_image_pins() {
    local -n _pins_tag="$1" _pins_refs="$2"
    local env_file="$3"
    _pins_tag=$(resolve_lancache_image_tag "$env_file") || exit $?
    _pins_refs=$(lancache_image_refs_for_tag "$env_file" "$_pins_tag") \
        || die "Cannot pin the images of ${_pins_tag} for ${env_file}; it stays unchanged (exit $?)."
}
image_pin_fingerprints() {
    local -n _want_fp="$1" _have_fp="$2"
    local env_file="$3" want_refs have_refs want_tag
    lancache_expected_image_pins want_tag want_refs "$env_file"
    if [[ -n "${4:-}" ]]; then
        local -n _want_tag="$4"
        _want_tag="$want_tag"
    fi
    _want_fp=$(lancache_image_refs_fingerprint "$want_refs") || exit $?
    have_refs=$(lancache_image_refs_in_env "$env_file") || exit $?
    _have_fp=$(lancache_image_refs_fingerprint "$have_refs") || exit $?
}
lancache_image_refs_in_env() {
    awk '/^LANCACHE_IMAGE_REF_[A-Z_]+=/' "$1" \
        || die "Failed to read the image pins from $1 (exit $?)."
}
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
lancache_direct_image_tag() {
    local tag="$1" kind
    kind=$(lancache_tag_kind "$tag") || exit $?
    case "$kind" in
        channel) lancache_stack_pointer_channel_for "$tag" ;;
        fixed)
            validate_lancache_image_tag "$tag"
            printf '%s\n' "$tag"
            ;;
        *) return 1 ;;
    esac
}
lancache_release_archive_tag_or_empty() {
    local tag
    if tag=$(derive_release_archive_image_tag); then
        printf '%s\n' "$tag"
    elif [[ "$?" = "2" ]]; then
        die "Cannot derive a valid release image tag from this checkout/archive."
    fi
}
resolve_lancache_image_tag() {
    local env_file="${1:-}" tag="${LANCACHE_IMAGE_TAG:-}" channel="" words kind

    words=$(lancache_channel_words) || exit $?
    lancache_direct_image_tag "$tag" && return 0

    # What: a stored fixed tag wins over the channel word
    # Why: the fixed tag is the one sign of a fixed install
    # From: Issue #1683 | PR #2020
    if [[ -z "$tag" ]]; then
        tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
        kind=$(lancache_tag_kind "$tag") || exit $?
        if [[ "$kind" = fixed ]]; then
            lancache_direct_image_tag "$tag"
            return 0
        fi
    fi

    channel=$(shell_or_env_value LANCACHE_IMAGE_CHANNEL "$env_file") || exit $?

    if [[ -n "$channel" ]] && list_has "$channel" "$words"; then
        lancache_stack_pointer_channel_for "$channel"
        return 0
    elif [[ -n "$channel" ]]; then
        validate_lancache_image_channel "$channel"
    fi

    [[ -n "$tag" ]] || tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
    lancache_direct_image_tag "$tag" && return 0

    [[ -n "$tag" ]] || tag=$(lancache_release_archive_tag_or_empty) || exit $?
    if [[ -z "$tag" ]]; then
        channel=$(resolve_lancache_image_channel "$env_file") || exit $?
        lancache_stack_pointer_channel_for "$channel"
        return 0
    fi

    validate_lancache_image_tag "$tag"
    printf '%s\n' "$tag"
}
migrate_env_restore() {
    if [[ "$migrate_done" != 1 && "$migrate_snapshot_ok" = 1 ]]; then
        write_file_atomically "$migrate_target" < "$migrate_snapshot" || {
            print_error "Could not restore $migrate_target; its snapshot stays at $migrate_snapshot."
            return
        }
        print_warn "Restored $migrate_target to its state before the update"
    fi
    rm -f -- "$migrate_snapshot" || print_error "Failed to remove the snapshot $migrate_snapshot (exit $?)."
}
package_name_for_tool() {
    local manager
    manager=$(host_package_manager)
    case "$manager:$1" in
        apk:dig) printf 'bind-tools\n' ;;
        dnf:dig|yum:dig) printf 'bind-utils\n' ;;
        pacman:dig) printf 'bind\n' ;;
        dnf:ss|dnf:ip|yum:ss|yum:ip) printf 'iproute\n' ;;
        *:ss|*:ip) printf 'iproute2\n' ;;
        apk:flock) printf 'flock\n' ;;
        *:flock) printf 'util-linux\n' ;;
        *:realpath) printf 'coreutils\n' ;;
        apt-get:dig)
            if apt_package_available bind9-dnsutils; then
                printf '%s\n' bind9-dnsutils
            else
                printf '%s\n' dnsutils
            fi
            ;;
        *)
            printf '%s\n' "$1"
            ;;
    esac
}
install_missing_tools() {
    local -a missing=() packages=() tools=("$@")
    local tool package
    for tool in "${tools[@]}"; do
        tool_usable "$tool" || missing+=("$tool")
    done
    (( ${#missing[@]} == 0 )) && return 0
    for tool in "${missing[@]}"; do
        package=$(package_name_for_tool "$tool") || die "Cannot resolve the package of $tool (exit $?)."
        packages+=("$package")
    done
    install_packages "missing tool(s) ${missing[*]}" "${packages[@]}" \
        || die "Failed to install required tool(s): ${missing[*]}"
    for tool in "${missing[@]}"; do
        tool_usable "$tool" \
            || die "$tool is still missing or only BusyBox's after installing package(s): ${packages[*]}"
    done
}
tool_usable() {
    command_available "$1" || return 1
    [[ "$(readlink -f "$(command -v "$1")")" != */busybox ]]
}
backup_manifest() {
    local install_dir="$1" mode="$2"
    local env_file="" state_dir=""
    local cache_dir keys key dir sub bundle copy
    stack_env_context "$install_dir" env_file state_dir
    cache_dir=$(prod_state_dir_for_key CACHE_DIR "$env_file" "$state_dir") || exit $?

    printf '%s\n' "$env_file"
    [[ ! -f "$env_file.local" ]] || printf '%s\n' "$env_file.local"
    printf '%s\n' "$install_dir/docker-compose.yml"
    # What: quickstart helper copies from the SOT list
    # Why: restore brings back what a quickstart had
    # From: Issue #1683 | PR #1912
    bundle=$(lancache_sot_list quickstart_bundle_copies runtime) || exit $?
    while IFS= read -r copy; do
        [[ -n "$copy" ]] && printf '%s\n' "$install_dir/$copy"
    done <<< "$bundle"
    deploy_prod_repo_input_paths "$install_dir"
    # What: every compose state dir but cache and logs
    # Why: cache: full mode only; logs are no rollback state
    # From: Issue #1683 | PR #1858
    keys=$(prod_state_keys) || die "Cannot list the state keys of the SOT (exit $?)."
    while IFS= read -r key; do
        case "$key" in CACHE_DIR|SYSLOG_NG_LOG_DIR) continue ;; esac
        dir=$(prod_state_dir_for_key "$key" "$env_file" "$state_dir") \
            || die "Cannot resolve the directory of $key (exit $?)."
        [[ -d "$dir" ]] && printf '%s\n' "$dir"
        sub=$(prod_state_subdir "$key") || die "Cannot read the default directory of $key (exit $?)."
        [[ -d "$(legacy_state_path "$sub")" ]] && printf '%s\n' "$(legacy_state_path "$sub")"
    done <<< "$keys"
    if [[ "$mode" = "full" ]]; then
        [[ -d "$cache_dir" ]] && printf '%s\n' "$cache_dir"
        [[ -d "$(legacy_state_path cache)" ]] && printf '%s\n' "$(legacy_state_path cache)"
    fi
    # What: success even when the last test is false
    # Why: a false && test would become its return value
    # From: Issue #1683 | PR #2017
    true
}
path_is_inside() {
    local child="$1" parent="$2"
    child=$(realpath -m "$child")
    parent=$(realpath -m "$parent")
    [[ "$child" = "$parent" || "$child" = "$parent"/* ]]
}
die_no_stack_found() {
    local install_dir="$1"
    die "No stack found in ${install_dir}. If this is a fresh primary install, run ./setup.sh install. If this is a secondary DNS node, pass its directory: deploy/prod of its channel checkout, or for an old secondary the directory named after --name, e.g.: ./setup.sh <command> /path/to/that-directory"
}
require_stack_env_file() {
    local install_dir env_file
    install_dir=$(resolve_stack_dir_checked "$1") || exit $?
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    [[ -f "$env_file" ]] || die "No .env found for $install_dir (expected $env_file)."
    printf '%s\n' "$env_file"
}
compose_stack_available() {
    local install_dir="$1" action="${2:-}"
    [[ -f "$install_dir/docker-compose.yml" ]] && command_available docker && return 0
    # What: with an action text a SKIP line says why
    # Why: a skipped step must say that it was skipped
    # From: Issue #1683 | PR #1858
    [[ -z "$action" ]] || print_skip "$action: no docker-compose.yml or no docker for $install_dir"
    return 1
}
compose_stack_start() {
    local install_dir="$1" wait="${2:-0}" env_file rc=0
    local -a flags=(-d)
    compose_stack_available "$install_dir" "Starting the stack" || return 0
    print_step "Starting stack"
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    [[ "$wait" != 1 ]] || flags+=(--wait-healthy)
    stack_up "$install_dir" "$env_file" "${flags[@]}" || rc=$?
    if [[ "$rc" -eq 3 || ( "$wait" != 1 && "$rc" -ne 0 ) ]]; then
        print_warn "docker compose up failed (exit $rc); start it with: $SCRIPT_DIR/setup.sh compose $install_dir up -d"
    fi
    return "$rc"
}
stop_stack_noting_state() {
    local install_dir="$1" env_file running
    compose_stack_available "$install_dir" "Stopping the stack" || return 0
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    running=$(stack_compose "$install_dir" "$env_file" ps -q) \
        || die "Failed to list the containers of $install_dir (exit $?)."
    [[ -z "$running" ]] || stack_was_running=1
    stack_stopped=1
    print_step "Stopping stack for consistent backup/restore"
    stack_compose "$install_dir" "$env_file" stop \
        || die "Failed to stop the stack in $install_dir (exit $?); nothing was copied."
}
validate_compose_config() {
    local install_dir="$1"
    local env_file
    print_step "Validating Docker Compose configuration"
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    stack_compose "$install_dir" "$env_file" config --quiet \
        || die "Docker Compose configuration is not valid. The stack was not pulled or restarted."
    print_ok "Docker Compose configuration is valid"
}
compose_project_volumes() {
    local -a filters=(--filter "label=com.docker.compose.project=$1")
    # What: optional key $2 picks one volume by its label
    # Why: an old volume can outlive its key in compose
    # From: Issue #1683 | PR #1858
    [[ -z "${2:-}" ]] || filters+=(--filter "label=com.docker.compose.volume=$2")
    docker volume ls "${filters[@]}" --format '{{.Name}}' \
        || die "Failed to list the volumes of compose project $1 (exit $?)."
}
compose_volume_names() {
    local install_dir="$1" container env_file project containers mounts volumes names=""
    compose_stack_available "$install_dir" "Listing the Docker volumes" || return 0
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    project=$(compose_config_value "$install_dir" "$env_file" --project) || exit $?
    containers=$(stack_compose "$install_dir" "$env_file" ps --all -q) \
        || die "Failed to list the containers of $install_dir (exit $?)."
    while IFS= read -r container; do
        [[ -n "$container" ]] || continue
        mounts=$(docker inspect --format '{{range .Mounts}}{{if eq .Type "volume"}}{{println .Name}}{{end}}{{end}}' "$container") \
            || die "Failed to read the volumes of container $container (exit $?)."
        names+="${mounts}"$'\n'
    done <<< "$containers"
    volumes=$(compose_project_volumes "$project") || exit $?
    names+="$volumes"
    awk 'NF' <<< "$names" | sort -u
}
copy_with_attributes() {
    local src="$1" dst="$2"
    if [[ -d "$src" ]]; then
        mkdir -p "$dst" || die "Failed to create $dst (exit $?)."
        rsync -aH --numeric-ids "$src/" "$dst/"
    else
        mkdir -p "$(dirname "$dst")" || die "Failed to create the directory of $dst (exit $?)."
        rsync -aH --numeric-ids "$src" "$(dirname "$dst")/"
    fi
}
backup_compose_volumes() {
    local install_dir="$1" volume_root="$2" mode="$3" volume env_file cache_volume volumes dir
    compose_stack_available "$install_dir" "Archiving the Docker volumes" || return 0
    mkdir -p "$volume_root" || die "Failed to create $volume_root (exit $?)."
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    cache_volume=$(compose_config_value "$install_dir" "$env_file" --cache) \
        || die "Cannot resolve the cache volume of $install_dir (exit $?)."
    volumes=$(compose_volume_names "$install_dir") \
        || die "Cannot list the Docker volumes of $install_dir (exit $?)."
    while IFS= read -r volume; do
        [[ -n "$volume" ]] || continue
        if [[ "$mode" != "full" && "$volume" = "$cache_volume" ]]; then
            print_warn "Skipping cache volume in $mode-mode backup: $volume"
            continue
        fi
        print_ok "Including Docker volume: $volume"
        dir=$(volume_dir "$volume") || exit $?
        tar -C "$dir" -cpf "$volume_root/$volume.tar" . \
            || die "Failed to archive Docker volume $volume (exit $?)."
    done <<< "$volumes"
}
restore_compose_volumes() {
    local install_dir="$1" volume_root="$2" volume archive archives dir
    if [[ ! -d "$volume_root" ]]; then
        print_skip "Restoring Docker volumes: the backup holds no docker-volumes directory"
        return 0
    fi
    compose_stack_available "$install_dir" \
        || die "Backup contains Docker volume payloads, but $install_dir has no docker-compose.yml or Docker is not available. Check the restored files and Docker, then restore again."
    archives=$(find "$volume_root" -maxdepth 1 -type f -name '*.tar') \
        || die "Failed to list the volume archives in $volume_root (exit $?)."
    archives=$(sort <<< "$archives")
    while IFS= read -r archive; do
        [[ -n "$archive" ]] || continue
        volume="$(basename "$archive" .tar)"
        [[ -n "$volume" ]] || continue
        print_ok "Restoring Docker volume: $volume"
        docker volume create "$volume" \
            || die "Failed to create Docker volume $volume (exit $?)."
        dir=$(volume_dir "$volume") || exit $?
        # What: the archive is read before the wipe
        # Why: a damaged archive must not cost the old data
        # From: Issue #1683 | PR #2020
        tar -tf "$archive" >/dev/null \
            || die "The archive $archive is damaged (exit $?); the volume $volume was not changed."
        find "$dir" -mindepth 1 -delete \
            || die "Failed to empty Docker volume $volume (exit $?). Rerun the restore; the archive is unchanged."
        tar -C "$dir" -xpf "$archive" \
            || die "Failed to restore Docker volume $volume from $archive (exit $?). Rerun the restore; the archive is unchanged."
    done <<< "$archives"
}
is_same_channel_install() {
    local a="$1" b="$2"
    [[ "$a" = */"$PROD_STACK_REL" && "$b" = */"$PROD_STACK_REL" ]] || return 1
    is_channel_layout_repo "${a%/"$PROD_STACK_REL"}" && is_channel_layout_repo "${b%/"$PROD_STACK_REL"}"
}
container_compose_dirs() {
    local filter
    local -a filters=()
    for filter in "$@"; do filters+=(--filter "$filter"); done
    docker ps -a "${filters[@]}" \
        --format '{{.ID}}|{{.Label "com.docker.compose.project.working_dir"}}' \
        || die "Failed to list the containers with $* (exit $?)."
}
remove_containers_of_dir() {
    local rows ids
    local -a list=()
    rows=$(container_compose_dirs "label=com.docker.compose.project.working_dir=$1") || exit $?
    ids=$(cut -d'|' -f1 <<< "$rows") || { print_error "Failed to read the containers of $1 (exit $?)."; return 1; }
    [[ -n "$ids" ]] || return 0
    mapfile -t list <<< "$ids"
    docker stop "${list[@]}" > /dev/null || { print_error "Failed to stop the containers of $1 (exit $?)."; return 1; }
    docker rm "${list[@]}" > /dev/null || { print_error "Failed to remove the containers of $1 (exit $?)."; return 1; }
}
guard_project_is_own() {
    local action="$1" install_dir="$2" project="$3" container working_dir containers
    containers=$(container_compose_dirs "label=com.docker.compose.project=${project}") || exit $?
    while IFS='|' read -r container working_dir; do
        [[ -n "$container" ]] || continue
        [[ -n "$working_dir" ]] \
            || die "Refusing to $action: container $container of compose project '$project' has no working directory label, so its install cannot be attributed. Remove it with 'docker rm $container', then $action again."
        working_dir=$(realpath -m "$working_dir")
        # What: root, latest and nightly are one install
        # Why: their stack and data are one; a label may lag
        # From: Issue #1683 | PR #1858
        is_same_channel_install "$working_dir" "$install_dir" && continue
        if [[ "$working_dir" != "$install_dir" ]]; then
            die "Refusing to $action $install_dir: compose project '$project' has containers at $working_dir. Both installs share the same Docker-managed volumes because the compose project name is not per-install-dir. Use $working_dir instead, or remove its containers first (cd \"$working_dir\" && docker compose down)."
        fi
    done <<< "$containers"
}
guard_restore_shared_project_volumes() {
    local install_dir="$1" archived_install_dir="$2" project="$3" project_volumes
    if ! command_available docker; then
        print_skip "Shared-volume guard: docker is not available, so no containers can share the volumes"
        return 0
    fi
    guard_project_is_own restore "$install_dir" "$project"
    project_volumes=$(compose_project_volumes "$project") || exit $?
    if [[ "$install_dir" != "$archived_install_dir" && -n "$project_volumes" ]]; then
        die "Refusing to restore: compose project '$project' still has named Docker volumes on this host, but the backup is being restored into a different install directory ($install_dir instead of $archived_install_dir). After docker compose down, Docker keeps the project label on the volumes but no longer retains a reliable install-dir owner marker, so same-host cross-directory restore would be ownership-ambiguous. Restore into $archived_install_dir instead, or remove the existing '$project' volumes first if they are no longer needed."
    fi
}
record_image_revisions() {
    local install_dir="$1" output="$2" env_file revisions
    compose_stack_available "$install_dir" "Recording the image revisions" || return 0
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    if revisions=$(stack_compose "$install_dir" "$env_file" images --format json); then
        :
    elif revisions=$(stack_compose "$install_dir" "$env_file" images); then
        :
    else
        print_warn "Could not record current image revisions (exit $?)"
        return 0
    fi
    printf '%s\n' "$revisions" > "$output" || die "Failed to write $output (exit $?)."
}
archive_compressor() {
    local mode="$1" ext="${2:-}" rows
    local -a row
    rows=$(lancache_sot_list archive_compressors runtime) || exit $?
    while read -r -a row; do
        [[ ${#row[@]} -gt 0 ]] || continue
        case "$mode" in
            best) command_available "${row[1]}" || continue; printf '%s\n' "${row[0]}"; return 0 ;;
            command) [[ "${row[0]}" = "$ext" ]] || continue; printf '%s\n' "${row[*]:1}"; return 0 ;;
            exts) printf '.tar.%s\n' "${row[0]}" ;;
        esac
    done <<< "$rows"
    case "$mode" in
        best) die "No compressor of runtime.archive_compressors is installed." ;;
        command) die "No compressor for .$ext archives in runtime.archive_compressors." ;;
    esac
}
write_compressed_tar() {
    local ext="$1" archive="$2" parent="$3" entry="$4" command
    local -a compressor=()
    command=$(archive_compressor command "$ext") || exit $?
    read -r -a compressor <<< "$command"
    # What: the archive is written like any file, mode 600
    # Why: write_file_atomically owns temp file and rename
    # From: Issue #1683 | PR #2017
    write_file_atomically "$archive" 600 -- _tar_through "$parent" "$entry" "${compressor[@]}"
}
_tar_through() {
    local parent="$1" entry="$2"
    shift 2
    tar -C "$parent" -cf - "$entry" | "$@"
}
restore_clear_stale_env_local_if_unarchived() {
    local archived_install_root="$1" install_dir="$2" stale_target

    [[ -f "$archived_install_root/.env.local" ]] && return 0
    [[ -f "$install_dir/.env.local" ]] || return 0

    stale_target="$install_dir/.env.local.pre-restore-$(utc_stamp)"
    mv "$install_dir/.env.local" "$stale_target" \
        || die "Failed to move the stale $install_dir/.env.local aside (exit $?)."
    print_warn "The backup has no .env.local, so the .env.local that was here is now $stale_target; only the restored settings count."
}
print_usage() {
    cat <<EOF
LanCache-NG setup

Usage:
  ./setup.sh [command] [install-dir]

Commands:
  install              Run the guided first-time setup. Without a command,
                       setup.sh only prints this help; curl | bash passes
                       the command as: bash -s -- install
  install-requirements
                       Install only the prerequisites, the same for primary
                       and secondary; './setup.sh install-requirements
                       --help' lists them. install and secondary run it on
                       their own.
                       Aliases: install-requirements-primary,
                       install-requirements-secondary.
  list-prompts [answers-file]
                       Introspection mode: reports the exact ordered prompt
                       sequence the install wizard would ask for a given set
                       of answers, without touching the filesystem, network,
                       or Docker. See './setup.sh list-prompts --help'.
  update [install-dir] Update an existing stack. Default dir: ${DEFAULT_INSTALL_DIR}
  auto-update [install-dir]
                       Run the scheduled update check now; the update timer
                       calls it. Default dir: ${DEFAULT_INSTALL_DIR}
  update-ip [install-dir]
                       Change the configured HTTP and HTTPS listener IPs.
                       Default dir: ${DEFAULT_INSTALL_DIR}
  configure-upstream-dns [install-dir]
                       Show, set, change or remove the external DNS server
                       for names LanCache-NG does not know.
                       Default dir: ${DEFAULT_INSTALL_DIR}
  debug [install-dir]  Print diagnostic information for an existing stack.
  compose <install-dir> <compose args>
                       Run docker compose with the files and settings of the
                       stack, for example: compose <install-dir> ps
  create-logs-for-issue [install-dir]
                       Bundle redacted logs/config into an archive to attach
                       to a GitHub bug report.
  secondary [options]  Register and launch a secondary DNS node.
  backup [options]     Create a config-only or full rollback backup.
  restore <archive>    Restore a setup-script backup.
  reset-to-last-known-good-config <service> [install-dir] [snapshot-id]
                       CLI fallback for rolling a service back to a known-good
                       config when the Admin UI itself is unreachable.
                       Supported: stack, kea, dns/pdns (dns/pdns also takes
                       a <zone> argument -- run with --help for the full
                       shape).
  reset-sign-in [install-dir] [--yes]
                       Turn the Admin UI sign-in off after a lockout (asks
                       first); then set a new user name and password in
                       the UI.
  help, --help         Show this compact command list.

Compatibility aliases:
  --reconfigure        Same as update-ip, kept for existing documentation and
                       scripts that already use ./setup.sh --reconfigure.

Tip:
  Run './setup.sh <command> --help' for command-specific help. The main help
  intentionally stays short so it does not flood curl | bash users.
EOF
}
print_command_help() {
    local command="$1"

    case "$command" in
        install)
            cat <<EOF
Usage: ./setup.sh install [<channel>]

Runs the guided LanCache-NG installer. The optional channel word
(one of: $(lines_joined ' ' "$(lancache_release_rows channel)")) skips the channel prompt.
setup.sh does nothing without a command, so the curl | bash one-liner
passes it: ... | sudo bash -s -- install [<channel>]

The code of the chosen channel goes to its own directory,
${DEFAULT_INSTALL_DIR}/<channel>, at the commit its images fit; the
link ${DEFAULT_INSTALL_DIR}/current names the running one. Set
LANCACHE_SETUP_GIT_REF to a branch, tag or commit (e.g.
LANCACHE_SETUP_GIT_REF=vX.Y.Z) to take that code instead, for example to
try a pre-release branch; the images still follow the channel. A checkout
on a branch that is no channel branch installs from where it is.
EOF
            ;;
        install-requirements)
            cat <<EOF
Usage: ./setup.sh install-requirements

Installs only the prerequisites, then stops:
${REQUIREMENTS_TEXT}.
It starts the Docker daemon and enables it for boot. If Docker's
userland-proxy setting differs from the one LanCache-NG needs, it asks
before it changes the setting and restarts Docker; every container on this
host restarts with it. Primary and secondary need the same set.
./setup.sh install and ./setup.sh secondary run this step on their own, so
it is only needed to prepare a host ahead of time. Later steps add what
only they need: git for the code, argon2 for the Admin UI password.
Must be run as root.

Aliases: install-requirements-primary, install-requirements-secondary.
EOF
            ;;
        list-prompts)
            cat <<EOF
Usage: ./setup.sh list-prompts [answers-file]

Introspection mode: walks the install wizard's real,
current branch logic (the exact same code ./setup.sh install runs) and
prints the ordered prompt sequence it would ask, one per line, as
"PROMPT<TAB>text<TAB>default". Never touches the filesystem, network, or
Docker -- no root required.

[answers-file] is optional: a plain text file with one reply per line, in
the order prompts are expected to be asked. A blank line (or running out of
lines) falls back to that prompt's own default, the same as an operator
pressing Enter. Omitting the file entirely walks the all-defaults path.

Intended consumer: docs/combined-release-and-checklist.md reads the real prompt
sequence from this output instead of hand-encoding it, so a new prompt
cannot silently drift out of sync with the validated install.
EOF
            ;;
        update)
            cat <<EOF
Usage: ./setup.sh update [install-dir]

Updates an existing LanCache-NG installation, pulls fresh container images, and
restarts the stack. If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.

Applies the same ordered, health-gated sequence as auto-update below: the
Admin UI is recreated and verified healthy first, because it writes the
configs the other services start from; then every other service is brought
up and verified, and a failed health check rolls back to the pre-update
backup this command takes automatically.
EOF
            ;;
        auto-update)
            cat <<EOF
Usage: ./setup.sh auto-update [install-dir]

Scheduled entry point, normally invoked by the lancache-auto-update
systemd timer or OpenRC service, not run directly by an operator. Does nothing unless
AUTO_UPDATE_ENABLED=1 in .env AND the resolved release channel has actually
moved to a new image set since the last update -- an unchanged channel is a
silent no-op, not a full pull-and-restart. When it does act, it runs the
exact same ordered, health-gated update as ./setup.sh update. If
[install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        reset-sign-in)
            cat <<EOF
Usage: sudo ./setup.sh reset-sign-in [install-dir] [--yes]

Turns the Admin UI sign-in off when you are locked out. It asks first; only
"y" (or --yes) changes anything. It removes the saved password hash and
restarts the ui container. Afterwards open the Admin UI and
set a new user name and password under General, Sign-in. If .env.local sets
the password hash or ALLOW_INSECURE_UI, it stops and changes nothing, because
that file wins; remove the line there first. If [install-dir] is
omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        update-ip)
            cat <<EOF
Usage: ./setup.sh update-ip [install-dir]

Interactively changes the HTTP and HTTPS listener IP addresses for an
existing installation. The stack then restarts through the same health-gated
steps as ./setup.sh update; if it does not become healthy, the previous IPs
are restored. If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.

Compatibility: ./setup.sh --reconfigure still works and runs this command.
EOF
            ;;
        configure-upstream-dns)
            cat <<EOF
Usage: ./setup.sh configure-upstream-dns [install-dir]

Shows the external DNS setting of an existing primary installation and lets
you set, change or remove it. It also asks whether LanCache-NG answers
reverse lookups (PTR) of private networks itself; with Kea as DHCP server
this stays on. The answers are checked while you type, and each DNS server
gets one real query; a server that does not answer is only kept when you
confirm it, and the setting is undone if it still does not answer once
active. The stack then restarts through the same health-gated steps as
./setup.sh update; if it does not become healthy, the previous setting is
restored. If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        debug)
            cat <<EOF
Usage: ./setup.sh debug [install-dir]

Prints container status, recent logs, cache usage, LAN addresses, and health
checks for an existing installation. If [install-dir] is omitted,
${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        create-logs-for-issue)
            cat <<EOF
Usage: ./setup.sh create-logs-for-issue [install-dir] [--dest /output/path]

Bundles docker compose logs/ps/config, a secret-redacted copy of .env, host
facts (Docker/Compose versions, disk space), and known-good-snapshot
directory listings into one compressed, timestamped archive, then prints its
path. Attach that one file to a GitHub bug report instead of manually
running and pasting a series of commands. If [install-dir] is omitted,
${DEFAULT_INSTALL_DIR} is used; the archive is written to ${BACKUP_ROOT}
unless --dest overrides it.

Every credential-shaped value (API keys, TSIG keys, passwords, tokens) is
redacted before compression. This command never uploads or attaches
anything automatically -- review the archive yourself before attaching it.
EOF
            ;;
        secondary)
            cat <<EOF
Usage: ./setup.sh secondary --primary <url> --token <token> --name <name> [--listen-ip <ip>] [--listen-ip-https <ip>] [--rotate]

Registers and starts a secondary DNS node on a remote host. The command
creates a local compose directory, writes the secondary .env file, and starts
the container after the primary server returns the required secrets.
Use --rotate in an existing secondary directory to refresh credentials after
the primary changes its TSIG key.
Order: check, ask, then act. The name and the host are checked before any
change: a host that holds a LanCache-NG install (settings, host service or dns
container) stops at once. Then missing requirements are installed. In a
terminal, missing values are asked one by one and checked at once: name,
primary URL, token, the channel the primary runs (as on the primary) and the
DNS IP. Then, as on the primary, the channel's code is cloned and its
setup.sh goes on with these answers: it asks whether the primary has HTTPS
(then the primary's HTTPS IP and a second DNS IP), offers a bind IP not yet
on this host for "ip addr add", and the secondary registers and starts.
--rotate offers the values stored in the secondary's .env; only the token
is asked again. A primary on another channel than the chosen
one stops the run before any file is written.
LANCACHE_IMAGE_CHANNEL sets the channel without a terminal.

Required arguments:
  --primary <url>    Primary LanCache UI/API URL, for example ${PRIMARY_URL_EXAMPLE}
  --token <token>    Secondary registration token from the primary server
  --name <name>      Secondary node name: $(secondary_name_rule)

Optional arguments:
  --listen-ip <ip>   Bind IP for the secondary DNS container (default: detected host LAN IP)
  --listen-ip-https <ip>  Second bind IP for HTTPS clients when the primary has HTTPS (differs from --listen-ip)
  --rotate           Reuse an existing secondary directory and refresh credentials
EOF
            ;;
        backup)
            cat <<EOF
Usage: ./setup.sh backup [--config|--full] [install-dir] [--dest /backup/path]

Creates a timestamped backup archive. Config backups include configuration,
certificates, secrets, runtime databases, and Docker named volumes (excluding
the cache volume), plus image revision metadata. Full backups also include
cache directories and the cache volume, and can be very large.
EOF
            ;;
        restore)
            cat <<EOF
Usage: ./setup.sh restore <backup archive ($(lines_joined ' ' "$(archive_compressor exts)"))> [install-dir]

Restores a setup-script backup. Files from the archived install directory are
remapped to [install-dir] when it differs from the original path. After
restoring, runs the same .env convergence and Compose validation as
setup.sh update, then starts the stack again if it was running and waits
until it is healthy; a stack that does not become healthy ends the restore
with an error. If convergence or validation fails, the stack is left
stopped instead of starting on an unconverged config; fix the reported
problem and run setup.sh update.

Same-host limitation: the Docker Compose project name comes from the
compose file ("lancache-ng" for every primary), not from install-dir, so two
primary installs on the same host share the same named Docker volumes.
Restoring into a different [install-dir] refuses to proceed if a running
stack elsewhere on this host is still using that project name, to avoid
overwriting its live volumes.
EOF
            ;;
        reset-to-last-known-good-config)
            cat <<EOF
Usage: ./setup.sh reset-to-last-known-good-config <service> [install-dir] [snapshot-id] [--yes]
       ./setup.sh reset-to-last-known-good-config dns|pdns [install-dir] <zone> [snapshot-id] [--yes]

CLI fallback for when the Admin UI itself is unreachable but a service's own
control surface still is. Automates the exact by-hand recovery
sequence docs/README.md section 6.5
documents: list this install's known-good config snapshots for <service> and
apply one -- the given [snapshot-id], or the newest after an explicit
confirmation if omitted -- via that service's own real validate/apply/persist
API, the same sequence the Admin UI's own per-service rollback pages already
run when they ARE reachable.

Supported services:
  stack              Rolls the whole stack back to a saved state
                     (settings, Kea and the zones together) via
                     lancache-ng system snapshot in the ui container.
                     Needs the ui process; it may be unreachable from
                     the browser.
  kea, dhcp          Rolls back Kea's DHCP config via its HTTP control API
                     (config-test -> config-set -> config-write), reading
                     snapshots from KEA_CONFIG_SNAPSHOT_DIR in the
                     KEA_DATA_DIR state dir.
  dns, pdns          Rolls back a PowerDNS zone via lancache-ui in the ui
                     container (PowerDNS API restore; NOTIFY and AXFR
                     reach the secondaries).
                     Unlike Kea, PowerDNS tracks snapshots per zone (each
                     LAN domain and the private reverse zones), so a <zone>
                     argument is required -- omit it to list which zones
                     currently have snapshots instead of guessing one.

--yes, -y     Skip the interactive confirmation prompt (e.g. for scripted use).
              Applying a snapshot always takes effect immediately either way.

If [install-dir] is omitted, ${DEFAULT_INSTALL_DIR} is used.
EOF
            ;;
        *)
            return 1
            ;;
    esac
}
service_container_id() {
    local service="$1"
    stack_compose "$_UPDATE_STACK_DIR" "$_UPDATE_ENV_FILE" ps -a -q "$service" || {
        print_error "Failed to look up the container of service $service (exit $?)."
        return 1
    }
}
service_container_state() {
    local service="$1"
    local container_id health status restart_policy exit_code

    # What: lookup includes stopped containers
    # Why: an exited one-shot service must still be found
    # From: Issue #1683 | PR #1858
    container_id=$(service_container_id "$service") || { printf 'starting\n'; return 0; }
    [[ -n "$container_id" ]] || { printf 'starting\n'; return 0; }

    # What: Docker's own verdict wins when a check exists
    # Why: unhealthy comes after start_period and retries
    # From: Issue #1683
    health=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$container_id") \
        || { print_error "Failed to read the health of $service ($container_id, exit $?)."; printf 'starting\n'; return 0; }
    case "$health" in
        healthy) printf 'healthy\n'; return 0 ;;
        unhealthy) printf 'failed\n'; return 0 ;;
        ?*) printf 'starting\n'; return 0 ;;
    esac

    status=$(docker inspect --format '{{.State.Status}}' "$container_id") \
        || { print_error "Failed to read the state of $service ($container_id, exit $?)."; printf 'starting\n'; return 0; }
    restart_policy=$(docker inspect --format '{{.HostConfig.RestartPolicy.Name}}' "$container_id") \
        || { print_error "Failed to read the restart policy of $service ($container_id, exit $?)."; printf 'starting\n'; return 0; }
    # What: an on-failure one-shot may restart; not failed
    # Why: it retries until its peer is up, then exits 0
    # From: Issue #1683 | PR #2017
    [[ "$status" != restarting || "$restart_policy" != on-failure ]] \
        || { printf 'starting\n'; return 0; }
    case "$status" in
        running) printf 'healthy\n'; return 0 ;;
        created) printf 'starting\n'; return 0 ;;
        restarting|dead) printf 'failed\n'; return 0 ;;
    esac

    # What: a one-shot service passes on exit 0
    # Why: running state never holds for one-shot services
    # From: Issue #1683 | PR #1858
    exit_code=$(docker inspect --format '{{.State.ExitCode}}' "$container_id") \
        || { print_error "Failed to read the exit code of $service ($container_id, exit $?)."; printf 'starting\n'; return 0; }
    if [[ "$status" = "exited" && "$restart_policy" =~ ^(no|on-failure)$ && "$exit_code" = "0" ]]; then
        printf 'healthy\n'
    else
        printf 'failed\n'
    fi
}
service_container_is_healthy() {
    [[ "$(service_container_state "$1")" = healthy ]]
}
require_functional_check_tool() {
    local tool="$1" probe_description="$2"
    if ! command_available "$tool"; then
        print_error "Functional check failed: $probe_description requires '$tool', which is not installed"
        return 1
    fi
    return 0
}
_tcp_port_reachable() {
    local ip="$1" port="$2" err rc=0
    err=$(timeout 5 bash -c "exec 3<>\"/dev/tcp/\$1/\$2\"" _ "$ip" "$port" 2>&1) || rc=$?
    if [[ "$rc" -ne 0 ]]; then
        printf 'TCP connect to %s:%s failed (exit %s): %s\n' "$ip" "$port" "$rc" "$err" >&2
        return 1
    fi
}
_proxy_container_publishes_port() {
    local container_id="$1" ip="$2" port="$3" binding bindings
    bindings=$(docker port "$container_id" "${port}/tcp") || return 1
    while IFS= read -r binding; do
        case "$binding" in
            "0.0.0.0:${port}"|"${ip}:${port}"|"[::]:${port}") return 0 ;;
        esac
    done <<< "$bindings"
    return 1
}
_verify_healthz_endpoint() {
    local proxy_svc="$1" ip="$2" proxy_container_id port

    port=$(prod_env_default PROXY_HTTP_PORT) || exit $?
    if ! _tcp_port_reachable "$ip" "$port"; then
        print_error "Functional check failed: TCP connect to ${ip}:${port}"
        return 1
    fi

    proxy_container_id=$(service_container_id "$proxy_svc") || exit $?
    if [[ -z "$proxy_container_id" ]]; then
        print_error "Functional check failed: no running '$proxy_svc' container to probe /healthz through"
        return 1
    fi

    if ! _proxy_container_publishes_port "$proxy_container_id" "$ip" "$port"; then
        print_error "Functional check failed: the '$proxy_svc' container's own Docker port binding does not include ${ip}:${port} -- the published port may be mapped to a different service"
        return 1
    fi

    require_functional_check_tool curl "the proxy-container-loopback /healthz probe" || return 1
    local health_url health_answer
    health_url=$(prod_env_default PROXY_HEALTH_URL) || exit $?
    if ! health_answer=$(docker exec "$proxy_container_id" curl -sSf "$health_url" 2>&1); then
        print_error "Functional check failed: $health_url inside the proxy container: $health_answer"
        return 1
    fi
    print_ok "$health_url inside the proxy container answered: $health_answer"
    return 0
}
service_published_ips() {
    compose_config_value "$1" "$2" \
        "[.services[\$svc].ports[]? | select(.protocol == \$proto and (.published | tostring) == \$port and (.host_ip // \"\") != \"\") | .host_ip] | unique | .[]" \
        --arg svc "$3" --arg proto "$4" --arg port "$5"
}
verify_stack_functional_health() {
    local test_fqdn resolved proxy_svc dns_svc port ips ip
    local -a probe=() stack_svcs=()

    # What: only services that should run are probed
    # Why: a service the user stopped must not fail the gate
    # From: Issue #1683
    proxy_svc=$(prod_env_default PROXY_SERVICE) || exit $?
    dns_svc=$(prod_env_default DNS_SERVICE) || exit $?
    wanted_stack_services probe "$_UPDATE_ENV_FILE" "$proxy_svc" "$dns_svc"
    # What: probes only given services, else the stack's
    # Why: ui step: not the old proxy; secondary: no proxy
    # From: Issue #1683 | PR #2020
    if (( $# > 0 )); then
        stack_svcs=("$@")
    else
        stack_services_into stack_svcs "$_UPDATE_STACK_DIR" "$_UPDATE_ENV_FILE" \
            || die "Failed to list the services in $_UPDATE_STACK_DIR (exit $?)."
    fi

    if ! list_has "$proxy_svc" "${stack_svcs[@]}"; then
        print_skip "Proxy probe: $proxy_svc is not part of this check"
    elif ! list_has "$proxy_svc" "${probe[@]}"; then
        print_skip "Proxy probe: $proxy_svc is in SERVICES_STOPPED"
    else
        port=$(prod_env_default PROXY_HTTP_PORT) || exit $?
        ips=$(service_published_ips "$_UPDATE_STACK_DIR" "$_UPDATE_ENV_FILE" "$proxy_svc" tcp "$port") || exit $?
        if [[ -z "$ips" ]]; then
            print_error "Functional check failed: $proxy_svc publishes port ${port} on no host IP"
            return 1
        fi
        for ip in $ips; do
            _verify_healthz_endpoint "$proxy_svc" "$ip" || return 1
        done
    fi

    # What: dig an exact, non-wildcard cdn-domains.txt host
    # Why: wildcard-only RPZ entries never match their apex
    # From: Issue #1149 | PR #1150
    test_fqdn=$(prod_env_default SETUP_DNS_PROBE_NAME) || exit $?
    if ! list_has "$dns_svc" "${stack_svcs[@]}"; then
        print_skip "DNS probe: $dns_svc is not part of this check"
    elif ! list_has "$dns_svc" "${probe[@]}"; then
        print_skip "DNS probe: $dns_svc is in SERVICES_STOPPED"
    else
        port=$(prod_env_default DNS_PORT) || exit $?
        ips=$(service_published_ips "$_UPDATE_STACK_DIR" "$_UPDATE_ENV_FILE" "$dns_svc" udp "$port") || exit $?
        if [[ -z "$ips" ]]; then
            print_error "Functional check failed: $dns_svc publishes port ${port} on no host IP"
            return 1
        fi
        for ip in $ips; do
            require_functional_check_tool dig "the DNS resolution probe" || return 1
            if ! resolved=$(dns_short_answer "$ip" "" A "$test_fqdn"); then
                print_error "Functional check failed: DNS did not resolve ${test_fqdn} via ${ip}: ${resolved}"
                return 1
            fi
        done
    fi

    return 0
}
capture_stack_health_baseline() {
    local -a services=()
    local svc container_id sample healthy_streak samples interval
    _UPDATE_STACK_DIR="$1"
    _UPDATE_ENV_FILE="$2"
    stack_services_into services "$1" "$2" \
        || die "Cannot list the services of $1 (exit $?); nothing was changed."

    # What: sample count and interval from the SOT defaults
    # Why: one healthy read can hit a crash-loop window
    # From: Issue #1683 | PR #1858
    samples=$(prod_env_default SETUP_HEALTH_BASELINE_SAMPLES) || exit $?
    interval=$(prod_env_default SETUP_HEALTH_BASELINE_INTERVAL_SECONDS) || exit $?
    _UPDATE_HEALTH_BASELINE=()
    for svc in "${services[@]}"; do
        container_id=$(service_container_id "$svc") \
            || die "Cannot capture the health baseline of $svc (exit $?); nothing was changed."
        if [[ -z "$container_id" ]]; then
            # What: no old container; left out of baseline
            # Why: new services must become healthy
            # From: Issue #1683 | PR #1858
            continue
        fi

        healthy_streak=1
        for (( sample = 0; sample < samples; sample++ )); do
            if ! service_container_is_healthy "$svc"; then
                healthy_streak=0
                break
            fi
            (( sample < samples - 1 )) && sleep "$interval"
        done
        _UPDATE_HEALTH_BASELINE["$svc"]="$healthy_streak"
    done
}
wanted_stack_services() {
    local -n _wait_ref="$1"
    local env_file="$2"
    shift 2
    local dhcp_svc dhcp_mode stopped svc
    local -a stopped_list=()

    dhcp_svc=$(prod_env_default DHCP_SERVICE) || exit $?
    dhcp_mode=$(env_or_sot_default DHCP_MODE "$env_file") || exit $?
    stopped=$(get_env_var SERVICES_STOPPED "$env_file") || exit $?
    list_items_into stopped_list "$stopped"
    _wait_ref=()
    for svc in "$@"; do
        [[ "$dhcp_mode" = "off" && "$svc" = "$dhcp_svc" ]] && continue
        ! list_has "$svc" "${stopped_list[@]}" || continue
        _wait_ref+=("$svc")
    done
}
wait_for_stack_health() {
    local timeout_seconds="$1"
    shift
    local -a services=()
    local interval_seconds start svc
    local -a regressed_services=() pre_existing_unhealthy_services=() failed_services=()

    interval_seconds=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    wanted_stack_services services "$_UPDATE_ENV_FILE" "$@"
    # What: the limit counts wall time, as in docker waits
    # Why: each round takes seconds; sleeps alone stretch it
    # From: Issue #1683
    start=$SECONDS
    poll_until "$timeout_seconds" "$interval_seconds" _stack_health_round && return 0

    if (( ${#regressed_services[@]} > 0 )); then
        print_error "Service(s) not healthy after this start: ${regressed_services[*]}"
        # What: dumps each unhealthy service's recent logs
        # Why: the operator needs the cause
        # From: Issue #1683 | PR #1858
        local log_lines
        log_lines=$(prod_env_default SETUP_REGRESSION_LOG_LINES) || exit $?
        for svc in "${regressed_services[@]}"; do
            local container_id
            # What: container id lookup is an if condition
            # Why: set -e would abort the update
            # From: Issue #1683 | PR #1858
            if container_id=$(service_container_id "$svc") && [[ -n "$container_id" ]]; then
                print_warn "Last $log_lines log lines for unhealthy service '$svc' (container $container_id):"
                docker logs --tail "$log_lines" "$container_id" 2>&1 | sed 's/^/    /' || print_warn "Could not retrieve logs for '$svc' (container may already be gone)."
            else
                print_warn "No container found for unhealthy service '$svc'; cannot dump its logs."
            fi
        done
    fi
    return 1
}
_stack_health_round() {
    local all_healthy=1 state baseline
    regressed_services=()
    pre_existing_unhealthy_services=()
    failed_services=()
    for svc in "${services[@]}"; do
        state=$(service_container_state "$svc") || exit $?
        [[ "$state" != healthy ]] || continue
        baseline="${_UPDATE_HEALTH_BASELINE[$svc]-1}"
        if [[ "$baseline" = "1" ]]; then
            all_healthy=0
            regressed_services+=("$svc")
            [[ "$state" != failed ]] || failed_services+=("$svc")
        else
            pre_existing_unhealthy_services+=("$svc")
        fi
    done
    if [[ "$all_healthy" = "1" ]] && verify_stack_functional_health "${services[@]}"; then
        if (( ${#pre_existing_unhealthy_services[@]} > 0 )); then
            print_warn "Proceeding despite service(s) unhealthy before this update started too (not a regression this update caused, so not blocking it): ${pre_existing_unhealthy_services[*]}"
        fi
        return 0
    fi
    # What: a service Docker marks failed ends the wait
    # Why: waiting on keeps a broken stack running
    # From: Issue #1683
    if (( ${#failed_services[@]} > 0 )); then
        print_error "Docker reports ${failed_services[*]} as unhealthy or stopped after $((SECONDS - start)) s; the gate ends now."
        return 2
    fi
    return 1
}
wait_for_whole_stack() {
    local stack_dir="$1" env_file="$2" wait_services wait_ui
    local -a started_services=()
    _UPDATE_STACK_DIR="$stack_dir"
    _UPDATE_ENV_FILE="$env_file"
    wait_services=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    wait_ui=$(prod_env_default SETUP_HEALTH_WAIT_UI_SECONDS) || exit $?
    stack_services_into started_services "$stack_dir" "$env_file" \
        || { print_error "Failed to list the services in $stack_dir (exit $?)."; return 2; }
    wait_for_stack_health "$((wait_services + wait_ui))" "${started_services[@]}"
}
started_stack_health_gate() {
    local rc=0
    print_step "Waiting for healthy containers"
    wait_for_whole_stack "$1" "$2" || rc=$?
    [[ "$rc" -ne 2 ]] || die "Cannot check the stack in $1 without its service list."
    if [[ "$rc" -eq 0 ]]; then
        print_ok "All containers are healthy"
        return 0
    fi
    print_warn "See: $SCRIPT_DIR/setup.sh debug, or docker logs <container>"
    return 1
}
rollback_stack_update() {
    local install_dir="$1"
    local backup_root="$BACKUP_ROOT"
    local latest_backup="" backups sorted_backups code="$SCRIPT_DIR"

    if [[ -d "$backup_root" ]]; then
        # What: skips .partial files of older setup.sh
        # Why: they were unfinished archives
        # From: Issue #1683 | PR #2017
        if ! backups=$(find "$backup_root" -maxdepth 1 -name 'lancache-ng-config-*.tar.*' ! -name '*.partial' -print); then
            print_error "Failed to list the backups under $backup_root; cannot roll back automatically."
            return 1
        fi
        sorted_backups=$(sort <<< "$backups") \
            || die "Failed to sort the backups under $backup_root (exit $?)."
        latest_backup="${sorted_backups##*$'\n'}"
    fi
    if [[ -z "$latest_backup" ]]; then
        print_error "No pre-update backup archive found under $backup_root; cannot roll back automatically."
        return 1
    fi

    # What: a channel switch goes back by the current link
    # Why: the old dir kept its code; its backup restores
    # From: Issue #1683 | PR #1858
    if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]]; then
        local link
        # What: the new containers go before the restore
        # Why: old code takes them for another install
        # From: Issue #1683 | PR #2020
        remove_containers_of_dir "$install_dir" || return 1
        link=$(channel_active_link) || exit $?
        if is_channel_root_dir "$LANCACHE_UPDATE_SWITCHED_FROM"; then
            rm -f -- "$link" || { print_error "Failed to remove $link (exit $?)."; return 1; }
        else
            ln -sfn "${LANCACHE_UPDATE_SWITCHED_FROM##*/}" "$link" \
                || { print_error "Failed to point $link back (exit $?)."; return 1; }
        fi
        print_warn "Code of the stack is $LANCACHE_UPDATE_SWITCHED_FROM again"
        # What: the copied stack files leave the new dir
        # Why: one copy of credentials; a switch recopies
        # From: Issue #1683 | PR #1858
        local f
        for f in "${CHANNEL_STACK_FILES[@]}"; do
            rm -f -- "$LANCACHE_UPDATE_REPO/$PROD_STACK_REL/$f" \
                || { print_error "Failed to remove $LANCACHE_UPDATE_REPO/$PROD_STACK_REL/$f (exit $?)."; return 1; }
        done
        install_dir="$LANCACHE_UPDATE_FROM_INSTALL"
        code="$LANCACHE_UPDATE_SWITCHED_FROM"
    # What: the checkout returns to its pre-update revision
    # Why: old config on new compose would be a mixed stack
    # From: Issue #1683 | PR #1858
    elif [[ -n "${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        # What: no branch = a detached fixed-tag checkout
        # Why: -B needs a name; --detach restores it
        # From: Issue #1683 | PR #1858
        local -a back=(-B "${LANCACHE_UPDATE_BRANCH:-}")
        [[ -n "${LANCACHE_UPDATE_BRANCH:-}" ]] || back=(--detach)
        git -C "$LANCACHE_UPDATE_REPO" checkout -q -f "${back[@]}" "$LANCACHE_UPDATE_OLD_SHA" \
            || { print_error "Failed to return $LANCACHE_UPDATE_REPO to $LANCACHE_UPDATE_OLD_SHA (exit $?)."; return 1; }
        print_warn "Returned $LANCACHE_UPDATE_REPO to $LANCACHE_UPDATE_OLD_SHA"
        code="$LANCACHE_UPDATE_REPO"
    fi
    print_warn "Rolling back to pre-update backup: $latest_backup"
    # What: the restored .env alone names the images
    # Why: values given for the update outrank it in a child
    # From: Issue #1683 | PR #2020
    unset LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX LANCACHE_IMAGE_CHANNEL LANCACHE_IMAGE_TAG LANCACHE_CHANNEL_PINS
    # What: the old code restores its stack and waits for it
    # Why: its compose needs its own SOT, not this script's
    # From: Issue #1683 | PR #2020
    if env -u LANCACHE_UPDATE_RESUMED bash "$code/setup.sh" restore "$latest_backup" "$install_dir"; then
        # What: the restored .env names the old channel
        # Why: the backup holds the asked one, not the run
        # From: Issue #1683 | PR #1858
        if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}" ]] && ! is_channel_root_dir "$LANCACHE_UPDATE_SWITCHED_FROM"; then
            local old_channel="${LANCACHE_UPDATE_SWITCHED_FROM##*/}" f
            # What: only the restored files get the channel
            # Why: old .env.local wins over a new .env
            # From: Issue #1683 | PR #2020
            for f in "$install_dir/.env" "$install_dir/.env.local"; do
                [[ ! -f "$f" ]] || set_env_key LANCACHE_IMAGE_CHANNEL "$old_channel" "$f"
            done
            print_warn "LANCACHE_IMAGE_CHANNEL is $old_channel again; set it anew and run update to retry the switch"
        fi
        # What: old stack must be healthy before success
        # Why: no success message while containers are down
        # From: Issue #1683 | PR #1991
        local restored_env STACK_SETUP_SH="$code/setup.sh"
        restored_env=$(runtime_env_file_for_install_dir "$install_dir") \
            || { print_error "Cannot resolve the env file of $install_dir (exit $?)."; return 1; }
        if ! wait_for_whole_stack "$install_dir" "$restored_env"; then
            print_error "Rollback restored the files, but the stack is not healthy; start it with: $code/setup.sh compose $install_dir up -d"
            return 1
        fi
        print_ok "Rollback completed; stack restored to its pre-update state."
        return 0
    fi
    print_error "Rollback itself failed; inspect $latest_backup and $install_dir directly."
    return 1
}
apply_stack_update_ordered() {
    local install_dir="$1"
    local -a all_services other_services rollback=("${@:2}")
    [[ "${#rollback[@]}" -gt 0 ]] || rollback=(rollback_stack_update "$install_dir")
    local svc wait_services wait_ui ui_svc

    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    wait_services=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    wait_ui=$(prod_env_default SETUP_HEALTH_WAIT_UI_SECONDS) || exit $?
    stack_services_into all_services "$install_dir" "$_UPDATE_ENV_FILE" \
        || die "Cannot list the services of $install_dir (exit $?); nothing was started."
    other_services=()
    for svc in "${all_services[@]}"; do
        [[ "$svc" = "$ui_svc" ]] && continue
        other_services+=("$svc")
    done
    # What: fails closed if no other service exists
    # Why: empty args would make compose start every service
    # From: Issue #1683 | PR #2020
    (( ${#other_services[@]} > 0 )) \
        || die "Only the Admin UI is in this compose configuration; nothing was started."

    # What: old services stop with the second step
    # Why: DNS answers on until the new configs are written
    # From: Issue #1683 | PR #2020
    if stack_update_step "Starting Admin UI (first)" "Failed to start the Admin UI." \
            stack_up "$install_dir" "$_UPDATE_ENV_FILE" -d "$ui_svc" \
        && stack_update_step "Verifying the Admin UI is healthy" "Admin UI did not become healthy in time." \
            wait_for_stack_health "$wait_ui" "$ui_svc" \
        && stack_update_step "Starting the other services" "Failed to start the other services." \
            stack_up "$install_dir" "$_UPDATE_ENV_FILE" -d --remove-orphans "${other_services[@]}" \
        && stack_update_step "Verifying the whole stack is healthy" "The stack did not become healthy in time." \
            wait_for_stack_health "$wait_services" "${all_services[@]}"; then
        print_ok "Whole stack verified healthy"
        return 0
    fi
    # What: 1 = rolled back, 2 = the rollback failed too
    # Why: callers must not claim a rollback that failed
    # From: Issue #1683 | PR #1858
    "${rollback[@]}" || return 2
    return 1
}
stack_update_step() {
    local banner="$1" failure="$2" rc=0
    shift 2
    print_step "$banner"
    # What: the step runs in a subshell
    # Why: a die inside a step must reach the rollback path
    # From: Issue #1683 | PR #1858
    ( "$@" ) || rc=$?
    [[ "$rc" -ne 0 ]] || return 0
    print_error "$failure (exit $rc)"
    return 1
}
checkout_branch_name() {
    local repo_dir="$1" branch="" rc=0
    branch=$(git -C "$repo_dir" symbolic-ref --quiet --short HEAD) || rc=$?
    [[ "$rc" -le 1 ]] || die "Failed to read the branch of $repo_dir (exit $rc)."
    printf '%s\n' "$branch"
}
clone_code() {
    git clone "${LANCACHE_REPO_URL}.git" "$1"
}
checkout_own_branch() {
    local branch
    branch=$(checkout_branch_name "$1") || exit $?
    [[ -z "$branch" ]] || is_channel_branch "$branch" || printf '%s\n' "$branch"
}
checkout_head() {
    git -C "$1" rev-parse HEAD || die "Failed to read HEAD of $1 (exit $?)."
}
channel_checkout_target() {
    local repo_dir="$1" channel="$2" tag="$3" branch target changes
    if [[ ! -e "$repo_dir/.git" ]]; then
        print_ok "$repo_dir is not a git checkout; its files stay as they are" >&2
        return 0
    fi
    branch=$(checkout_own_branch "$repo_dir") || exit $?
    # What: a branch outside the channel branches stays
    # Why: the operator chose that revision (AG-OP-009)
    # From: Issue #1683 | PR #1858
    if [[ -n "$branch" ]]; then
        print_warn "Checkout $repo_dir is on $branch, no channel branch; repository not updated." >&2
        return 0
    fi
    target=$(lancache_channel_code_ref "$channel" "$tag") || exit $?
    if [[ -z "$target" ]]; then
        print_warn "Channel $channel has no LANCACHE_IMAGE_TAG; repository not updated." >&2
        return 0
    fi
    # What: config/prod edits do not hold the code back
    # Why: the update moves them before it moves the code
    # From: Issue #1683 | PR #2020
    changes=$(git_tracked_changes "$repo_dir" ':!config/prod/*.env') || exit $?
    if [[ -n "$changes" ]]; then
        print_warn "Checkout $repo_dir has local changes; repository not updated:"$'\n'"$changes" >&2
        return 0
    fi
    printf '%s\n' "$target"
}
channel_code_dir() {
    local pointer
    pointer=$(lancache_stack_pointer_channel_for "$1") || exit $?
    printf '%s/%s\n' "$DEFAULT_INSTALL_DIR" "$pointer"
}
channel_active_link() {
    printf '%s/current\n' "$DEFAULT_INSTALL_DIR"
}
is_channel_root_dir() {
    [[ "$(realpath -m "$1")" = "$(realpath -m "$DEFAULT_INSTALL_DIR")" ]]
}
is_channel_layout_repo() {
    local repo root pointers
    repo=$(realpath -m "$1")
    root=$(realpath -m "$DEFAULT_INSTALL_DIR")
    [[ "$repo" != "$root" ]] || return 0
    [[ "${repo%/*}" = "$root" ]] || return 1
    pointers=$(lancache_release_rows channel) || exit $?
    list_has "${repo##*/}" "$pointers"
}
ensure_channel_checkout() {
    local dir="$1" target="$2"
    if [[ ! -e "$dir/.git" ]]; then
        [[ ! -e "$dir" ]] || die "$dir exists but is no git checkout; move it away, then rerun setup.sh."
        mkdir -p "${dir%/*}" || die "Failed to create ${dir%/*} (exit $?)."
        clone_code "$dir" || die "Failed to clone into $dir (exit $?)."
    fi
    sync_repo_to_code_ref "$dir" "$target"
}
set_active_channel_dir() {
    local dir="$1" link
    link=$(channel_active_link) || exit $?
    ln -sfn "${dir##*/}" "$link" || die "Failed to point $link at $dir (exit $?)."
}
channel_code_checkout() {
    local channel="$1" target dir branch words
    CHANNEL_CODE_DIR="" CHANNEL_CODE_OLD="" CHANNEL_CODE_IN_PLACE=0
    # What: a named non-channel branch installs in place
    # Why: the operator chose that revision (AG-OP-009)
    # From: Issue #1683 | PR #1858
    if [[ -e "$SCRIPT_DIR/.git" ]]; then
        branch=$(checkout_own_branch "$SCRIPT_DIR") || exit $?
        if [[ -n "$branch" ]]; then
            print_warn "Checkout $SCRIPT_DIR is on $branch, no channel branch; installing from it."
            printf "  Compose files and this setup.sh come from that branch.\n"
            words=$(lancache_channel_branch_words) || exit $?
            printf "  Updates will not move the checkout; switch it to\n"
            printf "  %s to follow a channel.\n" "$words"
            CHANNEL_CODE_DIR="$SCRIPT_DIR" CHANNEL_CODE_IN_PLACE=1
            return 0
        fi
    fi
    dir=$(channel_code_dir "$channel") || exit $?
    target=$(resolve_setup_bootstrap_ref) || exit $?
    [[ -n "$target" ]] || target=$(lancache_channel_code_ref "$channel" "${LANCACHE_IMAGE_TAG:-}") || exit $?
    [[ -n "$target" ]] || die "Channel $channel needs LANCACHE_IMAGE_TAG to name its code."
    [[ ! -e "$dir/.git" ]] || CHANNEL_CODE_OLD=$(checkout_head "$dir") || exit $?
    print_step "Code of channel $channel in $dir ($target)"
    ensure_channel_checkout "$dir" "$target"
    set_active_channel_dir "$dir"
    CHANNEL_CODE_DIR="$dir"
}
install_repo_follow_channel() {
    local channel="$1" dir link old new
    shift
    channel_code_checkout "$channel"
    [[ "$CHANNEL_CODE_IN_PLACE" = 0 ]] || return 0
    dir="$CHANNEL_CODE_DIR" old="$CHANNEL_CODE_OLD"
    link=$(channel_active_link) || exit $?
    new=$(checkout_head "$dir") || exit $?
    # What: running from current at its HEAD goes on here
    # Why: units then name current, the link, not a dir
    # From: Issue #1683 | PR #1858
    if [[ "$SCRIPT_DIR" = "$link" && "$new" = "$old" ]]; then
        print_ok "Code of channel $channel is at $new"
        return 0
    fi
    print_ok "Continuing with $link/setup.sh ($new)"
    # What: the new setup.sh keeps the chosen channel
    # Why: its channel prompt is then skipped, not repeated
    # From: Issue #1683 | PR #1858
    export LANCACHE_IMAGE_CHANNEL="$channel"
    exec_setup_sh "$link/setup.sh" "nothing was installed yet." "$@"
}
remove_root_checkout() {
    local root="$1" changes list f d sorted local_commit
    local -a dirs=()
    changes=$(git_tracked_changes "$root") || exit $?
    # What: changed tracked files keep the whole old code
    # Why: such a file may hold data; nothing is guessed
    # From: Issue #1683 | PR #1858
    if [[ -n "$changes" ]]; then
        print_warn "Old code in $root stays; these tracked files differ:"$'\n'"$changes"
        return 0
    fi
    # What: commits on no remote or a stash keep it too
    # Why: only .git holds them; no backup has them
    # From: Issue #1683 | PR #2017
    local_commit=$(git -C "$root" rev-list --max-count=1 HEAD --branches --not --remotes) \
        || die "Failed to list the local commits of $root (exit $?)."
    if [[ -n "$local_commit" ]] || git -C "$root" rev-parse --verify --quiet refs/stash > /dev/null; then
        print_warn "Old code in $root stays: it holds saved work (git commits or a git stash) that exists nowhere else. Push or drop that work; the next update then removes the old code."
        return 0
    fi
    list=$(mktemp) || die "Failed to create a temporary file (exit $?)."
    git -C "$root" ls-files -z > "$list" || die "Failed to list the files of $root (exit $?)."
    while IFS= read -r -d '' f; do
        rm -f -- "$root/$f" || die "Failed to remove $root/$f (exit $?)."
        [[ "$f" != */* ]] || dirs+=("${f%/*}")
    done < "$list"
    rm -f -- "$list" || die "Failed to remove $list (exit $?)."
    for f in .env .env.local .env.lock; do
        rm -f -- "$root/$PROD_STACK_REL/$f" || die "Failed to remove $root/$PROD_STACK_REL/$f (exit $?)."
    done
    # What: drops emptied code dirs, deepest first
    # Why: a dir with data or other files must stay
    # From: Issue #1683 | PR #1858
    sorted=$(printf '%s\n' "${dirs[@]}" | sort -ru) || die "Failed to sort the code dirs of $root (exit $?)."
    while IFS= read -r d; do
        [[ -n "$d" ]] || continue
        remove_empty_dirs_up "$root" "$d"
    done <<< "$sorted"
    rm -rf -- "$root/.git" || die "Failed to remove $root/.git (exit $?)."
    print_ok "Old code in $root removed; its data stays"
}
switch_channel_dir_and_resume() {
    local install_dir="$1" repo_dir="$2" channel="$3" target="$4" dir link old="" f
    local -a files=("${CHANNEL_STACK_FILES[@]}")
    dir=$(channel_code_dir "$channel") || exit $?
    link=$(channel_active_link) || exit $?
    [[ ! -e "$dir/.git" ]] || old=$(checkout_head "$dir") || exit $?
    print_step "Moving the stack to $dir (channel $channel)"
    # What: old copies of the stack files leave first
    # Why: the running stack owns them; a copy is redone
    # From: Issue #1683 | PR #1858
    for f in "${files[@]}"; do
        rm -f -- "$dir/$PROD_STACK_REL/$f" || die "Failed to remove $dir/$PROD_STACK_REL/$f (exit $?)."
    done
    ensure_channel_checkout "$dir" "$target"
    for f in "${files[@]}"; do
        # What: a .env that is a template stays behind
        # Why: beside it, .env.local would win forever
        # From: Issue #1683 | PR #2020
        [[ "$f" != .env || "$_UPDATE_ENV_FILE" = "$install_dir/.env" ]] || continue
        [[ -f "$install_dir/$f" ]] || continue
        cp -p -- "$install_dir/$f" "$dir/$PROD_STACK_REL/$f" \
            || die "Failed to copy $install_dir/$f to $dir/$PROD_STACK_REL (exit $?)."
    done
    # What: the copied .env names the new channel
    # Why: else the next update moves the stack back
    # From: Issue #1683 | PR #1858
    set_env_key LANCACHE_IMAGE_CHANNEL "$channel" "$dir/$PROD_STACK_REL/${_UPDATE_ENV_FILE##*/}"
    set_active_channel_dir "$dir"
    print_ok "Stack settings copied to $dir; continuing with its setup.sh"
    # What: the switch is undone by the link, not by git
    # Why: the old dir keeps its code; rollback starts it
    # From: Issue #1683 | PR #1858
    export_update_resume_state "$dir" "" ""
    export LANCACHE_UPDATE_SWITCHED_FROM="$repo_dir" LANCACHE_UPDATE_FROM_INSTALL="$install_dir"
    [[ -n "$old" ]] || print_ok "New channel dir $dir"
    exec_setup_sh "$link/setup.sh" "the stack was not changed." update "$link/$PROD_STACK_REL"
}
update_code_plan() {
    local -n _plan_action="$1" _plan_repo="$2" _plan_channel="$3" _plan_target="$4"
    local install_dir="$5" tag branch dir commit head
    _plan_action=stay _plan_repo="$install_dir" _plan_target=""
    install_dir_is prod "$install_dir" && _plan_repo=$(deploy_prod_repo_root "$install_dir")
    _plan_channel=$(resolve_lancache_image_channel "$_UPDATE_ENV_FILE") || exit $?
    tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$_UPDATE_ENV_FILE") || exit $?
    # What: another channel's dir or the old root moves
    # Why: each channel runs the code of its own dir
    # From: Issue #1683 | PR #1858
    if [[ -e "$_plan_repo/.git" ]] && is_channel_layout_repo "$_plan_repo"; then
        branch=$(checkout_own_branch "$_plan_repo") || exit $?
        dir=$(channel_code_dir "$_plan_channel") || exit $?
        if [[ -z "$branch" && "$(realpath -m "$_plan_repo")" != "$(realpath -m "$dir")" ]]; then
            _plan_target=$(lancache_channel_code_ref "$_plan_channel" "$tag") || exit $?
            [[ -n "$_plan_target" ]] || die "Channel $_plan_channel needs LANCACHE_IMAGE_TAG to name its code."
            _plan_action=switch
            return 0
        fi
    fi
    _plan_target=$(channel_checkout_target "$_plan_repo" "$_plan_channel" "$tag") || exit $?
    if [[ -z "$_plan_target" ]]; then
        # What: staying code is updated by its own setup.sh
        # Why: other setup.sh code does not fit its compose
        # From: Issue #1683 | PR #2020
        [[ ! -f "$_plan_repo/setup.sh" ]] || cmp -s "$SCRIPT_DIR/setup.sh" "$_plan_repo/setup.sh" \
            || die "The code in $_plan_repo stays as it is, and $SCRIPT_DIR/setup.sh is another version. Clear the reason above and rerun, or run $_plan_repo/setup.sh update $install_dir. The stack was not changed."
        return 0
    fi
    pin_channel_stack "$_plan_repo" "$_plan_target" "$_UPDATE_ENV_FILE"
    commit=$(channel_ref_commit "$_plan_repo" "$_plan_target") || exit $?
    head=$(checkout_head "$_plan_repo") || exit $?
    if [[ "$commit" = "$head" ]]; then
        print_ok "Repository already at $head"
        return 0
    fi
    _plan_action=move
}
update_repo_and_resume() {
    local install_dir="$1" action="$2" repo_dir="$3" channel="$4" target="$5"
    local branch old new
    case "$action" in
        stay) return 0 ;;
        switch) switch_channel_dir_and_resume "$install_dir" "$repo_dir" "$channel" "$target" ;;
    esac
    branch=$(checkout_branch_name "$repo_dir") || exit $?
    old=$(checkout_head "$repo_dir") || exit $?
    print_step "Updating repo to $target (channel $channel)"
    sync_repo_to_code_ref "$repo_dir" "$target"
    new=$(checkout_head "$repo_dir") || exit $?
    if [[ "$new" = "$old" ]]; then
        print_ok "Repository already at $new"
        return 0
    fi
    print_ok "Repository moved $old -> $new; continuing with its setup.sh"
    export_update_resume_state "$repo_dir" "$branch" "$old"
    exec_setup_sh "$repo_dir/setup.sh" "the stack was not changed." update "$install_dir"
}
export_update_resume_state() {
    local repo="$1" branch="$2" old_sha="$3" baseline="" svc
    for svc in "${!_UPDATE_HEALTH_BASELINE[@]}"; do baseline+="${svc}=${_UPDATE_HEALTH_BASELINE[$svc]} "; done
    export LANCACHE_UPDATE_RESUMED=1 LANCACHE_UPDATE_REPO="$repo" LANCACHE_UPDATE_BRANCH="$branch" \
        LANCACHE_UPDATE_OLD_SHA="$old_sha" LANCACHE_UPDATE_BASELINE="$baseline" LANCACHE_BACKUP_ROOT="$BACKUP_ROOT" \
        CONVERGENCE_TIMER_WAS_ACTIVE CONVERGENCE_TIMER_WAS_ENABLED CONVERGENCE_SERVICE_WAS_ACTIVE
}
exec_setup_sh() {
    local script="$1" failed="$2" rc
    shift 2
    chmod +x "$script" || die "Failed to make $script executable (exit $?)."
    shopt -s execfail
    set +e
    exec "$script" "$@"
    rc=$?
    set -e
    die "Failed to start $script (exit $rc); $failed"
}
update_resume_handoff() {
    local pair
    local -a pairs=()
    [[ -n "${CONVERGENCE_TIMER_WAS_ACTIVE:-}" && -n "${CONVERGENCE_TIMER_WAS_ENABLED:-}" \
        && -n "${CONVERGENCE_SERVICE_WAS_ACTIVE:-}" && -n "${LANCACHE_UPDATE_REPO:-}" ]] \
        || die "LANCACHE_UPDATE_RESUMED is set without the state of the paused update; rerun setup.sh update without it."
    _UPDATE_HEALTH_BASELINE=()
    # What: read -a splits the pairs without glob expansion
    # Why: an unquoted loop word would expand * or ?
    # From: Issue #1683 | PR #1858
    read -ra pairs <<< "${LANCACHE_UPDATE_BASELINE:-}"
    for pair in "${pairs[@]}"; do
        _UPDATE_HEALTH_BASELINE["${pair%%=*}"]="${pair#*=}"
    done
    print_ok "Continuing the update with $LANCACHE_UPDATE_REPO/setup.sh"
}
stack_container_drift() {
    local install_dir="$1" env_file="$2" hashes svc want have id
    local -a all=() wanted=()
    hashes=$(stack_compose "$install_dir" "$env_file" config --hash '*') \
        || { printf 'compose config --hash failed (exit %s)\n' "$?"; return 0; }
    stack_services_into all "$install_dir" "$env_file" \
        || { printf 'the service list failed (exit %s)\n' "$?"; return 0; }
    wanted_stack_services wanted "$env_file" "${all[@]}"
    while read -r svc want; do
        [[ -n "$svc" ]] || continue
        id=$(service_container_id "$svc") || { printf '%s: container lookup failed\n' "$svc"; continue; }
        if [[ -z "$id" ]]; then
            printf '%s has no container\n' "$svc"
            continue
        fi
        have=$(docker inspect --format '{{index .Config.Labels "com.docker.compose.config-hash"}}' "$id") \
            || { printf '%s: docker inspect failed (exit %s)\n' "$svc" "$?"; continue; }
        [[ "$have" = "$want" ]] || printf '%s runs an older config\n' "$svc"
        ! list_has "$svc" "${wanted[@]}" || service_container_is_healthy "$svc" \
            || printf '%s is not running healthy\n' "$svc"
    done <<< "$hashes"
}
update_pending_reasons() {
    local install_dir="$1" code_action="$2" edited tag want have
    [[ "$code_action" = stay ]] || printf 'the code moves (%s)\n' "$code_action"
    if install_dir_is prod "$install_dir"; then
        edited=$(config_prod_edited_files "$(deploy_prod_repo_root "$install_dir")") || exit $?
        [[ -z "$edited" ]] || printf 'config/prod has local edits\n'
    fi
    image_pin_fingerprints want have "$_UPDATE_ENV_FILE" tag
    [[ "$want" = "$have" ]] || printf 'the image pins change (%s)\n' "$tag"
    stack_container_drift "$install_dir" "$_UPDATE_ENV_FILE"
}
perform_stack_update_flow() {
    local install_dir="$1" migrated=0
    # What: refuses an unsupported arch before any change
    # Why: the quickstart migration below already mutates
    # From: Issue #1683 | PR #1858
    assert_prebuilt_image_platform_supported
    # What: secret tools before the migration and .env step
    # Why: both may make a secret; nothing changed yet
    # From: Issue #1683 | PR #2017
    install_secret_generator_tools
    if install_dir_is quickstart "$install_dir"; then
        migrate_quickstart_install "$install_dir" || exit $?
        install_dir="${PROD_COMPOSE%/*}"
        migrated=1
    fi
    install_dir=$(resolve_stack_dir_checked "$install_dir") || exit $?
    # What: installs curl, dig and jq before any mutation
    # Why: the functional health gate must not silently skip
    # From: Issue #1683 | PR #1858
    install_health_gate_tools
    ensure_docker_userland_proxy
    cd "$install_dir"
    _UPDATE_ENV_FILE=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    _UPDATE_STACK_DIR="$install_dir"
    # What: new key names join before the first compose call
    # Why: after git pull the new compose needs them at once
    # From: Issue #1683 | PR #1912
    env_key_or_old_name "$_UPDATE_ENV_FILE" add
    UPDATE_CONVERGENCE_COMPLETED=0
    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" = 1 ]]; then
        update_resume_handoff
        UPDATE_CONVERGENCE_PAUSED=1
        trap resume_lancache_convergence_after_failed_update EXIT
    else
        # What: an update without work keeps the stack up
        # Why: the backup would stop it for nothing
        # From: Issue #1683
        local plan_action plan_repo plan_channel plan_target pending project
        # What: the dir must be the one the project uses
        # Why: the backup would stop another install's stack
        # From: Issue #1683 | PR #2020
        if [[ "$migrated" = 0 ]]; then
            project=$(compose_config_value "$install_dir" "$_UPDATE_ENV_FILE" --project) || exit $?
            guard_project_is_own update "$install_dir" "$project"
        fi
        update_code_plan plan_action plan_repo plan_channel plan_target "$install_dir"
        if [[ "$migrated" = 0 ]]; then
            pending=$(update_pending_reasons "$install_dir" "$plan_action") || exit $?
            if [[ -z "$pending" ]]; then
                # What: old key names leave on a no-op
                # Why: no code move or rollback needs them
                # From: Issue #1683 | PR #1912
                env_key_or_old_name "$_UPDATE_ENV_FILE" move
                print_ok "Nothing to update: code, image pins and containers are current; the stack keeps running."
                return 0
            fi
            print_ok "Update needed: $(lines_joined '; ' "$pending")"
        fi
        # What: health baseline before sync, backup, restart
        # Why: a later restart bakes regressions into it
        # From: Issue #1391
        print_step "Capturing pre-update health baseline"
        capture_stack_health_baseline "$install_dir" "$_UPDATE_ENV_FILE"
        start_update_convergence_pause
    fi

    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]]; then
        print_step "Creating pre-update rollback backup"
        if ! ( cmd_backup --config "$install_dir" ); then
            trap - EXIT
            resume_lancache_convergence_after_update true
            UPDATE_CONVERGENCE_COMPLETED=1
            die "Pre-update rollback backup failed. The convergence timer was restored because no update mutations were applied."
        fi
    fi

    # What: template edits move out after the backup
    # Why: a rollback needs them where the old code reads
    # From: Issue #1683 | PR #2020
    if install_dir_is prod "$install_dir"; then
        adopt_config_prod_edits "$(deploy_prod_repo_root "$install_dir")"
    fi
    if [[ "${LANCACHE_UPDATE_RESUMED:-0}" != 1 ]]; then
        update_repo_and_resume "$install_dir" "$plan_action" "$plan_repo" "$plan_channel" "$plan_target"
    fi

    # What: after a code move a failed .env step rolls back
    # Why: the moved code must not stay with the old stack
    # From: Issue #1683 | PR #1858
    if [[ -n "${LANCACHE_UPDATE_SWITCHED_FROM:-}${LANCACHE_UPDATE_OLD_SHA:-}" ]]; then
        _UPDATE_ROLLBACK_DIR="$install_dir"
        trap rollback_update_after_env_failure EXIT
    fi
    if install_dir_is prod "$install_dir"; then
        ensure_public_suffix_list "$(deploy_prod_repo_root "$install_dir")"
    fi
    migrate_env_for_update "$install_dir"
    validate_compose_config "$install_dir"
    trap resume_lancache_convergence_after_failed_update EXIT

    print_step "Pulling selected images"
    if ! stack_compose "$install_dir" "$_UPDATE_ENV_FILE" pull; then
        # What: a failed pull restores code and .env
        # Why: new code with an old stack would mix
        # From: Issue #1683 | PR #1858
        trap - EXIT
        UPDATE_CONVERGENCE_COMPLETED=1
        rollback_stack_update "$install_dir" \
            || die_convergence_kept_paused "Pulling the images failed, and the rollback to the pre-update backup failed too." "$install_dir"
        resume_lancache_convergence_after_update
        die_with_recovery_help "Failed to pull required container images; the update was rolled back. Check network access and GHCR authentication, then rerun setup.sh update." "$install_dir"
    fi

    ensure_ui_password_hash "$_UPDATE_ENV_FILE"
    validate_compose_config "$install_dir"

    local apply_rc=0
    apply_stack_update_ordered "$install_dir" || apply_rc=$?
    if [[ "$apply_rc" -ne 0 ]]; then
        trap - EXIT
        UPDATE_CONVERGENCE_COMPLETED=1
        [[ "$apply_rc" -eq 1 ]] \
            || die_convergence_kept_paused "The update failed its health gate, and the rollback to the pre-update backup failed too." "$install_dir"
        resume_lancache_convergence_after_update
        die_with_recovery_help "Update failed its post-update health gate and was rolled back to the pre-update backup. Investigate before retrying." "$install_dir"
    fi

    local legacy_ca_root
    legacy_ca_root=$(legacy_repo_root "$install_dir") || exit $?
    migrate_legacy_ca "$legacy_ca_root/certs" "$_UPDATE_ENV_FILE" 1
    # What: the root keeps no code once a channel dir runs
    # Why: switch and quickstart migration both leave it
    # From: Issue #1683 | PR #2002
    if [[ -e "$DEFAULT_INSTALL_DIR/.git" && "$(realpath -m "$install_dir")" != "$(realpath -m "$DEFAULT_INSTALL_DIR/$PROD_STACK_REL")" ]]; then
        migrate_legacy_ca "$DEFAULT_INSTALL_DIR/certs" "$_UPDATE_ENV_FILE" 1
        write_lancache_host_services "$(channel_active_link)/$PROD_STACK_REL"
        remove_root_checkout "$DEFAULT_INSTALL_DIR"
    fi
    trap - EXIT
    resume_lancache_convergence_after_update
    UPDATE_CONVERGENCE_COMPLETED=1
    print_ok "Stack updated"
}
cmd_update() {
    local install_dir="${1:-$DEFAULT_INSTALL_DIR}"
    install_dir=$(resolve_stack_dir "$install_dir") || exit $?
    # What: update refuses a secondary dir
    # Why: it would migrate the secondary into a primary
    # From: Issue #1683 | PR #2017
    ! install_dir_is secondary "$install_dir" \
        || die "$install_dir is a secondary DNS node; update only runs a primary. Update it with: setup.sh secondary --name $(secondary_name_of "$install_dir") --rotate (asks for a new token). Nothing was changed."
    # What: a lone setup.sh first fetches its channel code
    # Why: without it a v0.3 quickstart is not migrated
    # From: Issue #1683
    if [[ ! -f "$PROD_COMPOSE" ]]; then
        local env_file channel tag
        env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
        [[ -f "$env_file" ]] || die_no_stack_found "$install_dir"
        channel=$(resolve_lancache_image_channel "$env_file") || exit $?
        tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
        if is_commit_image_tag "$tag" || is_release_tag "$tag"; then
            export LANCACHE_IMAGE_TAG="$tag"
        fi
        install_missing_tools git
        install_repo_follow_channel "$channel" update "$install_dir"
        die "setup.sh did not continue from the code of channel $channel; the stack in $install_dir was not changed."
    fi
    perform_stack_update_flow "$install_dir"
}
cmd_compose() {
    local install_dir env_file
    [[ $# -ge 1 ]] || die "Usage: setup.sh compose <install-dir> <compose args>"
    install_dir=$(resolve_stack_dir_checked "$1") || exit $?
    shift
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    local arg
    # What: a bare "up" goes through stack_up
    # Why: a service the operator names is started as asked
    # From: Issue #1683
    if [[ "${1:-}" = "up" ]]; then
        for arg in "${@:2}"; do
            [[ "$arg" = -* ]] || { stack_compose "$install_dir" "$env_file" "$@"; return; }
        done
        shift
        stack_up "$install_dir" "$env_file" "$@"
        return
    fi
    stack_compose "$install_dir" "$env_file" "$@"
}
stack_up() {
    local install_dir="$1" env_file="$2" svc wait=0 rc=0
    local -a flags=() services=() wanted=() idle=()
    shift 2
    while [[ $# -gt 0 && "$1" = -* ]]; do
        # What: --wait-healthy: 0 ok, 1/2 gate, 3 up failed
        # Why: callers tell a failed start from a sick stack
        # From: Issue #1683 | PR #1858
        if [[ "$1" = --wait-healthy ]]; then
            wait=1
        else
            flags+=("$1")
        fi
        shift
    done
    if [[ "$wait" = 1 ]]; then
        stack_up "$install_dir" "$env_file" "${flags[@]}" "$@" || return 3
        wait_for_whole_stack "$install_dir" "$env_file" || rc=$?
        return "$rc"
    fi
    services=("$@")
    if (( ${#services[@]} == 0 )); then
        stack_services_into services "$install_dir" "$env_file" || {
            print_error "Cannot list the services of $install_dir (exit $?); nothing was started."
            return 1
        }
    fi
    wanted_stack_services wanted "$env_file" "${services[@]}"
    for svc in "${services[@]}"; do
        list_has "$svc" "${wanted[@]}" || idle+=("$svc")
    done
    # What: created with the current config, not started
    # Why: the ui can only start a container that exists
    # From: Issue #1683
    if (( ${#idle[@]} > 0 )); then
        stack_compose "$install_dir" "$env_file" up --no-start "${idle[@]}" || return $?
    fi
    (( ${#wanted[@]} > 0 )) || return 0
    stack_compose "$install_dir" "$env_file" up "${flags[@]}" "${wanted[@]}"
}
timespan_seconds() {
    local span="$1"
    case "$span" in
        *min) uint_in_range "${span%min}" 0 && printf '%s\n' "$(( 10#${span%min} * 60 ))" && return 0 ;;
        *h) uint_in_range "${span%h}" 0 && printf '%s\n' "$(( 10#${span%h} * 3600 ))" && return 0 ;;
        *s) uint_in_range "${span%s}" 0 && printf '%s\n' "$(( 10#${span%s} ))" && return 0 ;;
    esac
    die "Unsupported time span '$span'; use <n>s, <n>min or <n>h."
}
openrc_loop_sleep() {
    local seconds="$1" pid rc=0
    (( seconds > 0 )) || return 0
    sleep "$seconds" &
    pid=$!
    wait "$pid" || rc=$?
    if [[ "$rc" -gt 128 && -n "$(jobs -pr)" ]]; then
        kill "$pid" || print_warn "Failed to end sleep $pid (exit $?)."
    fi
}
cmd_openrc_loop() {
    local job="${1:-}" stack_dir="${2:-}" defaults first interval spread=0 calendar rc
    [[ -n "$job" && -n "$stack_dir" ]] \
        || die "Usage: setup.sh openrc-loop <converge|auto-update> <install-dir>"
    defaults=$(runtime_defaults_list) || exit $?
    case "$job" in
        converge)
            first=$(runtime_default_in "$defaults" CONVERGE_TIMER_BOOT_DELAY_MINUTES) || exit $?
            interval=$(runtime_default_in "$defaults" CONVERGE_TIMER_INTERVAL_MINUTES) || exit $?
            first=$(timespan_seconds "${first}min")
            interval=$(timespan_seconds "${interval}min")
            ;;
        auto-update)
            calendar=$(runtime_default_in "$defaults" AUTO_UPDATE_TIMER_CALENDAR) || exit $?
            [[ "$calendar" = daily ]] \
                || die "OpenRC runs AUTO_UPDATE_TIMER_CALENDAR=daily only, not '$calendar'."
            spread=$(runtime_default_in "$defaults" AUTO_UPDATE_TIMER_SPREAD) || exit $?
            spread=$(timespan_seconds "$spread")
            first=0
            interval=$(timespan_seconds 24h)
            ;;
        *) die "Unknown openrc-loop job '$job'; use converge or auto-update." ;;
    esac
    # What: TERM ends the loop after the running job
    # Why: a killed job could leave compose half applied
    # From: Issue #1683 | PR #1858
    OPENRC_LOOP_STOP=0
    trap 'OPENRC_LOOP_STOP=1' TERM
    openrc_loop_sleep "$first"
    while [[ "$OPENRC_LOOP_STOP" = 0 ]]; do
        # What: a random delay below spread, of two RANDOMs
        # Why: one RANDOM ends at 32767; spread may be more
        # From: Issue #1683 | PR #1858
        (( spread == 0 )) || openrc_loop_sleep "$(( (RANDOM * 32768 + RANDOM) % spread ))"
        [[ "$OPENRC_LOOP_STOP" = 0 ]] || break
        rc=0
        if [[ "$job" = converge ]]; then
            "$SCRIPT_DIR/setup.sh" converge-tick "$stack_dir" || rc=$?
        else
            "$SCRIPT_DIR/setup.sh" auto-update "$stack_dir" || rc=$?
        fi
        [[ "$rc" -eq 0 ]] || print_error "openrc-loop $job failed (exit $rc); next run in ${interval} s."
        [[ "$OPENRC_LOOP_STOP" = 0 ]] || break
        openrc_loop_sleep "$interval"
    done
    print_ok "openrc-loop $job stopped"
}
lancache_auto_update_should_proceed() {
    local auto_update_enabled="$1" channel="$2" current_tag="$3" deployed_tag="$4" fixed_tag="${5:-}"

    if [[ "$auto_update_enabled" != "1" ]]; then
        printf 'skip: AUTO_UPDATE_ENABLED is not 1\n'
        return 1
    fi
    if [[ -n "$fixed_tag" ]]; then
        printf 'skip: LANCACHE_IMAGE_TAG=%s is one fixed tag, not a moving channel; nothing to detect\n' "$fixed_tag"
        return 1
    fi
    if [[ "$current_tag" = "$deployed_tag" ]]; then
        printf 'skip: channel %s is already at %s\n' "$channel" "$current_tag"
        return 1
    fi
    printf 'proceed: channel %s moved %s -> %s\n' "$channel" "$deployed_tag" "$current_tag"
    return 0
}
cmd_auto_update() {
    local install_dir="${1:-$DEFAULT_INSTALL_DIR}"
    local env_file auto_update_enabled current_channel current_tag="" deployed_tag="" decision
    local fixed_tag kind

    install_dir=$(resolve_stack_dir_checked "$install_dir") || exit $?
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?

    # What: re-checks AUTO_UPDATE_ENABLED before acting
    # Why: a timer may stay enabled after .env is edited
    # From: Issue #1683 | PR #1858
    auto_update_enabled=$(env_or_sot_default AUTO_UPDATE_ENABLED "$env_file") || exit $?
    current_channel=$(resolve_lancache_image_channel "$env_file") || exit $?
    fixed_tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
    kind=$(lancache_tag_kind "$fixed_tag") || exit $?
    [[ "$kind" = fixed ]] || fixed_tag=""
    # What: pin fingerprints, only if enabled and not fixed
    # Why: digests move under one word; else no registry
    # From: Issue #1683 | PR #2020
    if [[ "$auto_update_enabled" = "1" && -z "$fixed_tag" ]]; then
        image_pin_fingerprints current_tag deployed_tag "$env_file"
    fi

    if decision=$(lancache_auto_update_should_proceed "$auto_update_enabled" "$current_channel" "$current_tag" "$deployed_tag" "$fixed_tag"); then
        print_step "Scheduled automatic update: ${decision#proceed: }"
        perform_stack_update_flow "$install_dir"
    else
        print_ok "${decision#skip: }"
        return 0
    fi
}
lancache_other_channels() {
    local channels release
    channels=$(lancache_release_rows channel) || exit $?
    release=$(lancache_release_rows release) || exit $?
    awk -v r="$release" '$0 != r' <<< "$channels"
}
lancache_testing_channel() {
    local others
    others=$(lancache_other_channels) || exit $?
    printf '%s\n' "${others%%$'\n'*}"
}
lancache_selectable_channels() {
    lancache_other_channels || exit $?
    lancache_release_rows release || exit $?
}
merge_retired_ui_settings() {
    local install_dir="$1" env_file="$2" mode="$3" volume name raw seen line key value count=0 rc=0
    if ! command_available docker; then
        print_skip "Reading the old Admin UI settings: docker is not available"
        return 0
    fi
    volume=$(compose_config_value "$install_dir" "$env_file" --volume ui-data) || exit $?
    # What: an absent ui-data volume has nothing to merge
    # Why: a missing volume is no error
    # From: Issue #1683 | PR #2017
    docker_volume_exists "$volume" || rc=$?
    [[ "$rc" -ne 1 ]] || return 0
    [[ "$rc" -eq 0 ]] || die "Cannot check the Docker volume $volume; the old Admin UI settings were not read."
    name=$(prod_env_default UI_SETTINGS_FILE_RETIRED) || exit $?
    name="${name##*/}"
    # What: the file and its copy from the last merge
    # Why: only lines the old ui changed since are new
    # From: Issue #1683 | PR #2017
    raw=$(volume_file "$volume" "$name") \
        || die "Failed to read the old Admin UI settings from Docker volume $volume (exit $?)."
    [[ -n "$raw" ]] || return 0
    seen=$(volume_file "$volume" "$name.merged") \
        || die "Failed to read the last merged Admin UI settings from Docker volume $volume (exit $?)."
    # What: install keeps its answers; update merges
    # Why: "Overwrite? y" means the wizard answers count
    # From: Issue #1683 | PR #2017
    if [[ "$mode" = merge ]]; then
        # What: every value is checked first, then written
        # Why: a stop on a later line must not half-merge
        # From: Issue #1683 | PR #2017
        local -a merge_keys=() merge_values=()
        local i
        while IFS= read -r line; do
            [[ "$line" == *=* ]] || continue
            list_has "$line" "$seen" && continue
            key="${line%%=*}"
            value="${line#*=}"
            # What: old ui key names and the raw PHC hash
            # Why: the .env holds UI_AUTH_* and bars "$"
            # From: Issue #1683 | PR #2017
            case "$key" in
                UI_USER) key=UI_AUTH_USER ;;
                UI_PASSWORD_HASH)
                    key=UI_AUTH_PASSWORD_HASH
                    if [[ "$value" == '$'* ]]; then
                        value=$(phc_env_form "$value") \
                            || die "Failed to encode the Admin UI password hash (exit $?)."
                    fi
                    ;;
            esac
            # What: names the key, not its value, and a fix
            # Why: the old ui file allowed what .env bars
            # From: Issue #1683 | PR #2017
            env_value_is_safe "$value" \
                || die "The Admin UI setting $key holds a character the .env cannot keep (${ENV_UNSAFE_CHARS_TEXT}). Change it in the Admin UI of the running version, then rerun setup.sh update."
            validate_env_value "$key" "$value"
            merge_keys+=("$key")
            merge_values+=("$value")
        done <<< "$raw"
        for i in "${!merge_keys[@]}"; do
            set_env_key "${merge_keys[i]}" "${merge_values[i]}" "$env_file"
            count=$((count + 1))
        done
        [[ "$count" -eq 0 ]] || print_ok "Merged $count Admin UI setting(s) from $name into $env_file"
    fi
    # What: the copy marks this state as merged
    # Why: the next run merges only later changes
    # From: Issue #1683 | PR #2017
    local dir
    dir=$(volume_dir "$volume") || exit $?
    cmp -s "$dir/$name" "$dir/$name.merged" || cp -p -- "$dir/$name" "$dir/$name.merged" \
        || die "Failed to mark the old Admin UI settings as merged in $volume (exit $?)."
}
reconcile_auto_update_timer_state() {
    local env_file="$1" desired unit="$AUTO_UPDATE_TIMER_UNIT"
    if ! host_unit_exists "$unit"; then
        print_skip "Syncing the auto-update timer: $(host_unit_name "$unit") is not installed"
        return 0
    fi
    desired=$(env_or_sot_default AUTO_UPDATE_ENABLED "$env_file") \
        || die "Cannot read AUTO_UPDATE_ENABLED from $env_file (exit $?)."
    if [[ "$desired" = "1" ]]; then
        host_unit_enabled "$unit" || host_unit_action "$unit" enable
        host_unit_active "$unit" || host_unit_action "$unit" start
    else
        if host_unit_enabled "$unit"; then host_unit_action "$unit" disable; fi
        if host_unit_active "$unit"; then host_unit_action "$unit" stop; fi
    fi
}
cmd_converge_tick() {
    local stack_dir="$1" rc=0
    ( cmd_converge_reconcile "$stack_dir" ) || rc=$?
    [[ "$rc" -eq 0 ]] || print_error "converge-reconcile failed (exit $rc); compose up runs anyway."
    cmd_compose "$stack_dir" up -d --remove-orphans
}
cmd_converge_reconcile() {
    local install_dir="${1:-$DEFAULT_INSTALL_DIR}" env_file

    install_dir=$(resolve_stack_dir "$install_dir") || exit $?
    # What: a tick before the first install does nothing
    # Why: no compose file or .env exists to converge
    # From: Issue #1683 | PR #1858
    if [[ ! -f "$install_dir/docker-compose.yml" ]]; then
        print_skip "Converge tick: $install_dir/docker-compose.yml does not exist yet"
        return 0
    fi
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    if [[ ! -f "$env_file" ]]; then
        print_skip "Converge tick: $env_file does not exist yet"
        return 0
    fi
    reconcile_auto_update_timer_state "$env_file"
}
cmd_debug() {
    local install_dir="${1:-$DEFAULT_INSTALL_DIR}"
    local env_file
    install_dir=$(resolve_stack_dir_checked "$install_dir") || exit $?

    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?
    local cache_dir
    cache_dir=$(get_env_var CACHE_DIR "$env_file") || exit $?

    print_step "Container status"
    stack_compose "$install_dir" "$env_file" ps || print_error "docker compose ps failed (exit $?)."

    local log_lines
    log_lines=$(prod_env_default SETUP_STATUS_LOG_LINES) || exit $?
    print_step "Logs (last $log_lines lines per service)"
    # What: logs of every service the compose files define
    # Why: a fixed list misses profile services
    # From: Issue #1683 | PR #1858
    local svc
    local -a services=()
    if stack_services_into services "$install_dir" "$env_file"; then
        for svc in "${services[@]}"; do
            [[ -n "$svc" ]] || continue
            printf '\n%s--- %s ---%s\n' "${BOLD}" "$svc" "${RESET}"
            stack_compose "$install_dir" "$env_file" logs --tail="$log_lines" "$svc" 2>&1 \
                || print_error "Logs of $svc failed (exit $?)."
        done
    else
        print_error "Cannot list the compose services of $install_dir (exit $?)."
    fi

    print_step "Cache usage"
    if [[ -n "$cache_dir" ]]; then
        if [[ -d "$cache_dir" ]]; then
            du -sh "$cache_dir" || print_error "Failed to measure $cache_dir (exit $?)."
        else
            print_warn "Directory not found: $cache_dir"
        fi
    fi

    print_step "Network (LAN IPs)"
    local addrs
    if addrs=$(host_ipv4_addresses lan); then
        awk '{ print "    " $1 "/" $2 " dev " $3 }' <<< "$addrs"
    else
        print_host_addresses_failed "$?"
    fi

    # What: the gate's functional probe, in a subshell
    # Why: debug shows the cause the update would stop on
    # From: Issue #1683 | PR #1858
    print_step "Health checks"
    _UPDATE_STACK_DIR="$install_dir" _UPDATE_ENV_FILE="$env_file"
    if ( verify_stack_functional_health ); then
        print_ok "The functional probe of the health gate passes"
    else
        print_warn "The functional probe of the health gate fails; see above."
    fi
}
managed_secret_env_keys() {
    local rows
    rows=$(lancache_sot_list managed_secrets runtime) || exit $?
    awk '{ print $1 }' <<< "$rows"
}
managed_secret_rows() {
    local owner="$1" key="${2:-}" rows
    rows=$(lancache_sot_list managed_secrets runtime) || exit $?
    awk -v o="$owner" -v k="$key" '$3 == o && (k == "" || $1 == k) { print $1, $2 }' <<< "$rows"
}
generate_managed_secret() {
    local key="$1" owner="$2" row
    row=$(managed_secret_rows "$owner" "$key") || exit $?
    [[ "$row" == "$key "?* && "$row" != *$'\n'* ]] \
        || die "SOT runtime.managed_secrets needs one $owner row for $key."
    generate_secret_value "$key" "${row#"$key "}"
}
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
logbundle_capture() {
    local secrets_file="$1" out="$2" text rc=0
    shift 2
    text=$("$@" 2>&1) || rc=$?
    [[ "$rc" -eq 0 ]] || text+=$'\n'"(exit $rc)"
    logbundle_redact_stream "$secrets_file" <<< "$text" > "$out" \
        || die "Failed to write $out (exit $?)."
}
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
logbundle_named_volume_listing() {
    local install_dir="$1" env_file="$2" base_name="$3" subpath="$4" out="$5"
    if ! command_available docker; then
        printf 'docker not available; skipped\n' > "$out"
        return 0
    fi
    local volume project prc=0
    project=$(compose_config_value "$install_dir" "$env_file" --project) || prc=$?
    [[ "$prc" -ne 0 ]] || volume=$(compose_project_volumes "$project" "$base_name") || prc=$?
    if [[ "$prc" -ne 0 ]]; then
        printf 'volume lookup failed (exit %s); see the setup.sh output\n' "$prc" > "$out"
        return 0
    fi
    if [[ -z "$volume" ]]; then
        printf 'no volume labeled %s in project %s (not created yet or unlabeled)\n' \
            "$base_name" "$project" > "$out"
        return 0
    fi
    if [[ "$volume" == *$'\n'* ]]; then
        printf 'several volumes labeled %s in project %s; none listed:\n%s\n' \
            "$base_name" "$project" "$volume" > "$out"
        return 0
    fi
    local dir
    if ! dir=$(volume_dir "$volume" 2>&1); then
        printf '%s\n' "$dir" > "$out"
        return 0
    fi
    if [[ -e "$dir/$subpath" ]]; then
        logbundle_host_path_listing "$dir/$subpath" "$out"
    else
        printf '(no snapshots yet)\n' > "$out"
    fi
}
logbundle_host_path_listing() {
    local dir="$1" out="$2"
    if [[ -d "$dir" ]]; then
        ls -laR "$dir" > "$out" 2>&1 || printf '(listing failed, exit %s)\n' "$?" >> "$out"
    else
        printf 'directory %s not found\n' "$dir" > "$out"
    fi
}
cmd_reset_to_last_known_good_config() {
    local service="" install_dir="$DEFAULT_INSTALL_DIR" snapshot_id="" zone="" assume_yes=0
    local -a positional=()
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --yes|-y) assume_yes=1; shift ;;
            *) positional+=("$1"); shift ;;
        esac
    done
    service="${positional[0]:-}"
    local -a rest=("${positional[@]:1}")
    # What: the next word is install-dir if it is a path
    # Why: install-dir is optional; zones and ids hold no /
    # From: Issue #1683 | PR #2017
    if [[ "${rest[0]:-}" == */* || ( -n "${rest[0]:-}" && -d "${rest[0]}" ) ]]; then
        install_dir="${rest[0]}"
        rest=("${rest[@]:1}")
    fi
    # What: normalizes install-dir to an absolute path
    # Why: a relative path would double env_file's path
    # From: Issue #1683 | PR #1858
    install_dir=$(resolve_stack_dir "$install_dir") || exit $?

    # What: then zone and snapshot (DNS) or snapshot (Kea)
    # Why: DNS snapshots are per zone; Kea has one file
    # From: Issue #1683 | PR #2017
    case "$service" in
        dns|pdns)
            zone="${rest[0]:-}"
            snapshot_id="${rest[1]:-}"
            ;;
        *)
            snapshot_id="${rest[0]:-}"
            ;;
    esac

    case "$service" in
        stack)
            reset_stack_to_last_known_good_config "$install_dir" "$snapshot_id" "$assume_yes"
            ;;
        kea|dhcp)
            reset_kea_to_last_known_good_config "$install_dir" "$snapshot_id" "$assume_yes"
            ;;
        dns|pdns)
            # What: dns and pdns name the PowerDNS zones
            # Why: users name the service either way
            # From: Issue #1683 | PR #1912
            reset_dns_to_last_known_good_config "dns" "$install_dir" "$zone" "$snapshot_id" "$assume_yes"
            ;;
        "")
            die "Usage: ./setup.sh reset-to-last-known-good-config <service> [install-dir] [snapshot-id]. Supported services: stack, kea, dns. Run './setup.sh reset-to-last-known-good-config --help' for details."
            ;;
        *)
            die "Unknown service '$service' for reset-to-last-known-good-config. Supported: stack, kea, dns. Run './setup.sh reset-to-last-known-good-config --help' for details."
            ;;
    esac
}
list_kea_snapshot_ids() {
    local snapshot_root="$1" entry id
    local -a ids=()
    for entry in "$snapshot_root"/*/; do
        [[ -e "$entry" ]] || continue
        id=$(basename "$entry")
        [[ "$id" =~ ^[0-9]+$ ]] || continue
        [[ -f "${entry}dhcp4.json" ]] || continue
        ids+=("$id")
    done
    [[ ${#ids[@]} -eq 0 ]] && return 0
    printf '%s\n' "${ids[@]}" | sort
}
http_post_json() {
    local -n _post_body_ref="$1" _post_code_ref="$2"
    local url="$3" body="$4" user="${5:-}" token="${6:-}" out
    # What: body on stdin, login via a -K config pipe
    # Why: argv caps one arg at 128 KiB and shows secrets
    # From: Issue #1304 | PR #1550
    out=$(printf '%s' "$body" | curl -sS -w '\n%{http_code}' \
        -H "Content-Type: application/json" --data-binary @- \
        -K <(curl_user_config "$user" "$token") "$url") || return 1
    _post_code_ref="${out##*$'\n'}"
    _post_body_ref="${out%$'\n'*}"
    [[ "$_post_code_ref" =~ ^[0-9]{3}$ ]] || return 2
    [[ "$_post_code_ref" == 2* ]] || return 3
}
curl_user_config() {
    [[ -n "$1" ]] || return 0
    printf 'user = "%s"\n' "$(printf '%s:%s' "$1" "$2" | sed 's/\\/\\\\/g; s/"/\\"/g')"
}
json_value() {
    local filter="$1" json="$2"
    shift 2
    jq -r "$@" "($filter) | if . == null then \"\" elif type == \"string\" then . else tojson end" <<< "$json"
}
compose_config_value() {
    local install_dir="$1" env_file="$2" filter cfg value cache_dir
    local -a args=()
    shift 2
    # What: modes: --project, --volume <key>, --cache, or jq
    # Why: callers ask a name, not compose's JSON layout
    # From: Issue #1683 | PR #1858
    case "$1" in
        --project) filter='.name | strings' ;;
        --volume) filter=".volumes[\$k].name | strings" args=(--arg k "$2") ;;
        --cache)
            cache_dir=$(prod_state_dir_for_key CACHE_DIR "$env_file") || exit $?
            # What: one cache volume, or only bind mounts
            # Why: v0.3 binds CACHE_DIR; mix or none = error
            # From: Issue #1683 | PR #1858
            filter="[.volumes[]? | select(.driver_opts.device == \$dir) | .name] as \$n
                | [.services[]?.volumes[]? | select(.type == \"bind\" and .source == \$dir)] as \$b
                | if (\$n | length) == 1 and (\$b | length) == 0 then \$n[0]
                  elif (\$n | length) == 0 and (\$b | length) > 0 then \"\"
                  else error(\"CACHE_DIR \\(\$dir): \\(\$n | length) volume(s), \\(\$b | length) bind mount(s)\") end"
            args=(--arg dir "$cache_dir") ;;
        *) filter="$1"; shift; args=("$@") ;;
    esac
    cfg=$(stack_compose "$install_dir" "$env_file" config --format json) \
        || die "Cannot render the compose config of $install_dir (exit $?)."
    value=$(json_value "$filter" "$cfg" "${args[@]}") \
        || die "Cannot read $1 from the compose config of $install_dir (exit $?)."
    [[ "$1" != --project && "$1" != --volume || -n "$value" ]] \
        || die "The compose config of $install_dir has no name for $1 ${2:-}."
    printf '%s\n' "$value"
}
kea_ctrl_send() {
    local kea_ctrl_url="$1" kea_ctrl_user="$2" kea_ctrl_token="$3" body="$4"
    local http_status response
    http_post_json response http_status "$kea_ctrl_url" "$body" \
        "$kea_ctrl_user" "$kea_ctrl_token" || case $? in
        1) die "Failed to connect to Kea's control API at ${kea_ctrl_url}. Is the dhcp container running?" ;;
        2) die "Unrecognized response from Kea's control API: ${response}" ;;
        *) die "Kea's control API rejected the request with HTTP ${http_status}. Response: ${response}" ;;
    esac
    printf '%s\n' "$response"
}
kea_ctrl_post() {
    local response
    response=$(kea_ctrl_send "$@") || exit $?
    kea_reply_check "$response"
    printf '%s\n' "$response"
}
kea_reply_check() {
    local response="$1" result_code result_text
    result_code=$(json_value 'if type == "array" then .[0] else . end | .result' "$response") \
        || die "Unrecognized response from Kea's control API: ${response}"
    result_text=$(json_value 'if type == "array" then .[0] else . end | .text' "$response") \
        || die "Unrecognized response from Kea's control API: ${response}"
    [[ "$result_code" =~ ^-?[0-9]+$ ]] || die "Unrecognized response from Kea's control API: ${response}"
    if [[ "$result_code" != "0" ]]; then
        die "Kea's control API rejected the command (result=${result_code}): ${result_text:-<no message>}"
    fi
}
kea_dhcp4_command() {
    local body="{\"command\":\"$4\",\"service\":[\"dhcp4\"]"
    [[ $# -lt 5 ]] || body+=",\"arguments\":$5"
    kea_ctrl_post "$1" "$2" "$3" "${body}}"
}
kea_snapshot_host_dir() {
    local install_dir="$1" env_file="$2" kea_dir="$3" snapshot_dir target ui_svc
    snapshot_dir=$(prod_env_default KEA_CONFIG_SNAPSHOT_DIR) || exit $?
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    target=$(compose_config_value "$install_dir" "$env_file" \
        "[.services[\$svc].volumes[]? | select(.source == \$src) | .target] | first" \
        --arg src "$kea_dir" --arg svc "$ui_svc") || exit $?
    [[ -n "$target" ]] || die "The ui service of $install_dir does not mount $kea_dir."
    case "$snapshot_dir" in
        "$target"/*) printf '%s/%s\n' "$kea_dir" "${snapshot_dir#"$target"/}" ;;
        *) die "KEA_CONFIG_SNAPSHOT_DIR ($snapshot_dir) is not under the Kea data mount $target." ;;
    esac
}
reset_kea_to_last_known_good_config() {
    local install_dir="$1" snapshot_id="$2" assume_yes="${3:-0}"
    local env_file state_dir kea_dir snapshot_root
    local kea_ctrl_host kea_ctrl_user kea_ctrl_token kea_ctrl_url kea_ctrl_port loopback_ip any_ip
    local -a snapshot_ids=()
    local sid config_json

    env_file=$(require_stack_env_file "$install_dir") || exit $?
    install_missing_tools curl jq

    kea_ctrl_token=$(get_env_var KEA_CTRL_TOKEN "$env_file") || exit $?
    [[ -n "$kea_ctrl_token" ]] \
        || die "KEA_CTRL_TOKEN is empty or missing in $env_file -- cannot authenticate to Kea's control API."

    # What: the address and port Kea's agent really uses
    # Why: .env may change both; else the SOT default holds
    # From: Issue #1683 | PR #1858
    kea_ctrl_host=$(env_or_sot_default KEA_CTRL_ADDRESS "$env_file") || exit $?
    kea_ctrl_port=$(env_or_sot_default KEA_CTRL_PORT "$env_file") || exit $?
    uint_in_range "$kea_ctrl_port" 1 65535 || die "KEA_CTRL_PORT is not a port number: $kea_ctrl_port"
    loopback_ip=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
    any_ip=$(prod_env_default ANY_BIND_IP) || exit $?
    # What: an any-address agent is called on loopback
    # Why: dhcp uses host networking; 0.0.0.0 is no target
    # From: Issue #1683 | PR #1858
    [[ "$kea_ctrl_host" != "$any_ip" ]] || kea_ctrl_host="$loopback_ip"
    kea_ctrl_user=$(prod_env_default KEA_CTRL_USER) || exit $?
    kea_ctrl_url="http://${kea_ctrl_host}:${kea_ctrl_port}/"

    state_dir=$(install_state_root "$install_dir" "$env_file") \
        || die "Cannot resolve the state root of $install_dir (exit $?)."
    kea_dir=$(prod_state_dir_for_key KEA_DATA_DIR "$env_file" "$state_dir") \
        || die "Cannot resolve KEA_DATA_DIR of $install_dir (exit $?)."
    snapshot_root=$(kea_snapshot_host_dir "$install_dir" "$env_file" "$kea_dir") || exit $?
    [[ -d "$snapshot_root" ]] \
        || die "No known-good Kea config snapshots found at $snapshot_root."

    sid=$(list_kea_snapshot_ids "$snapshot_root") || die "Cannot list the snapshots under $snapshot_root (exit $?)."
    [[ -z "$sid" ]] || mapfile -t snapshot_ids <<< "$sid"
    [[ ${#snapshot_ids[@]} -gt 0 ]] \
        || die "No valid known-good Kea config snapshots found under $snapshot_root."

    print_step "Known-good Kea config snapshots (oldest first)"
    for sid in "${snapshot_ids[@]}"; do
        # What: forces base-10 for the snapshot id
        # Why: zero-padded ids would parse as octal
        # From: Issue #1683 | PR #1858
        print_snapshot_line "$sid" "$(( 10#$sid / 1000000000 ))"
    done

    # What: without an id the newest snapshot is taken
    # Why: the warning names it before anything is restored
    # From: Issue #1683 | PR #2017
    if [[ -z "$snapshot_id" ]]; then
        snapshot_id="${snapshot_ids[${#snapshot_ids[@]}-1]}"
        warn_newest_snapshot "$snapshot_id"
    fi
    [[ -f "$snapshot_root/$snapshot_id/dhcp4.json" ]] \
        || die "Snapshot '$snapshot_id' not found under $snapshot_root."
    confirm_snapshot_rollback "Kea" "$snapshot_id" "$assume_yes"

    config_json=$(cat "$snapshot_root/$snapshot_id/dhcp4.json")

    print_step "Validating snapshot $snapshot_id (config-test)"
    kea_dhcp4_command "$kea_ctrl_url" "$kea_ctrl_user" "$kea_ctrl_token" config-test "$config_json"
    print_ok "Snapshot validated."

    print_step "Applying snapshot $snapshot_id (config-set)"
    kea_dhcp4_command "$kea_ctrl_url" "$kea_ctrl_user" "$kea_ctrl_token" config-set "$config_json"
    print_ok "Snapshot applied to the running Kea server."

    print_step "Persisting snapshot $snapshot_id (config-write)"
    kea_dhcp4_command "$kea_ctrl_url" "$kea_ctrl_user" "$kea_ctrl_token" config-write
    print_ok "Snapshot persisted to kea-dhcp4.conf."

    print_ok "Kea rolled back to known-good snapshot $snapshot_id (validated, applied, and persisted)."
    print_warn "This CLI fallback records no new known-good snapshot of the restored state; the next change of the DHCP settings in the Admin UI records one."
}
canonical_dns_zone() {
    printf '%s.\n' "$(dns_name_normalized "$1")"
}
print_snapshot_line() {
    local id="$1" seconds="$2" when rc=0
    when=$(date -u -d "@${seconds}" '+%Y-%m-%d %H:%M:%S' 2>&1) || rc=$?
    [[ "$rc" -eq 0 ]] || when+=" (exit $rc)"
    printf '  %s  (%s UTC)\n' "$id" "$when"
}
warn_newest_snapshot() {
    print_warn "No snapshot id given; defaulting to the newest: $1"
}
confirm_snapshot_rollback() {
    local target="$1" snapshot_id="$2" assume_yes="$3"
    [[ "$assume_yes" != "1" ]] || return 0
    confirm "Roll ${target} back to snapshot ${snapshot_id} now? This applies immediately." "N" \
        || die "Cancelled."
}
list_dns_zones_with_snapshots() {
    json_value '.zones | to_entries[] | select(.value | length > 0) | .key' "$1"
}
dns_zone_snapshot_entries() {
    json_value ".zones[\$zone][]? | \"\(.id) \(.created_unix)\"" "$1" --arg zone "$2"
}
reset_stack_to_last_known_good_config() {
    local install_dir="$1" snapshot_id="$2" assume_yes="${3:-0}"
    local env_file body entry_list resp entry eid found=0 idx n
    local -a entries=()

    env_file=$(require_stack_env_file "$install_dir") || exit $?
    install_missing_tools jq

    body=$(ui_container_exec "$install_dir" "$env_file" lancache-ng system snapshot list)
    entry_list=$(json_value '.answer.snapshots[] | "\(.id) \(.created_unix)"' "$body") \
        || die "Unrecognized snapshot list from the ui: $body"
    [[ -z "$entry_list" ]] || mapfile -t entries <<< "$entry_list"
    [[ ${#entries[@]} -gt 0 ]] || die "No saved stack state found."

    print_step "Saved stack states (oldest first)"
    n=${#entries[@]}
    for (( idx = n - 1; idx >= 0; idx-- )); do
        print_snapshot_line "${entries[$idx]%% *}" "${entries[$idx]#* }"
    done

    if [[ -z "$snapshot_id" ]]; then
        snapshot_id="${entries[0]%% *}"
        warn_newest_snapshot "$snapshot_id"
    fi
    for entry in "${entries[@]}"; do
        eid="${entry%% *}"
        [[ "$eid" = "$snapshot_id" ]] && { found=1; break; }
    done
    [[ "$found" -eq 1 ]] || die "Stack state '$snapshot_id' not found."

    confirm_snapshot_rollback "the whole stack" "$snapshot_id" "$assume_yes"

    print_step "Restoring stack state $snapshot_id (settings, Kea, zones)"
    resp=$(ui_container_exec "$install_dir" "$env_file" \
        lancache-ng system snapshot restore "$snapshot_id")
    json_value '.answer.report[]?' "$resp" | sed 's/^/  /'
    [[ "$(json_value .answer.ok "$resp")" == "true" ]] \
        || die "Stack state $snapshot_id restored only in part; run it again: $resp"
    print_ok "Stack rolled back to saved state $snapshot_id."
}
reset_dns_to_last_known_good_config() {
    local container="$1" install_dir="$2" zone="$3" snapshot_id="$4" assume_yes="${5:-0}"
    local env_file snapshots_body zone_canon resp zone_list entry_list
    local -a zone_names=()
    local -a entries=()
    local idx n entry eid ecreated found zn

    env_file=$(require_stack_env_file "$install_dir") || exit $?
    install_missing_tools jq

    snapshots_body=$(ui_container_exec "$install_dir" "$env_file" lancache-ui zone-snapshots)

    if [[ -z "$zone" ]]; then
        zone_list=$(list_dns_zones_with_snapshots "$snapshots_body") \
            || die "Unrecognized snapshot list from $container: $snapshots_body"
        zone_names=()
        [[ -z "$zone_list" ]] || mapfile -t zone_names <<< "$zone_list"
        print_step "Zones with known-good snapshots on $container"
        if [[ ${#zone_names[@]} -eq 0 ]]; then
            print_warn "No zone currently has any known-good snapshot on $container."
        else
            for zn in "${zone_names[@]}"; do
                printf '  %s\n' "$zn"
            done
        fi
        die "A zone is required for the dns/pdns target (PowerDNS tracks snapshots per zone, unlike Kea's single config file). Usage: ./setup.sh reset-to-last-known-good-config dns [install-dir] <zone> [snapshot-id] [--yes]"
    fi

    zone_canon=$(canonical_dns_zone "$zone")

    entry_list=$(dns_zone_snapshot_entries "$snapshots_body" "$zone_canon") \
        || die "Unrecognized snapshot list from $container: $snapshots_body"
    entries=()
    [[ -z "$entry_list" ]] || mapfile -t entries <<< "$entry_list"
    [[ ${#entries[@]} -gt 0 ]] \
        || die "No known-good snapshots found for zone $zone_canon on $container."

    print_step "Known-good $zone_canon zone snapshots on $container (oldest first)"
    n=${#entries[@]}
    for (( idx = n - 1; idx >= 0; idx-- )); do
        eid="${entries[$idx]%% *}"
        ecreated="${entries[$idx]#* }"
        print_snapshot_line "$eid" "$ecreated"
    done

    # What: without an id the newest snapshot is taken
    # Why: the warning names it before anything is restored
    # From: Issue #1683 | PR #2017
    if [[ -z "$snapshot_id" ]]; then
        snapshot_id="${entries[0]%% *}"
        warn_newest_snapshot "$snapshot_id"
    fi

    found=0
    for entry in "${entries[@]}"; do
        eid="${entry%% *}"
        [[ "$eid" = "$snapshot_id" ]] && { found=1; break; }
    done
    [[ "$found" -eq 1 ]] \
        || die "Snapshot '$snapshot_id' not found for zone $zone_canon on $container."

    confirm_snapshot_rollback "$container's zone $zone_canon" "$snapshot_id" "$assume_yes"

    print_step "Applying snapshot $snapshot_id for zone $zone_canon (PowerDNS API restore)"
    resp=$(ui_container_exec "$install_dir" "$env_file" lancache-ui zone-rollback "$zone_canon" "$snapshot_id")
    [[ -n "$(json_value .restored "$resp")" ]] \
        || die "Unrecognized rollback answer: $resp"

    print_ok "Zone $zone_canon on $container rolled back to known-good snapshot $snapshot_id."
    print_ok "PowerDNS sends NOTIFY; secondaries pull the zone by AXFR."
}
env_keys_snapshot() {
    local env_file="$1" key raw
    shift
    for key in "$@"; do
        if env_raw_assignments "$key" "$env_file" exists only; then
            raw=$(env_raw_assignments "$key" "$env_file" last only) || exit $?
            printf '%s=%s\n' "$key" "$raw"
        else
            printf '%s\n' "$key"
        fi
    done
}
_env_keys_restore_locked() {
    local env_file="$1" line
    while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        if [[ "$line" == *=* ]]; then
            set_env_assignment "${line%%=*}" "${line#*=}" "$env_file"
        else
            remove_env_key "$line" "$env_file"
        fi
    done <<< "$2"
}
rollback_env_keys() {
    local install_dir="$1" env_file="$2" what="$3" snapshot="$4" rc=0
    with_env_lock "$env_file" _env_keys_restore_locked "$env_file" "$snapshot" || rc=$?
    if [[ "$rc" -ne 0 ]]; then
        print_error "Failed to write the previous $what back into $env_file (exit $rc)."
        return 1
    fi
    # What: "back" only for a healthy stack
    # Why: a roll-back that did not come up is a failure
    # From: Issue #1683 | PR #2017
    stack_up "$install_dir" "$env_file" -d --wait-healthy || rc=$?
    case "$rc" in
        0) ;;
        3) print_error "Failed to restart the stack with the previous $what."; return 1 ;;
        *) print_error "The stack with the previous $what did not become healthy."; return 1 ;;
    esac
    print_warn "Back to the previous $what"
}
apply_env_change_gated() {
    local -n _change_snapshot_ref="$1"
    local install_dir="$2" env_file="$3" what="$4" hint="$5" pair rc=0
    local -a keys=()
    shift 5
    for pair in "$@"; do
        keys+=("${pair%%=*}")
    done
    # What: no converge run while the change is applied
    # Why: both recreate the same containers and collide
    # From: Issue #1683 | PR #2017
    pause_convergence_until_exit
    install_health_gate_tools
    print_step "Capturing health baseline"
    capture_stack_health_baseline "$install_dir" "$env_file"
    _change_snapshot_ref=$(env_keys_snapshot "$env_file" "${keys[@]}") \
        || die "Cannot read $env_file (exit $?); nothing was changed."
    print_step "Saving configuration"
    for pair in "$@"; do
        set_env_key "${pair%%=*}" "${pair#*=}" "$env_file"
    done
    print_ok "Updated: $env_file (${keys[*]})"
    apply_stack_update_ordered "$install_dir" rollback_env_keys "$install_dir" "$env_file" "$what" \
        "$_change_snapshot_ref" || rc=$?
    case "$rc" in
        0) ;;
        1) die_with_recovery_help "The new $what failed the health gate; the stack is back to the previous $what.${hint:+ $hint}" "$install_dir" ;;
        *) die_with_recovery_help "The new $what failed the health gate, and going back to the previous $what failed too. Manual recovery required." "$install_dir" ;;
    esac
}
cmd_reset_sign_in() {
    local install_dir="$DEFAULT_INSTALL_DIR" assume_yes=0 env_file ui_svc key
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --yes|-y) assume_yes=1 ;;
            *) install_dir="$1" ;;
        esac
        shift
    done
    install_dir=$(resolve_stack_dir "$install_dir") || exit $?
    require_root "reset-sign-in [install-dir]"
    env_file=$(require_stack_env_file "$install_dir") || exit $?
    # What: stops when .env.local sets a sign-in key
    # Why: its value wins, and setup.sh never writes it
    # From: Issue #1683 | PR #2020
    for key in UI_AUTH_PASSWORD_HASH ALLOW_INSECURE_UI; do
        ! env_raw_assignments "$key" "$env_file.local" exists only \
            || die "$env_file.local sets $key, which wins over $env_file. Remove that line, then run reset-sign-in again; nothing was changed."
    done
    # What: nothing changes without an explicit yes
    # Why: a curious run must not open the Admin UI
    # From: Issue #1683 | PR #1985
    if [[ "$assume_yes" != "1" ]]; then
        print_warn "This removes the Admin UI password. Until you set a new one, anyone in the LAN can open the Admin UI."
        confirm "Turn the Admin UI sign-in off now?" "N" || die "Cancelled; nothing was changed."
    fi
    # What: no converge run while the ui is recreated
    # Why: both recreate the ui and collide on its name
    # From: Issue #1683 | PR #2017
    pause_convergence_until_exit
    # What: hash out, open UI allowed, in the one .env
    # Why: no hash and no opt-out stop the ui (fail closed)
    # From: Issue #1683 | PR #2017
    set_env_key UI_AUTH_PASSWORD_HASH "" "$env_file"
    set_env_key ALLOW_INSECURE_UI true "$env_file"
    # What: a restart; the ui reads the .env only at start
    # Why: the compose config is unchanged, up -d keeps it
    # From: Issue #1683 | PR #2017
    ui_svc=$(prod_env_default UI_SERVICE) || exit $?
    stack_compose "$install_dir" "$env_file" restart "$ui_svc" >/dev/null \
        || die "The ui container did not restart (exit $?); sign-in turns off on its next start."
    print_ok "Admin UI sign-in is off. Set a new user name and password under General, Sign-in."
}
cmd_update_ip() {
    local install_dir="${1:-$DEFAULT_INSTALL_DIR}"

    print_title_box "Reconfigure IPs"

    require_root "update-ip [install-dir]"
    install_dir=$(resolve_stack_dir_checked "$install_dir") || exit $?
    assert_prebuilt_image_platform_supported

    print_step "Reading current configuration"

    # What: only the runtime .env holds IPs; compose derives
    # Why: dns gets its IPs from IP_HTTP and IP_HTTPS
    # From: Issue #1683 | PR #1858
    local deploy_env
    deploy_env=$(require_stack_env_file "$install_dir") || exit $?

    local current_ip_http current_ip_https
    local new_ip_http new_ip_https
    current_ip_http=$(get_env_var IP_HTTP "$deploy_env") || exit $?
    current_ip_https=$(get_env_var IP_HTTPS "$deploy_env") || exit $?

    # What: defaults for UI_BIND_IP and DHCP DNS follow IP_*
    # Why: only install-time default values may be rewritten
    # From: Issue #1683 | PR #1858
    local current_ui_bind_ip current_dhcp_mode
    local current_dhcp_dns_primary current_dhcp_dns_secondary
    current_ui_bind_ip=$(get_env_var UI_BIND_IP "$deploy_env") || exit $?
    current_dhcp_mode=$(get_env_var DHCP_MODE "$deploy_env") || exit $?
    current_dhcp_dns_primary=$(get_env_var DHCP_DNS_PRIMARY "$deploy_env") || exit $?
    current_dhcp_dns_secondary=$(get_env_var DHCP_DNS_SECONDARY "$deploy_env") || exit $?

    printf '\n  %sCurrent configuration:%s\n' "${BOLD}" "${RESET}"
    printf "    HTTP IP:     %s\n" "$current_ip_http"
    printf "    HTTPS IP:    %s\n" "$current_ip_https"
    printf "\n"

    print_step "Prompt for new IPs"

    ask_checked new_ip_http "New HTTP mode IP" "$current_ip_http" is_valid_ipv4 "Invalid IPv4 address"

    # What: the HTTPS IP only while HTTPS mode is on
    # Why: HTTPS is optional; HTTP mode keeps it empty
    # From: Issue #1683 | PR #1858
    local https_on
    https_on=$(get_env_var HTTPS_ENABLED "$deploy_env") || exit $?
    new_ip_https=""
    if [[ "$https_on" = 1 ]]; then
        printf "\n"
        ask_checked new_ip_https "New HTTPS mode IP" "$current_ip_https" is_valid_ipv4 "Invalid IPv4 address"
        require_separate_lan_ips "$new_ip_http" "$new_ip_https"
    fi
    # What: port 53 free on each new IP; the old ones kept
    # Why: dns binds 53 there; a busy one fails at start
    # From: Issue #1683 | PR #2017
    local dns_port
    dns_port=$(prod_env_default DNS_PORT) || exit $?
    choose_bind_ip new_ip_http "$dns_port" "$current_ip_http" \
        || die "Port ${dns_port} is busy on ${new_ip_http} (see above); nothing was changed."
    if [[ "$https_on" = 1 ]]; then
        choose_bind_ip new_ip_https "$dns_port" "$current_ip_https" \
            || die "Port ${dns_port} is busy on ${new_ip_https} (see above); nothing was changed."
        require_separate_lan_ips "$new_ip_http" "$new_ip_https"
    fi

    printf "\n"
    printf '  %sNew configuration:%s\n' "${BOLD}" "${RESET}"
    printf "    HTTP IP:     %s\n" "$new_ip_http"
    printf "    HTTPS IP:    %s\n" "$new_ip_https"
    printf "\n"

    confirm "Apply changes?" "N" || { printf "\n  Cancelled.\n\n"; exit 0; }

    # What: a new IP not on this host is offered for add
    # Why: compose binds it; a missing one fails the start
    # From: Issue #1683 | PR #2017
    ensure_host_ipv4 "$new_ip_http" "$current_ip_http"
    [[ "$https_on" != 1 ]] || ensure_host_ipv4 "$new_ip_https" "$current_ip_http"

    local snapshot
    local -a changes=("IP_HTTP=$new_ip_http" "IP_HTTPS=$new_ip_https")
    # What: rewrites UI_BIND_IP while it equals old IP
    # Why: an empty or explicit value stays untouched
    # From: Issue #666 | PR #745
    if [[ -n "$current_ui_bind_ip" && "$current_ui_bind_ip" = "$current_ip_http" ]]; then
        changes+=("UI_BIND_IP=$new_ip_http")
    fi
    # What: rewrites DHCP DNS while it equals old IP
    # Why: dnsmasq-proxy reads these; Kea derives its own
    # From: Issue #1683 | PR #1858
    if [[ "$current_dhcp_mode" = "dnsmasq-proxy" ]]; then
        if [[ -n "$current_dhcp_dns_primary" && "$current_dhcp_dns_primary" = "$current_ip_http" ]]; then
            changes+=("DHCP_DNS_PRIMARY=$new_ip_http")
        fi
        if [[ -n "$current_dhcp_dns_secondary" && "$current_dhcp_dns_secondary" = "$current_ip_https" ]]; then
            changes+=("DHCP_DNS_SECONDARY=$new_ip_https")
        fi
    fi
    apply_env_change_gated snapshot "$install_dir" "$deploy_env" IPs \
        "Check that the new IPs are assigned to this host." "${changes[@]}"

    print_result_banner "$GREEN" "Reconfiguration complete!"
    printf "  Done. Update your clients to use the new DNS IP.\n\n"
}
dns_upstream_is_live() {
    local install_dir="$1" env_file="$2" servers="$3" cid rc conf dns_svc
    local wait poll
    local -a wanted=()
    # What: the recursor file the ui renders
    # Why: the wait below reads it; /run holds no copy
    # From: Issue #1918
    conf=$(prod_env_default RECURSOR_CONF_FILE) || exit $?
    wait=$(prod_env_default SETUP_HEALTH_WAIT_SERVICES_SECONDS) || exit $?
    poll=$(prod_env_default SETUP_HEALTH_POLL_SECONDS) || exit $?
    list_items_into wanted "$servers"
    dns_svc=$(prod_env_default DNS_SERVICE) || exit $?
    cid=$(stack_compose "$install_dir" "$env_file" ps -q "$dns_svc") \
        || die "Failed to look up the dns container of $install_dir (exit $?)."
    if [[ -z "$cid" ]]; then
        print_error "No dns container is running in $install_dir."
        return 1
    fi
    # What: poll; the ui renders the file after the change.
    # Why: the file lands a moment after the .env write.
    # From: Issue #1918
    poll_until "$wait" "$poll" _dns_upstream_conf_round && return 0
    print_error "The recursor config in the dns container does not match the setting after ${wait}s (last read exit ${rc})."
    return 1
}
_dns_upstream_conf_round() {
    local ok=1 server
    rc=0
    docker exec "$cid" grep -q -e 'forward_zones_recurse:' "$conf" || rc=$?
    case "$rc" in
        0) (( ${#wanted[@]} > 0 )) || ok=0 ;;
        1) (( ${#wanted[@]} == 0 )) || ok=0 ;;
        *) ok=0 ;;
    esac
    for server in "${wanted[@]}"; do
        docker exec "$cid" grep -q -F -e "\"${server}\"" "$conf" || ok=0
    done
    (( ok == 1 ))
}
cmd_configure_upstream_dns() {
    local install_dir="${1:-$DEFAULT_INSTALL_DIR}"

    print_title_box "External DNS server"

    require_root "configure-upstream-dns [install-dir]"
    install_dir=$(resolve_stack_dir_checked "$install_dir") || exit $?

    print_step "Reading current configuration"

    local env_file ip_http ip_https lan extra_lan apply_rc=0 snapshot
    local old_servers old_zones old_unsigned old_reverse dhcp_mode
    env_file=$(require_stack_env_file "$install_dir") || exit $?
    old_servers=$(get_env_var DNS_UPSTREAM_SERVERS "$env_file") || exit $?
    old_zones=$(get_env_var DNS_UPSTREAM_ZONES "$env_file") || exit $?
    old_unsigned=$(get_env_var DNS_UPSTREAM_UNSIGNED_ZONES "$env_file") || exit $?
    old_reverse=$(env_or_sot_default DNS_LOCAL_REVERSE_ZONES "$env_file") || exit $?
    dhcp_mode=$(env_or_sot_default DHCP_MODE "$env_file") || exit $?
    ip_http=$(get_env_var IP_HTTP "$env_file") || exit $?
    ip_https=$(get_env_var IP_HTTPS "$env_file") || exit $?
    lan=$(env_or_sot_default DHCP_DOMAIN "$env_file") || exit $?
    # What: extra LAN domains join the local zone list
    # Why: none of them may be forwarded upstream
    # From: Issue #1683
    extra_lan=$(get_env_var DNS_EXTRA_LAN_DOMAINS "$env_file") || exit $?
    lan="${lan}${extra_lan:+ ${extra_lan//,/ }}"

    printf '\n  %sCurrent configuration:%s\n' "${BOLD}" "${RESET}"
    printf "    DNS servers:        %s\n" "${old_servers:-none (LanCache-NG resolves names itself)}"
    printf "    Forwarded domains:  %s\n" "${old_zones:-all}"
    printf "    No DNSSEC:          %s\n" "${old_unsigned:-none}"
    printf "    Local PTR zones:    %s\n\n" "$([[ "$old_reverse" = 1 ]] && echo on || echo off)"

    print_step "Prompt for the new setting"

    prompt_dns_upstream "$old_servers" "$old_zones" "$old_unsigned" "${ip_http},${ip_https}" "$lan"
    prompt_dns_local_reverse_zones "$old_reverse" "$dhcp_mode"
    if [[ "$DNS_UPSTREAM_SERVERS" = "$old_servers" && "$DNS_UPSTREAM_ZONES" = "$old_zones" \
        && "$DNS_UPSTREAM_UNSIGNED_ZONES" = "$old_unsigned" \
        && "$DNS_LOCAL_REVERSE_ZONES" = "$old_reverse" ]]; then
        print_ok "No change. Nothing was written and no container was restarted."
        exit 0
    fi

    printf '\n  %sNew configuration:%s\n' "${BOLD}" "${RESET}"
    printf "    DNS servers:        %s\n" "${DNS_UPSTREAM_SERVERS:-none (LanCache-NG resolves names itself)}"
    printf "    Forwarded domains:  %s\n" "${DNS_UPSTREAM_ZONES:-all}"
    printf "    No DNSSEC:          %s\n" "${DNS_UPSTREAM_UNSIGNED_ZONES:-none}"
    printf "    Local PTR zones:    %s\n\n" "$([[ "$DNS_LOCAL_REVERSE_ZONES" = 1 ]] && echo on || echo off)"

    confirm "Apply changes?" "N" || { printf "\n  Cancelled.\n\n"; exit 0; }
    apply_env_change_gated snapshot "$install_dir" "$env_file" "external DNS setting" "" \
        "DNS_UPSTREAM_SERVERS=$DNS_UPSTREAM_SERVERS" "DNS_UPSTREAM_ZONES=$DNS_UPSTREAM_ZONES" \
        "DNS_UPSTREAM_UNSIGNED_ZONES=$DNS_UPSTREAM_UNSIGNED_ZONES" \
        "DNS_LOCAL_REVERSE_ZONES=$DNS_LOCAL_REVERSE_ZONES"
    check_dns_upstream_or_restore "$install_dir" "$env_file" "$snapshot" || apply_rc=$?
    case "$apply_rc" in
        0) print_ok "External DNS setting applied and active in the dns container" ;;
        1) die "The new external DNS setting did not work after the start; the previous setting is active again." ;;
        *) die_with_recovery_help "The new external DNS setting did not work, and restoring the previous one failed. Manual recovery required." "$install_dir" ;;
    esac
}
check_dns_upstream_or_restore() {
    local install_dir="$1" env_file="$2" snapshot="$3"
    local -a new_entries
    # What: the dns container took the setting, then answers
    # Why: a dead resolver must not stay active
    # From: Issue #1683
    list_items_into new_entries "$DNS_UPSTREAM_SERVERS"
    if dns_upstream_is_live "$install_dir" "$env_file" "$DNS_UPSTREAM_SERVERS" \
        && { (( ${#new_entries[@]} == 0 )) || dns_upstream_answers "${new_entries[@]}"; }; then
        return 0
    fi
    rollback_env_keys "$install_dir" "$env_file" "external DNS setting" "$snapshot" || return 2
    return 1
}
lancache_repo_file_text() {
    local path="$1" local_file="$SCRIPT_DIR/$1" ref raw
    if [[ -f "$local_file" ]]; then
        cat -- "$local_file" || die "Failed to read $local_file (exit $?)."
        return 0
    fi
    ref=$(resolve_setup_bootstrap_ref) || exit $?
    raw="https://raw.githubusercontent.com/${LANCACHE_REPO_URL#https://github.com/}/${ref:-HEAD}/${path}"
    curl -fsSL "$raw" || die "Failed to download ${path} from $raw (exit $?)."
}
die_if_any_empty() {
    local message="$1" pair
    local -a missing=()
    shift
    for pair in "$@"; do
        [[ -n "${pair#*=}" ]] || missing+=("${pair%%=*}")
    done
    [[ ${#missing[@]} -eq 0 ]] || die "${message}: ${missing[*]}"
}
secondary_name_max() {
    prod_env_default DNS_SECONDARY_NAME_MAX
}
secondary_name_rule() {
    local max
    max=$(secondary_name_max) || exit $?
    printf 'letters, digits and inner dashes, at most %s characters\n' "$max"
}
is_http_url() {
    [[ "$1" =~ ^https?://[^[:space:]]+$ ]]
}
is_nonempty_value() {
    [[ -n "$1" ]]
}
is_secondary_name() {
    local max
    max=$(secondary_name_max) || exit $?
    [[ "$1" != *.* && "${#1}" -le "$max" ]] && is_valid_dns_name "$1"
}
same_secondary() {
    [[ -n "$1" && -n "$2" ]] || return 1
    install_dir_is secondary "$1" && install_dir_is secondary "$2" || return 1
    [[ "$(secondary_name_of "$1")" = "$(secondary_name_of "$2")" ]]
}
assert_secondary_host_free() {
    local own sub dir channels info cname rows owner unit_dir
    local -a subs=("" current)
    # What: the physical path of the secondary dir, by cd
    # Why: BusyBox lacks realpath -m before the requirements
    # From: Issue #1683 | PR #2017
    if [[ -d "$1" ]]; then
        own=$(cd -- "$1" && pwd -P) || die "Cannot resolve the directory $1 (exit $?)."
    else
        own="$(pwd -P)/$1"
    fi
    # What: settings of an install below the state root
    # Why: a stopped primary has no container to find
    # From: Issue #1683 | PR #2017
    channels=$(lancache_release_rows channel) || exit $?
    mapfile -t -O 2 subs <<< "$channels"
    for sub in "${subs[@]}"; do
        dir="${DEFAULT_INSTALL_DIR}${sub:+/$sub}/${PROD_STACK_REL}"
        # What: the own secondary is no other install
        # Why: rotate and update run where it already lives
        # From: Issue #1683 | PR #2020
        [[ -z "$1" || ! "$dir" -ef "$1" ]] || continue
        same_secondary "$dir" "$1" && continue
        [[ ! -f "$dir/.env" && ! -f "$dir/.env.local" ]] \
            || die "This host holds a LanCache-NG install (settings in ${dir}). A secondary needs its own host; nothing was changed."
    done
    [[ ! -f "$DEFAULT_INSTALL_DIR/docker-compose.yml" || "$DEFAULT_INSTALL_DIR" -ef "$own" ]] \
        || die "This host holds a LanCache-NG install (${DEFAULT_INSTALL_DIR}/docker-compose.yml). A secondary needs its own host; nothing was changed."
    # What: the stack unit of an install in any directory
    # Why: an in-place install keeps no settings in the root
    # From: Issue #1683 | PR #2017
    unit_dir=$(stack_unit_install_dir) || exit $?
    ! host_unit_exists "$STACK_UNIT" || same_secondary "$unit_dir" "$1" \
        || die "This host holds a LanCache-NG install (host service $(host_unit_name "$STACK_UNIT")). A secondary needs its own host; nothing was changed."
    # What: the container check needs a Docker that answers
    # Why: before the requirements Docker may be absent
    # From: Issue #1683 | PR #2017
    if ! command_available docker || ! info=$(docker info 2>&1); then
        print_skip "Container check: Docker does not answer yet${info:+ (${info##*$'\n'})}; it runs again after the requirements"
        return 0
    fi
    cname=$(prod_env_default CONTAINER_NAME_DNS) || exit $?
    rows=$(container_compose_dirs "name=^/${cname}\$") || exit $?
    [[ -n "$rows" ]] || return 0
    owner=${rows#*|}
    same_secondary "$owner" "$1" && return 0
    # What: --rotate may find its own container
    # Why: same compose dir = this secondary, not another
    # From: Issue #1683
    [[ "$owner" = "$own" ]] && return 0
    die "This host already runs a lancache system: container ${cname} (compose dir: ${owner:-unknown}). Install the secondary on another host, or remove that container first."
}
secondary_register_post() {
    local -n _kit_out="$1"
    local primary="$2" token="$3" name="$4" address="$5" preview="$6" request route code
    # What: jq builds the body; the token comes on stdin
    # Why: escapes stay valid JSON; no secret in any argv
    # From: Issue #1683 | PR #1858
    request=$(printf '%s' "$token" | jq -Rsc --arg name "$name" --arg address "$address" \
        --argjson preview "$preview" '{token: ., name: $name, address: $address, preview: $preview}') \
        || die "Failed to build the registration request (exit $?)."
    route=$(prod_env_default UI_ROUTE_SECONDARY_REGISTER) || exit $?
    http_post_json _kit_out code "${primary}${route}" "$request" || case $? in
        1) die "Failed to connect to primary server at ${primary}. Check the URL, network connectivity, and that the primary service is running." ;;
        2) die "Unrecognized response from primary server at ${primary}." ;;
        *) die "Primary server rejected the registration request with HTTP ${code}. Verify the registration token, secondary name, and primary server logs." ;;
    esac
    [[ -n "$_kit_out" ]] || die "Empty response from primary server at ${primary}."
}
own_secondary_dir() {
    local name="$1" sub dir channels rows
    local -a subs=("" current) found=()
    # What: this script's own checkout is a place too
    # Why: an install from its own branch stays in it
    # From: Issue #1683 | PR #2020
    local -a dirs=("${PROD_COMPOSE%/*}")
    channels=$(lancache_release_rows channel) || exit $?
    mapfile -t -O 2 subs <<< "$channels"
    for sub in "${subs[@]}"; do
        dirs+=("${DEFAULT_INSTALL_DIR}${sub:+/$sub}/${PROD_STACK_REL}")
    done
    for dir in "${dirs[@]}"; do
        install_dir_is secondary "$dir" || continue
        [[ "$(secondary_name_of "$dir")" = "$name" ]] && found+=("$dir")
    done
    # What: the old layout: ./<name> with its own compose
    # Why: setup.sh secondary wrote it before the prod file
    # From: Issue #1683 | PR #2020
    for dir in "$name" .; do
        [[ -f "$dir/docker-compose.yml" ]] || continue
        install_dir_is secondary "$dir" || continue
        dir=$(cd -- "$dir" && pwd -P) || die "Cannot resolve the directory $dir (exit $?)."
        [[ "$(get_env_var DNS_SECONDARY_NAME "$dir/.env")" = "$name" || "${dir##*/}" = "$name" ]] && found+=("$dir")
    done
    [[ "${#found[@]}" -gt 0 ]] || return 0
    # What: of several, the one whose container runs
    # Why: an aborted move leaves settings in both dirs
    # From: Issue #1683 | PR #2020
    if [[ "${#found[@]}" -gt 1 ]] && command_available docker && docker info >/dev/null 2>&1; then
        for dir in "${found[@]}"; do
            rows=$(container_compose_dirs "label=com.docker.compose.project.working_dir=$dir" status=running) || exit $?
            [[ -n "$rows" ]] || continue
            printf '%s\n' "$dir"
            return 0
        done
    fi
    printf '%s\n' "${found[0]}"
}
cmd_secondary() {
    local primary="" token="" name="" ip_http="" stored_ip_http="" listen_ip="" ip_https="" listen_ip_https="" rotate=0
    local response cmd ddns_tsig_key tag_input
    local pdns_api_key tsig_name
    local response_image_registry response_image_prefix response_image_channel response_image_tag
    local existing_env_file lancache_image_registry lancache_image_prefix lancache_image_channel lancache_image_tag
    local explicit_lancache_image_tag
    local secondary_env_file bad_response dns_https_host_port found install_dir move_from="" unit_dir
    local response_tag_kind dns_port primary_channel primary_tag_hint

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --primary)
                require_value "$1" "${2:-}"
                primary="$2"
                shift 2
                ;;
            --token)
                require_value "$1" "${2:-}"
                token="$2"
                shift 2
                ;;
            --name)
                require_value "$1" "${2:-}"
                name="$2"
                shift 2
                ;;
            --listen-ip)
                require_value "$1" "${2:-}"
                listen_ip="$2"
                shift 2
                ;;
            --listen-ip-https)
                require_value "$1" "${2:-}"
                listen_ip_https="$2"
                shift 2
                ;;
            --rotate)
                rotate=1
                shift
                ;;
            -h|--help)
                print_command_help secondary
                exit 0
                ;;
            *)
                print_command_help secondary >&2
                die "Unknown argument: $1"
                ;;
        esac
    done

    require_root "secondary"

    # What: the name first; inside a secondary it is the dir
    # Why: the name selects the stored .env of --rotate
    # From: Issue #1683
    local tty=0 stored_listen="" stored_listen_https="" stored_channel="" loopback
    local primary_arg="$primary" stored_primary=""
    terminal_available && tty=1
    if [[ "$tty" = 1 && -z "$name" ]]; then
        local name_default=""
        [[ "$rotate" -eq 1 ]] && install_dir_is secondary . && name_default=$(secondary_name_of "$(pwd -P)")
        ask_checked name "Name of this secondary (a-z, 0-9, -)" "$name_default" is_secondary_name "Not a valid name ($(secondary_name_rule))"
    fi
    die_if_any_empty "Required argument(s) missing (see ./setup.sh secondary --help)" "--name=$name"
    is_secondary_name "$name" \
        || die "--name allows $(secondary_name_rule)"

    # What: this host's own secondary of that name, if any
    # Why: before any question; a failed run blocks nothing
    # From: Issue #1683 | PR #2020
    found=$(own_secondary_dir "$name") || exit $?
    if [[ "$rotate" -eq 1 ]]; then
        [[ -n "$found" ]] \
            || die "No existing secondary '${name}' on this host. Run without --rotate to install it, or run --rotate from the parent of an old '${name}' directory."
    elif [[ -n "$found" ]]; then
        die "Secondary '${name}' already exists in ${found}; rerun with --rotate to update it. Nothing was changed."
    fi
    # What: host check, requirements, then the check again
    # Why: no install, no Docker restart on a host in use
    # From: Issue #1683 | PR #2017
    assert_secondary_host_free "$found"
    ensure_stack_requirements_installed
    assert_secondary_host_free "$found"
    # What: git for the channel clone, as on the primary
    # Why: the secondary runs from its channel's checkout
    # From: Issue #1683
    install_missing_tools git
    # What: the .env of the secondary dir; empty if none
    # Why: one file answers the wizard and keeps its values
    # From: Issue #1683 | PR #2017
    existing_env_file="${found:+$found/.env}"
    # What: an existing secondary's .env answers the wizard
    # Why: --rotate asks again only for the token
    # From: Issue #1683
    if [[ -n "$existing_env_file" ]]; then
        stored_primary=$(get_env_var PRIMARY_URL "$existing_env_file") \
            || die "Cannot read PRIMARY_URL from $existing_env_file (exit $?)."
        stored_listen=$(get_env_var LISTEN_IP "$existing_env_file") \
            || die "Cannot read LISTEN_IP from $existing_env_file (exit $?)."
        stored_listen_https=$(get_env_var LISTEN_IP_HTTPS "$existing_env_file") \
            || die "Cannot read LISTEN_IP_HTTPS from $existing_env_file (exit $?)."
        stored_ip_http=$(get_env_var IP_HTTP "$existing_env_file") \
            || die "Cannot read IP_HTTP from $existing_env_file (exit $?)."
        stored_channel=$(get_env_var LANCACHE_IMAGE_CHANNEL "$existing_env_file") \
            || die "Cannot read LANCACHE_IMAGE_CHANNEL from $existing_env_file (exit $?)."
        loopback=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
        [[ "$stored_listen_https" != "$loopback" ]] || stored_listen_https=""
    fi
    # What: release channel: default without a stored one
    # Why: a new secondary most likely follows a release
    # From: Issue #1683
    local release_channel channel_default
    release_channel=$(lancache_release_rows release) || exit $?
    # What: ask each missing value; check it at once
    # Why: an empty or bad answer is asked again, not later
    # From: Issue #1683 | PR #1980
    if [[ "$tty" = 1 ]]; then
        local listen_default="$stored_listen"
        [[ -n "$primary_arg" ]] || ask_checked primary "Primary Admin-UI URL (${PRIMARY_URL_EXAMPLE})" "$stored_primary" is_http_url "Not an http(s) URL"
        [[ -n "$token" ]] || ask_checked token "Registration token (Admin-UI: DNS, Secondary DNS)" "" is_nonempty_value "The token is required"
        # What: the primary's channel, chosen as there
        # Why: the secondary clones and runs that channel
        # From: Issue #1683
        if [[ -z "${LANCACHE_IMAGE_CHANNEL:-}" ]]; then
            channel_default="$release_channel"
            if [[ -n "$stored_channel" ]]; then
                stored_channel=$(lancache_stack_pointer_channel_for "$stored_channel") || exit $?
                ! list_has "$stored_channel" "$(lancache_selectable_channels)" \
                    || channel_default="$stored_channel"
            fi
            printf '\n  %sChannel%s: choose the channel the primary runs.\n' "${BOLD}" "${RESET}"
            choose_lancache_channel "$channel_default" secondary
        fi
        if [[ -z "$listen_ip" ]]; then
            if [[ -z "$listen_default" ]]; then
                listen_default=$(detect_lan_ip) \
                    || print_warn "No LAN IP detected (exit $?); enter the DNS IP of this secondary."
            fi
            printf '\n  %sDNS IP of this secondary%s: clients enter it as their DNS server.\n\n' "${BOLD}" "${RESET}"
            ask_checked listen_ip "DNS IP of this secondary" "$listen_default" is_valid_ipv4 "Invalid IPv4 address"
        fi
    elif [[ -z "$primary" ]]; then
        primary="$stored_primary"
    fi
    # What: no terminal: env, stored, else release channel
    # Why: the clone needs one channel before any change
    # From: Issue #1683
    [[ -n "${LANCACHE_IMAGE_CHANNEL:-}" ]] || LANCACHE_IMAGE_CHANNEL="${stored_channel:-$release_channel}"
    validate_lancache_image_channel "$LANCACHE_IMAGE_CHANNEL"
    die_if_any_empty "Required argument(s) missing (see ./setup.sh secondary --help)" \
        "--primary=$primary" "--token=$token"

    is_http_url "$primary" \
        || die "--primary must be an http(s) URL: ${PRIMARY_URL_EXAMPLE}"
    # What: the channel's code runs from here, as on install
    # Why: compose, SOT and this script come from one ref
    # From: Issue #1683 | PR #2017
    local -a again=(secondary --primary "$primary" --token "$token" --name "$name")
    [[ -z "$listen_ip" ]] || again+=(--listen-ip "$listen_ip")
    [[ -z "$listen_ip_https" ]] || again+=(--listen-ip-https "$listen_ip_https")
    [[ "$rotate" -ne 1 ]] || again+=(--rotate)
    install_repo_follow_channel "$LANCACHE_IMAGE_CHANNEL" "${again[@]}"
    SCRIPT_DIR="$CHANNEL_CODE_DIR"
    load_script_dir_sot
    # What: the secondary runs from deploy/prod of the clone
    # Why: one compose file; the stored role picks dns only
    # From: Issue #1683 | PR #2020
    install_dir="${PROD_COMPOSE%/*}"
    secondary_env_file="$install_dir/.env"
    [[ -z "$found" || "$found" -ef "$install_dir" ]] || move_from="$found"
    local host_addrs=""
    if [[ -n "$listen_ip" ]]; then
        is_valid_ipv4 "$listen_ip" \
            || die "--listen-ip must be a valid IPv4 address"
    else
        listen_ip=$(detect_lan_ip) \
            || die "Could not auto-detect a secondary bind IP. Re-run with --listen-ip <ip>."
    fi
    dns_port=$(prod_env_default DNS_PORT) || exit $?
    # What: --rotate keeps its stored bind IPs unchecked
    # Why: its own running container holds them
    # From: Issue #1683
    local keep_listen="" keep_listen_https=""
    if [[ "$rotate" -eq 1 ]]; then
        keep_listen="$stored_listen"
        keep_listen_https="$stored_listen_https"
    fi
    choose_bind_ip listen_ip "$dns_port" "$keep_listen" 1 \
        || die "No usable secondary bind IP on port ${dns_port} (exit $?; see above). Re-run with --listen-ip <ip> after freeing the port."
    print_ok "Secondary DNS bind IP: ${listen_ip}"
    # What: the kit, read before any question about HTTPS
    # Why: the primary knows its HTTPS IP; nothing changes
    # From: Issue #1683 | PR #2020
    local kit
    secondary_register_post kit "$primary" "$token" "$name" "" true
    ip_https=$(json_value .primary_https "$kit") || die "Unrecognized response from primary server at ${primary}."
    if [[ -z "$ip_https" ]]; then
        [[ -z "$listen_ip_https" ]] \
            || die "--listen-ip-https needs HTTPS on the primary, and the primary has none."
    elif [[ -n "$listen_ip_https" ]]; then
        is_valid_ipv4 "$listen_ip_https" \
            || die "--listen-ip-https must be a valid IPv4 address"
        secondary_https_bind listen_ip_https "$listen_ip" "$keep_listen_https"
    elif [[ "$tty" = 1 ]]; then
        # What: https asked with the other questions
        # Why: no change before all answers are known
        # From: Issue #1683
        local https_default="Y" https_listen_default
        [[ -z "$existing_env_file" || -n "$stored_listen_https" ]] || https_default="N"
        if confirm "The primary serves HTTPS on ${ip_https}. Enable HTTPS secondary support?" "$https_default"; then
            https_listen_default="${stored_listen_https:-$(next_ipv4 "$listen_ip")}"
            printf '\n  %sSecond DNS IP of this secondary%s: HTTPS clients enter it as their DNS server;\n' "${BOLD}" "${RESET}"
            printf '  it must differ from %s.\n\n' "$listen_ip"
            ask_checked listen_ip_https "Second DNS IP of this secondary (HTTPS clients)" "$https_listen_default" is_valid_ipv4 "Invalid IPv4 address"
            secondary_https_bind listen_ip_https "$listen_ip" "$keep_listen_https"
        fi
    fi
    # What: no second DNS IP means no HTTPS here
    # Why: HTTPS stays optional; IP_HTTPS only with its bind
    # From: Issue #1683 | PR #2020
    [[ -n "$listen_ip_https" ]] || ip_https=""
    # What: missing bind IPs are added after all answers
    # Why: no change before all answers; asks as the primary
    # From: Issue #1683
    local host_ref=""
    if [[ "$tty" = 1 ]]; then
        host_ref=$(detect_lan_ip) || print_warn "No LAN IP detected (exit $?); cannot offer to add a bind IP."
        if [[ -n "$host_ref" ]]; then
            ensure_host_ipv4 "$listen_ip" "$host_ref"
            [[ -z "$listen_ip_https" ]] || ensure_host_ipv4 "$listen_ip_https" "$host_ref"
        fi
    fi
    assert_prebuilt_image_platform_supported

    bad_response="Unrecognized response from primary server at ${primary}."
    # What: image values come from the preview answer
    # Why: wrong images must stop before registering
    # From: Issue #1683 | PR #2020
    response_image_registry=$(json_value .image_registry "$kit") || die "$bad_response"
    response_image_prefix=$(json_value .image_prefix "$kit") || die "$bad_response"
    response_image_channel=$(json_value .image_channel "$kit") || die "$bad_response"
    response_image_tag=$(json_value .image_tag "$kit") || die "$bad_response"
    lancache_image_registry=$(shell_or_env_value LANCACHE_IMAGE_REGISTRY "$existing_env_file") || exit $?
    lancache_image_registry=$(LANCACHE_IMAGE_REGISTRY="${lancache_image_registry:-$response_image_registry}" \
        resolve_lancache_image_registry) || die "Cannot resolve the image registry (exit $?)."

    lancache_image_prefix=$(shell_or_env_value LANCACHE_IMAGE_PREFIX "$existing_env_file") || exit $?
    lancache_image_prefix=$(LANCACHE_IMAGE_PREFIX="${lancache_image_prefix:-$response_image_prefix}" \
        resolve_lancache_image_prefix) || die "Cannot resolve the image prefix (exit $?)."

    # What: the chosen channel, checked against the primary
    # Why: the primary names its channel after the clone
    # From: Issue #1683 | PR #2017
    lancache_image_channel=$(lancache_stack_pointer_channel_for "$LANCACHE_IMAGE_CHANNEL") || exit $?
    primary_channel=$(lancache_channel_of "$response_image_channel" "$response_image_tag") || exit $?
    if [[ -n "$primary_channel" ]]; then
        primary_channel=$(lancache_stack_pointer_channel_for "$primary_channel") || exit $?
        primary_tag_hint=""
        response_tag_kind=$(lancache_tag_kind "$response_image_tag") || exit $?
        [[ "$response_tag_kind" != fixed ]] || primary_tag_hint=" LANCACHE_IMAGE_TAG=${response_image_tag}"
        [[ "$primary_channel" = "$lancache_image_channel" ]] \
            || die "The primary runs the ${primary_channel} channel, this secondary chose ${lancache_image_channel}; nothing was registered. Rerun: LANCACHE_IMAGE_CHANNEL=${primary_channel}${primary_tag_hint} ./setup.sh secondary ..."
    fi

    # What: a set tag wins, else the primary's fixed tag
    # Why: the secondary runs the images of its primary
    # From: Issue #1683 | PR #2020
    explicit_lancache_image_tag="${LANCACHE_IMAGE_TAG:-}"
    tag_input="$explicit_lancache_image_tag"
    response_tag_kind=$(lancache_tag_kind "$response_image_tag") || exit $?
    if [[ -z "$tag_input" && "$response_tag_kind" = fixed ]]; then
        tag_input="$response_image_tag"
    fi
    # What: every image pin, by the owner the install uses
    # Why: one resolver; the inputs come from the primary
    # From: Issue #1683 | PR #2020
    local secondary_refs="" pin_var resolved_tag=""
    LANCACHE_IMAGE_REGISTRY="$lancache_image_registry" \
        LANCACHE_IMAGE_PREFIX="$lancache_image_prefix" \
        LANCACHE_IMAGE_CHANNEL="$lancache_image_channel" \
        LANCACHE_IMAGE_TAG="$tag_input" \
        lancache_expected_image_pins resolved_tag secondary_refs ""
    lancache_image_tag="$resolved_tag"
    [[ -n "$lancache_image_tag" ]] || die "No image tag resolved for the ${lancache_image_channel} channel; nothing was written."
    while read -r pin_var _; do
        [[ $'\n'"$secondary_refs" == *$'\n'"${pin_var}="?* ]] \
            || die "${lancache_image_tag} resolved no ${pin_var} pin for the secondary."
    done < <(lancache_image_ref_vars)

    # What: verifies tag platform before secondary writes
    # Why: a platform failure must stop before registering
    # From: Issue #1683 | PR #2020
    assert_resolved_image_tag_platform_supported "$lancache_image_registry" "$lancache_image_prefix" "$lancache_image_tag"

    print_step "Registering secondary"

    secondary_register_post response "$primary" "$token" "$name" "$listen_ip" false

    # What: the HTTPS IP must match the one read before
    # Why: the answers were given for that HTTPS state
    # From: Issue #1683 | PR #2020
    local kit_https
    kit_https=$(json_value .primary_https "$response") || die "$bad_response"
    [[ -z "$listen_ip_https" || "$kit_https" = "$ip_https" ]] \
        || die "The primary's HTTPS IP changed during setup (${ip_https} -> ${kit_https:-none}); run setup.sh secondary again."
    pdns_api_key=$(json_value .pdns_api_key "$response") || die "$bad_response"
    tsig_name=$(json_value .tsig_name "$response") || die "$bad_response"
    # What: zones the secondary pulls from the primary
    # Why: without a zone list no AXFR runs
    # From: Issue #1683
    local secondary_zones
    secondary_zones=$(json_value '.zones | join(" ")' "$response") || die "$bad_response"
    validate_env_value DNS_SECONDARY_ZONES "$secondary_zones"
    ddns_tsig_key=$(json_value .tsig_secret "$response") || die "$bad_response"
    ip_http=$(json_value .primary "$response") || die "$bad_response"
    # What: the secondary takes the primary's PTR switch
    # Why: both must serve the same private reverse zones
    # From: Issue #1918 | PR #1858
    local local_reverse
    local_reverse=$(json_value .dns_local_reverse_zones "$response") || die "$bad_response"
    validate_env_value DNS_LOCAL_REVERSE_ZONES "$local_reverse"

    die_if_any_empty "Invalid response from primary server; missing field(s)" \
        "pdns_api_key=$pdns_api_key" "tsig_name=$tsig_name" \
        "secondary_zones=$secondary_zones" \
        "ddns_tsig_key=$ddns_tsig_key" "primary=$ip_http"

    # What: IP_HTTP is the primary's own IP_HTTP, not asked
    # Why: zones, logs, API and cache use one address
    # From: Issue #1683 | PR #2020
    is_valid_ipv4 "$ip_http" \
        || die "The primary sent no valid address (${ip_http}); check IP_HTTP on the primary."
    if [[ -n "$stored_ip_http" && "$stored_ip_http" != "$ip_http" ]]; then
        print_warn "IP_HTTP of this secondary changes from ${stored_ip_http} to the primary's address ${ip_http}."
    fi
    if host_addrs=$(host_ipv4_addresses); then
        if list_has "$ip_http" "$(cut -d" " -f1 <<< "$host_addrs")"; then
            print_warn "Cache IP ${ip_http} is an address of this host; it must be the proxy IP of the primary."
        fi
    else
        print_host_addresses_failed "$?" warn
    fi
    validate_env_value PRIMARY_URL "$primary"

    # What: the upstream DNS keys survive --rotate
    # Why: rotate rewrites .env; the operator value stays
    # From: Issue #1918 | PR #1858
    local upstream_key upstream_value upstream_rows=""
    if [[ -n "$existing_env_file" ]]; then
        for upstream_key in DNS_UPSTREAM_SERVERS DNS_UPSTREAM_ZONES DNS_UPSTREAM_UNSIGNED_ZONES; do
            upstream_value=$(get_env_var "$upstream_key" "$existing_env_file") || exit $?
            validate_env_value "$upstream_key" "$upstream_value"
            upstream_rows+="${upstream_key}=${upstream_value}"$'\n'
        done
    fi

    # What: own snmp community; kept on --rotate
    # Why: the secondary render needs an SNMP community
    # From: Issue #1683
    local snmp_community
    snmp_community=$(get_or_generate_secret SNMP_COMMUNITY "$existing_env_file" stack) || exit $?

    # What: own compose profiles survive --rotate
    # Why: rotate rewrites .env; the role is set anew below
    # From: Issue #1683 | PR #2017
    local own_profiles=""
    if [[ -n "$existing_env_file" ]]; then
        own_profiles=$(get_env_var COMPOSE_PROFILES "$existing_env_file") || exit $?
    fi

    # What: https bind: given IP on DNS port, else loopback
    # Why: compose derives nothing; the SOT owns both values
    # From: Issue #1683 | PR #1912
    dns_https_host_port=""
    if [[ -n "$listen_ip_https" ]]; then
        dns_https_host_port=$(prod_env_default DNS_PORT) || exit $?
    else
        listen_ip_https=$(prod_env_default LOOPBACK_BIND_IP) || exit $?
    fi

    # What: the .env of the secondary, checked, then locked
    # Why: one writer at a time; a bad value writes nothing
    # From: Issue #1683 | PR #2020
    local role_secondary env_text
    role_secondary=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY) || exit $?
    validate_env_value LISTEN_IP "$listen_ip"
    validate_env_value IP_HTTP "$ip_http"
    env_text="PRIMARY_URL=${primary}
DNS_SECONDARY_NAME=${name}
DNS_REPLICATION_ROLE=${role_secondary}
IP_HTTP=${ip_http}
LISTEN_IP=${listen_ip}
IP_HTTPS=${ip_https}
LISTEN_IP_HTTPS=${listen_ip_https}
DNS_HTTPS_HOST_PORT=${dns_https_host_port}
PDNS_API_KEY=${pdns_api_key}
SNMP_COMMUNITY=${snmp_community}
DDNS_TSIG_KEY=${ddns_tsig_key}
DDNS_TSIG_NAME=${tsig_name}
DNS_SECONDARY_ZONES=${secondary_zones}
DNS_LOCAL_REVERSE_ZONES=${local_reverse}
${upstream_rows}LANCACHE_IMAGE_REGISTRY=${lancache_image_registry}
LANCACHE_IMAGE_PREFIX=${lancache_image_prefix}
LANCACHE_IMAGE_CHANNEL=${lancache_image_channel}
LANCACHE_IMAGE_TAG=${lancache_image_tag}"
    with_env_lock "$secondary_env_file" write_file_atomically "$secondary_env_file" <<< "$env_text" \
        || die "Failed to write $secondary_env_file (exit $?)."
    write_lancache_image_refs "$secondary_env_file" "$secondary_refs"
    set_compose_profiles "$install_dir" "$secondary_env_file" "$own_profiles"
    print_ok ".env written: $secondary_env_file"

    print_step "Pulling images"
    stack_compose "$install_dir" "$secondary_env_file" pull \
        || die "Failed to pull the images (exit $?); nothing was started or stopped."
    # What: the old secondary stops; files and volume stay
    # Why: one dns container name; rollback starts it again
    # From: Issue #1683 | PR #2020
    if [[ -n "$move_from" ]]; then
        print_step "Stopping the old secondary in ${move_from}"
        old_secondary_act stop "$move_from" \
            || secondary_start_failed "$move_from" "$install_dir" "the old one did not stop (exit $?)"
    fi
    print_step "Starting secondary DNS container"
    stack_up "$install_dir" "$secondary_env_file" -d \
        || secondary_start_failed "$move_from" "$install_dir" "start failed (exit $?)"
    if started_stack_health_gate "$install_dir" "$secondary_env_file"; then
        print_ok "Secondary DNS '${name}' is running from ${install_dir}. Configure this host's IP as DNS on your clients."
        # What: old containers go; files and volumes stay
        # Why: the new one took over their name and job
        # From: Issue #1683 | PR #2020
        [[ -z "$move_from" ]] || old_secondary_act rm "$move_from" \
            || print_warn "Could not remove the old containers of ${move_from} (exit $?); remove them by hand."
        # What: the same host services as a primary
        # Why: start at boot and drift repair for every role
        # From: Issue #1683 | PR #2020
        print_step "Installing host services"
        unit_dir="$install_dir"
        if [[ "$CHANNEL_CODE_IN_PLACE" = 0 ]]; then
            unit_dir="$(channel_active_link)/$PROD_STACK_REL" || exit $?
        fi
        write_lancache_host_services "$unit_dir"
        if [[ "$HOST_SERVICES_AVAILABLE" = 1 ]]; then
            enable_stack_units
            start_stack_units
        fi
    elif [[ -n "$move_from" ]]; then
        secondary_start_failed "$move_from" "$install_dir" "not healthy"
    else
        print_warn "Secondary DNS '${name}' started, but not all containers are healthy."
    fi
}
old_secondary_act() {
    local action="$1" dir="$2" cname rows id info policy
    # What: a prod dir shares the compose project
    # Why: compose replaces its container by itself
    # From: Issue #1683 | PR #2020
    if [[ "$dir" = */"$PROD_STACK_REL" ]]; then
        [[ "$action" = start ]] || return 0
        bash "${dir%/"$PROD_STACK_REL"}/setup.sh" compose "$dir" up -d
        return
    fi
    if [[ "$action" = rm ]]; then
        remove_containers_of_dir "$dir"
        return
    fi
    cname=$(prod_env_default CONTAINER_NAME_DNS) || return $?
    rows=$(container_compose_dirs "label=com.docker.compose.project.working_dir=$dir") || return $?
    while IFS='|' read -r id _; do
        [[ -n "$id" ]] || continue
        info=$(docker inspect --format '{{.HostConfig.RestartPolicy.Name}} {{.Name}}' "$id") || return $?
        policy="${info%% *}"
        case "$action" in
            stop)
                docker stop "$id" >/dev/null || return $?
                # What: the dns container becomes <name>-old
                # Why: the new one needs the fixed name
                # From: Issue #1683 | PR #2020
                [[ "$info" != *" /$cname" ]] || docker rename "$id" "${cname}-old" || return $?
                ;;
            start)
                [[ "$info" != *" /${cname}-old" ]] || docker rename "$id" "$cname" || return $?
                # What: those that always run start again
                # Why: one-shots have no policy; reruns too
                # From: Issue #1683 | PR #2020
                case "$policy" in
                    always|unless-stopped) docker start "$id" >/dev/null || return $? ;;
                esac
                ;;
        esac
    done <<< "$rows"
}
secondary_start_failed() {
    local old="$1" new="$2" why="$3"
    [[ -n "$old" ]] || die "The secondary in ${new}: ${why}. Review the Docker logs."
    stack_compose "$new" "$new/.env" down || print_warn "Could not stop the new secondary in ${new} (exit $?)."
    old_secondary_act start "$old" \
        || die "The new secondary: ${why}; the old one in ${old} did not start again either (exit $?). Start it by hand: docker start $(prod_env_default CONTAINER_NAME_DNS)."
    die "The new secondary: ${why}. The old one in ${old} runs again; nothing else was changed."
}
load_script_dir_sot() {
    LANCACHE_SOT_TEXT=$(lancache_repo_file_text "$LANCACHE_SOT") || exit $?
    RUNTIME_DEFAULTS_ROWS=""
    RUNTIME_DEFAULTS_ROWS=$(runtime_defaults_list) || exit $?
    PROD_COMPOSE_REL=$(lancache_sot_value compose_file runtime) || exit $?
    PROD_STACK_REL="${PROD_COMPOSE_REL%/*}"
    PROD_COMPOSE="$SCRIPT_DIR/$PROD_COMPOSE_REL"
}
render_initial_env() {
    cat <<EOF
# What: LAN IP for HTTP; HTTP cached, HTTPS passed on
# Why: HTTP mode needs no CA certificate
# From: Issue #1683 | PR #1858
IP_HTTP=${IP_HTTP}

# What: second LAN IP for the HTTPS DNS and proxy
# Why: only with HTTPS mode; empty in HTTP mode
# From: Issue #1683 | PR #1858
IP_HTTPS=${IP_HTTPS}

# What: root of all persistent state
# Why: cache, DNS, DHCP and NTP data live below it
# From: Issue #1683 | PR #1858
LANCACHE_STATE_DIR=${LANCACHE_STATE_DIR}

HTTPS_ENABLED=${HTTPS_ENABLED}

CACHE_DIR=${CACHE_DIR}
CACHE_MEM_MB=${CACHE_MEM_MB}

# What: cache size in GiB, a whole number
# Why: nginx max_size and the Admin UI read it
# From: Issue #1683 | PR #1858
CACHE_MAX_GB=${cache_gb}

# What: image source; a channel pins each image digest
# Why: pulls go by digest or by an immutable tag
# From: Issue #1683 | PR #1858
LANCACHE_IMAGE_REGISTRY=${LANCACHE_IMAGE_REGISTRY}
LANCACHE_IMAGE_PREFIX=${LANCACHE_IMAGE_PREFIX}
LANCACHE_IMAGE_CHANNEL=${LANCACHE_IMAGE_CHANNEL}
LANCACHE_IMAGE_TAG=${LANCACHE_IMAGE_TAG}

KEA_DATA_DIR=${KEA_DATA_DIR}
DHCP_MODE=${DHCP_MODE}
DHCP_SUBNET=${DHCP_SUBNET}
DHCP_GATEWAY=${DHCP_GATEWAY}
DHCP_RANGE_START=${DHCP_RANGE_START}
DHCP_RANGE_END=${DHCP_RANGE_END}
DHCP_SUBNET_START=${DHCP_SUBNET_START}
DHCP_DNS_PRIMARY=${DHCP_DNS_PRIMARY}
DHCP_DNS_SECONDARY=${DHCP_DNS_SECONDARY}
UPSTREAM_DHCP_IP=${UPSTREAM_DHCP_IP}
# What: relay local address (giaddr); see docs/README.md
# Why: only DHCP_MODE=dnsmasq-relay uses it
# From: Issue #1683 | PR #1858
DHCP_RELAY_LOCAL_ADDR=${DHCP_RELAY_LOCAL_ADDR}

# What: optional dnsmasq proxy options; empty by default
# Why: only PXE clients get them via ProxyDHCP
# From: Issue #1683 | PR #1858
DHCP_PROXY_INTERFACE=${DHCP_PROXY_INTERFACE}
DHCP_PROXY_ROUTER=${DHCP_PROXY_ROUTER}
DHCP_NTP_SERVERS=${DHCP_NTP_SERVERS}
DHCP_PROXY_DOMAIN=${DHCP_PROXY_DOMAIN}
DHCP_PROXY_BOOT_FILENAME=${DHCP_PROXY_BOOT_FILENAME}
DHCP_PROXY_BOOT_SERVER=${DHCP_PROXY_BOOT_SERVER}
DHCP_PROXY_CUSTOM_OPTIONS=${DHCP_PROXY_CUSTOM_OPTIONS}
# What: PXE boot-pointer fields; empty means no PXE
# Why: dnsmasq-proxy points PXE clients only when set
# From: Issue #705
DHCP_PROXY_PXE_BOOT_SERVER=${DHCP_PROXY_PXE_BOOT_SERVER}
DHCP_PROXY_PXE_BOOT_FILENAME_BIOS=${DHCP_PROXY_PXE_BOOT_FILENAME_BIOS}
DHCP_PROXY_PXE_BOOT_FILENAME_UEFI=${DHCP_PROXY_PXE_BOOT_FILENAME_UEFI}

# What: start value; the Admin UI setup page changes it
# Why: the watchdog runs chronyd in services only when 1
# From: Issue #1683 | PR #1912
NTP_ENABLED=${NTP_ENABLED}
NTP_DATA_DIR=${NTP_DATA_DIR}

# What: generated secrets; keep them unchanged
# Why: DHCP, DNS and the Admin UI share these values
# From: Issue #1683 | PR #1858
KEA_CTRL_TOKEN=${KEA_CTRL_TOKEN?}
DDNS_TSIG_KEY=${DDNS_TSIG_KEY?}
PDNS_API_KEY=${PDNS_API_KEY?}
SNMP_COMMUNITY=${SNMP_COMMUNITY?}

# What: token for ./setup.sh secondary registration
# Why: whoever knows it can register a secondary
# From: Issue #1683 | PR #1858
SECONDARY_REGISTRATION_TOKEN=${SECONDARY_REGISTRATION_TOKEN}

# What: 1 = a host service runs ./setup.sh auto-update
# Why: 0 = manual updates only, with ./setup.sh update
# From: Issue #1683 | PR #1858
AUTO_UPDATE_ENABLED=${AUTO_UPDATE_ENABLED}

# What: external DNS; empty zones send all names there
# Why: empty servers: LanCache-NG resolves on its own
# From: Issue #1918 | PR #1858
DNS_UPSTREAM_SERVERS=${DNS_UPSTREAM_SERVERS}
DNS_UPSTREAM_ZONES=${DNS_UPSTREAM_ZONES}
DNS_UPSTREAM_UNSIGNED_ZONES=${DNS_UPSTREAM_UNSIGNED_ZONES}

# What: LAN domain; printer.<domain> for local names
# Why: the Admin UI DNS settings can change it later
# From: Issue #1683 | PR #1980
DHCP_DOMAIN=${DHCP_DOMAIN}

# What: more LAN domains, comma separated; may be empty
# Why: each one is its own zone; the Admin UI edits them
# From: Issue #1683
DNS_EXTRA_LAN_DOMAINS=${DNS_EXTRA_LAN_DOMAINS}

# What: 1 = LanCache-NG answers private PTR lookups itself
# Why: 0 sends them on like every other name; kea needs 1
# From: Issue #1918 | PR #1858
DNS_LOCAL_REVERSE_ZONES=${DNS_LOCAL_REVERSE_ZONES}

# What: Admin UI login; empty only with ALLOW_INSECURE_UI
# Why: an open Admin UI controls the whole stack
# From: Issue #1683 | PR #1858
UI_AUTH_USER=${UI_AUTH_USER}
UI_AUTH_PASSWORD_HASH=${UI_AUTH_PASSWORD_HASH}
ALLOW_INSECURE_UI=${ALLOW_INSECURE_UI}

# What: session lifetime in seconds
# Why: empty uses the built-in default
# From: Issue #1683 | PR #1858
UI_SESSION_TTL_SECONDS=${UI_SESSION_TTL_SECONDS}

# What: Admin UI bind address; default is the LAN IP
# Why: ${UI_LOOPBACK_HINT} limits access to this host
# From: Issue #1683 | PR #1858
UI_BIND_IP=${IP_HTTP}
EOF
}
validate_initial_env() {
    local body line key ref
    body=$(declare -f render_initial_env) \
        || die "Cannot read render_initial_env (exit $?)."
    while IFS= read -r line; do
        key="${line%%=*}"
        [[ "$key" =~ ^[A-Z][A-Z0-9_]*$ ]] || key=""
        # What: every form counts: ${VAR}, ${VAR?}
        # Why: the secrets are written as ${VAR?}
        # From: Issue #1683 | PR #2017
        while [[ "$line" =~ \$\{([A-Za-z_][A-Za-z0-9_]*)[^}]*\} ]]; do
            ref="${BASH_REMATCH[1]}"
            validate_env_value "${key:-$ref}" "${!ref-}"
            line="${line/"${BASH_REMATCH[0]}"/}"
        done
    done <<< "$body"
}
