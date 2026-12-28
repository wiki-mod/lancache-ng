#!/bin/bash
# probe-klein.sh: Verdachtspunkte an den echten Funktionen
set -uo pipefail; export LC_ALL=C
S=/v/setup.sh
f() { local n; for n in "$@"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&(/^[})]$/||/^[a-z_]+\(\) *\{.*\}$/){exit}' "$S"; done; }
eval "$(f is_valid_dns_name dns_upstream_split next_ipv4 is_valid_ipv4 uint_in_range is_valid_dhcp_proxy_interface secret_value_is_placeholder trim_blanks path_manifest is_absolute_path psl_file_is_valid list_items_into)"
j() { if "$@"; then echo ja; else echo nein; fi; }
echo "== Name mit Punkt am Ende gültig?"; for n in lan lan. a..b .lan 10.20 a_b; do echo "$n: $(j is_valid_dns_name "$n")"; done
echo "== DNS-Server zerlegen"; for e in 192.0.2.1 192.0.2.1:53 '[2001:db8::1]:53' '[2001:db8::1]' 2001:db8::1 192.0.2.1:; do h= p=; rc=0; dns_upstream_split "$e" h p || rc=$?; echo "$e -> host=$h port=$p rc=$rc"; done
echo "== nächste IP"; for i in 192.0.2.10 192.0.2.254 192.0.2.255; do n=$(next_ipv4 $i); echo "$i -> $n gültig: $(j is_valid_ipv4 "$n")"; done
echo "== Schnittstellenname mit 16 Zeichen"; j is_valid_dhcp_proxy_interface abcdefghijklmnop
echo "== echte Werte als Platzhalter?"; for v in Sommer_here xK9changeme2 lancache_mein_secret normal123; do echo "$v: $(j secret_value_is_placeholder "$v")"; done
echo "== Markerliste leer"; prod_env_default() { echo ""; }; echo irgendwas > /tmp/p; j psl_file_is_valid /tmp/p
echo "== 5000 kleine Dateien im Vergleich"; mkdir /tmp/d; for i in $(seq 5000); do echo $i > /tmp/d/$i; done; time path_manifest /tmp/d | wc -l
