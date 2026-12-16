# C008 Nachsuche 7 (nach Advisor): alle ask_checked-Aufrufe mit Variablen in Kleinbuchstaben samt Prüfer und umschließender Inventarzeile
B=/opt/lancache_ng/scratch/setup.sh/baseline/setup.sh
I=/opt/lancache_ng/scratch/setup.sh/inventory.tsv
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B I
s 'grep -nE "^[[:space:]]*ask_checked [a-z_]+ " "$B" | while IFS= read -r l; do n=${l%%:*}; v=$(sed -E "s/^[0-9]+:[[:space:]]*ask_checked ([a-z_]+).*/\1/" <<< "$l"); c=$(grep -oE "(is_[a-z_0-9]+|validate_[a-z_0-9]+|uint_in_range)" <<< "$l" | tail -1); r=$(awk -F"\t" -v n=$n "NR>1 && \$3+0<=n && \$4+0>=n {x=\$1\" \"\$5} END{print x}" "$I"); printf "%s %s %s | %s\n" "$n" "$v" "${c:-?}" "$r"; done'
s 'grep -nE "ask_checked [a-z_]+ .*\\\\$" "$B" | cut -c1-140'
