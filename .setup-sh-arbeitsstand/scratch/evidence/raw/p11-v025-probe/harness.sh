# Zieht die Lesefunktionen aus setup-base.sh und liest jeden Schlüssel wie setup.sh (get_env_var, Modus last).
set -euo pipefail
src=/p/setup-base.sh
fn(){ awk -v n="$1" '$0 ~ "^"n"\\(\\) \\{" {p=1} p {print} p && /^}/ {exit}' "$src"; }
die(){ printf 'DIE: %s\n' "$*"; exit 9; }
eval "$(fn _compose_parse_env_value)"
eval "$(fn env_raw_assignments)"
eval "$(fn get_env_var)"
cd /p
for k in A B C D E F G H I J K L M N O P Q R S; do
  v=$(get_env_var "$k" case.env) || v="<rc $?>"
  python3 -I -c 'import sys; print(sys.argv[1]+"\t"+repr("["+sys.argv[2]+"]"))' "$k" "$v" 2>/dev/null || printf '%s\t[%s]\n' "$k" "$v"
done
