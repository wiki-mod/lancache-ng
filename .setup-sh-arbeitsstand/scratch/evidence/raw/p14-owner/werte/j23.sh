mkdir -p /w; source /q/lib.sh; source /q/upshim.sh; rustc -O --edition 2021 -o /w/rules /q/rs/rules.rs
install_missing_tools() { :; }
printf '%s\n' '' '   ' 'CHANGE_ME' '  change-me  ' 'x-change-me-y' 'changeme123' ' ChangeMe ' 'your_token' ' your-secret' 'token_here' 'token-here  ' '<token>' ' <token> ' '<>' '<a' 'lancache_dev_secret' ' lancache-x-secret ' 'lancache_dev' 'aGVsbG8+/w==' '0123456789abcdef' 'here_token' 'my_your_x' '  9f8e7d6c5b4a  ' 'pass word' > /w/vals
/w/rules ph < /w/vals > /w/r; while IFS= read -r v; do secret_value_is_placeholder "$v" && echo Platzhalter || echo echt; done < /w/vals > /w/b
paste -d'|' /w/vals /w/b /w/r | awk -F'|' '{u=($2=="Platzhalter"||$3=="Platzhalter")?"Platzhalter":"echt"; print ($2==u?"gleich der Vereinigung":"ABWEICHUNG") "  [" $1 "]  setup.sh: " $2 " / Rust: " $3}'
echo "##### ensure_secret_env_key: Platzhalter ersetzt, echter Wert byte-gleich"
n=0; while IFS= read -r v; do printf 'PDNS_API_KEY="%s"\n' "$v" > $STACK/.env; a=$(sha256sum < $STACK/.env); ( set -e; ensure_secret_env_key PDNS_API_KEY $STACK/.env stack ) > /w/o 2>&1; rc=$?; b=$(sha256sum < $STACK/.env); [[ "$a" = "$b" ]] && s="Datei byte-gleich" || s="ersetzt ($(sed 's/[^=]*=//' $STACK/.env | tr -d '\n' | wc -c) Zeichen)"; echo "[$v] rc=$rc $s"; done < /w/vals
echo "##### ganze Update-Migration mit echten, erfundenen Secrets"
rows=$(managed_secret_rows stack); i=0; E=""; forms=("'aGVsbG8+/w=='" '0123456789abcdef0123456789abcdef' '"  mit Rand  "' 'k.e-y_9' '"p#ss=1"' "'A1b2+C3/d4=='")
while read -r k _; do E+="$k=${forms[i % 6]}\n"; i=$((i+1)); done <<< "$rows"
base "DHCP_MODE=off\n$E"; mig; echo "rc=$rc $(grep ✗ /w/o2)"; while read -r k _; do grep "^$k=" /w/vor > /w/x1; grep "^$k=" $STACK/.env > /w/x2; cmp -s /w/x1 /w/x2 && echo "$k byte-gleich" || echo "$k GEÄNDERT"; done <<< "$rows"
