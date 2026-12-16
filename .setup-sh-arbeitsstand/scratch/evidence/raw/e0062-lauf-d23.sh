set -euo pipefail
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
dns_name_normalized() {
    local name="${1,,}"
    printf '%s\n' "${name%.}"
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
for lans in "lan.example" "Lan.Example" "lan.example." "LAN.EXAMPLE."; do
  out=$(dns_upstream_zone_problem "lan.example" "$lans" "")
  printf 'lans=%-14s zone=lan.example -> [%s]\n' "$lans" "$out"
done
