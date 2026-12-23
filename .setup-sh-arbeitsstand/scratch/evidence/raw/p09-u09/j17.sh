mkdir -p /w; source /q/lib.sh; rustc -O --edition 2021 -o /w/rules /q/rs/rules.rs 2> /w/rc || cat /w/rc
REV=$(prod_env_default DNS_PRIVATE_REVERSE_ZONES)
cat > /w/cases <<X
home.lan||home.lan
home.lan||home.lan.
home.lan||HOME.LAN..
home.lan||nas.home.lan.
home.lan||xhome.lan
home.lan.||home.lan
Home.Lan lab.lan.||pc.lab.lan
home.lan|R|10.in-addr.arpa
home.lan|R|1.168.192.in-addr.arpa.
home.lan||10.in-addr.arpa
home.lan|R|in-addr.arpa
home.lan|R|d.f.ip6.arpa
home.lan||fritz.box
home.lan||Fritz.Box..
home.lan||fritz.box, firma.local.
home.lan||.
home.lan||...
home.lan||. fritz.box
home.lan||fritz.box .
home.lan||. home.lan
home.lan||_msdcs.firma.lan
home.lan||a..b
home.lan||.a
home.lan||-bad-
home.lan||-a.b
home.lan||$(printf 'a%.0s' {1..63}).lan
home.lan||$(printf 'a%.0s' {1..64}).lan
home.lan||ex*mple.org
home.lan||*.example.org
home.lan||lan
X
sed -i "s#|R|#|$REV|#" /w/cases
/w/rules zones < /w/cases > /w/rust
bashrule() { local lan="$1" rev="$2" z="$3" p check=dns_upstream_zone_problem; local -a it=(); declare -F dns_forward_zone_problem >/dev/null && { check=dns_forward_zone_problem; lan="$lan $rev"; }
 if ! _list_answer_ok "$z" domain "" 0 $check "$lan" >/dev/null; then echo abgelehnt; return; fi
 list_items_into it "$z"; if declare -F dns_forward_zones_form >/dev/null; then p=$(dns_forward_zones_form "$z"); else p=$(dns_names_joined "${it[@]}"); fi; echo "angenommen: ${p:-alle}"; }
while IFS='|' read -r a b c; do bashrule "$a" "$b" "$c"; done < /w/cases > /w/bash
echo "eigene Zonen | Reverse örtlich | Eingabe => Bash / Rust"; ab=0
paste -d'\t' /w/cases /w/bash /w/rust | while IFS=$'\t' read -r c b r; do c="${c//$REV/<private Reverse-Zonen>}"; [[ "$b" = "$r" ]] && m="gleich" || m="ABWEICHUNG"; echo "$m  $c  =>  $b / $r" | sed 's/a\{60,\}/<63+ a>/g'; done | tee /w/res; echo "Abweichungen: $(grep -c ABW /w/res)"
echo "##### Dialog configure-upstream-dns"
cat > /w/d.sh <<'X'
source /q/lib.sh; source /q/secshim.sh; set -e
apply_env_change_gated() { shift 5; printf 'APPLY %s\n' "$@" >> /w/log; }; check_dns_upstream_or_restore() { :; }; dns_upstream_answers() { :; }
cmd_configure_upstream_dns $STACK
X
source /q/secshim.sh
dlg() { : > /w/log; printf 'DNS_REPLICATION_ROLE=primary\nIP_HTTP=192.0.2.20\nDHCP_MODE=off\nDHCP_DOMAIN=home.lan\n%b' "$2" > $STACK/.env; (sleep 1; IFS='|'; for l in $3; do printf '%s\n' "$l"; sleep 0.5; done) | timeout 20 script -qec "bash /w/d.sh" /dev/null 2>&1 | strip | grep -E '\?|✗|✓|Domains to|Forwarded|private domain|server IPs' ; echo "--- $1 ==> $(tr '\n' ';' < /w/log)"; }
S='DNS_UPSTREAM_SERVERS=192.0.2.1\n'
dlg "neu: PTR örtlich, dann 10.in-addr.arpa weiterleiten" "" "$([[ $V = neu ]] && echo "y|y|192.0.2.1|domains|10.in-addr.arpa|fritz.box|none|y" || echo "y|192.0.2.1|domains|10.in-addr.arpa|none|y|y")"
dlg "gespeichert '.'; nur Enter" "${S}DNS_UPSTREAM_ZONES=.\nDNS_LOCAL_REVERSE_ZONES=0\n" "|||||||"
