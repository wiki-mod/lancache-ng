# probe13.sh <alt> <neu>: secret_generator_output, alte gegen neue Fassung
f() { awk -v n="$2" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&/^[})]$/{exit}' "$1"; }
lauf() {
    { f "$1" lines_joined; f "$1" secret_generator_output; cat <<'S'
die() { printf 'DIE %s\n' "$*"; exit 1; }
lancache_sot_list() { :; }
row_value() { printf '%s\n' "bash /tmp/gen.sh"; }
secret_generator_output NAME art; echo "rc=$?"
S
    } > /tmp/l.sh; bash /tmp/l.sh | od -c
}
anders=0
for g in "printf 'abc123\n'" "printf 'abc123'" "printf 'ab+/\ncd==\n'" "printf 'a\nb\nc\n\n'" "printf 'a\n\nb\n'" "printf ' a b \n c\\\\\\\\d\n'" "printf -- '-n\n-e\n'" ":" "exit 3"; do
    printf '%s\n' "${g}" > /tmp/gen.sh
    x=$(lauf "$1" 2>&1); y=$(lauf "$2" 2>&1)
    [[ "${x}" = "${y}" ]] && e=GLEICH || { e=ANDERS; anders=1; }
    echo "${e} | ${g} | $(bash /tmp/l.sh | tr '\n' '~')"
done
exit "${anders}"
