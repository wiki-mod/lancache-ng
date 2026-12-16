list_items_into() {
    local -n _items_ref="$1"
    local _items_text="${2//,/ }"
    read -ra _items_ref <<< "${_items_text//$'\n'/ }"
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
is_valid_dhcp_ntp_server() {
    local entry="${1:-}"
    is_valid_ipv4 "$entry" && return 0
    [[ "$entry" =~ ^[0-9.]+$ ]] && return 1
    is_valid_dns_name "$entry"
}

# What: true for a comma-separated list of NTP entries
# Why: blanks and empty entries do not count; one walk
# From: Issue #1683 | PR #2017
is_valid_dhcp_ntp_list() {
    local entry
    local -a entries
    list_items_into entries "${1:-}"
    for entry in "${entries[@]}"; do
        entry="${entry//[[:space:]]/}"
        [[ -z "$entry" ]] || is_valid_dhcp_ntp_server "$entry" || return 1
    done
}
is_valid_ipv4() {
    local ip="$1"
    local octet='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'
    [[ "$ip" =~ ^${octet}\.${octet}\.${octet}\.${octet}$ ]]
}
