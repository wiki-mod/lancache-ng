# probe12.sh <alt> <neu>: require_free_binds mit doppelten Adressen, alte gegen neue Fassung
f() { awk -v n="$2" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&/^[})]$/{exit}' "$1"; }
lauf() {
    { f "$1" lines_joined; f "$1" require_free_binds; cat <<'S'
die() { printf 'DIE %s\n' "$*"; exit 1; }
print_warn() { printf 'WARN %s\n' "$*"; }
foreign_binds_into() { :; }
port_holders_into() { printf -v "$1" ''; }
require_free_binds "$@"; echo "weiter"
S
    } > /tmp/l.sh; shift; bash /tmp/l.sh "$@"; echo "rc=$?"
}
i=0; anders=0
while IFS= read -r z; do
    read -ra a <<< "${z}"; i=$((i+1))
    x=$(lauf "$1" "" "${a[@]}" 2>&1); y=$(lauf "$2" "" "${a[@]}" 2>&1)
    [[ "${x}" = "${y}" ]] && e=GLEICH || { e=ANDERS; anders=1; }
    echo "${i} ${e} | ${y//$'\n'/ / }"
done <<'F'
10.0.0.1:53/udp 10.0.0.1:80/tcp
10.0.0.1:53/udp 10.0.0.1:53/udp
10.0.0.1:53/udp 10.0.0.1:53/udp 10.0.0.1:80/tcp 10.0.0.1:80/tcp
10.0.0.1:80/tcp 10.0.0.1:80/tcp 10.0.0.1:80/tcp 10.0.0.2:80/tcp
F
exit "${anders}"
