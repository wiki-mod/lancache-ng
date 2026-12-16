# V033-Funktionsprobe: .env-Schreiber aus setup-base.sh auf vollem tmpfs (/voll) und Read-only-Mount (/ro).
set -uo pipefail
src=/p/setup-base.sh
fn(){ awk -v n="$1" '$0 ~ "^"n"\\(\\) [{(]" {p=1} p {print} p && /^[})]$/ {exit}' "$src"; }
die(){ printf 'DIE: %s\n' "$*" >&2; exit 9; }
print_warn(){ printf 'WARN: %s\n' "$*"; }
print_ok(){ printf 'OK: %s\n' "$*"; }
for f in _compose_parse_env_value env_raw_assignments get_env_var has_line_break env_value_is_safe validate_env_value env_key_is_secret \
         with_env_lock append_env_line append_env_line_locked rewrite_env_key rewrite_env_key_locked write_file_atomically \
         warn_env_key_overridden validate_env_assignment set_env_assignment set_env_key remove_env_key; do
  def=$(fn "$f"); [[ -n "$def" ]] || { echo "fehlt: $f"; continue; }; eval "$def"
done
install_missing_tools(){ :; }; prod_env_default(){ echo 2; }
zeige(){ echo "  rc=$1"; echo "  Inhalt:"; sed 's/^/    /' "$2"; echo "  Reste:"; ls -A "$(dirname "$2")" | sed 's/^/    /'; }
# voller Datenträger
printf 'A=alt\nB=alt\n' > /voll/.env
dd if=/dev/zero of=/voll/fueller bs=4k 2>/dev/null; df -k /voll | tail -1
echo "== voll: set_env_key A (rewrite via write_file_atomically)"; ( set_env_key A neu /voll/.env ); zeige $? /voll/.env
echo "== voll: set_env_key C (append)"; ( set_env_key C neu /voll/.env ); zeige $? /voll/.env
echo "== voll: remove_env_key B"; ( remove_env_key B /voll/.env ); zeige $? /voll/.env
# fast voll: Platz für die Temp-Datei, aber nicht für den ganzen Inhalt
rm -f /voll/fueller /voll/.env.lock; printf 'A=alt\n' > /voll/.env; for i in $(seq 1 300); do printf 'K%03d=%s\n' "$i" xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx; done >> /voll/.env
dd if=/dev/zero of=/voll/fueller bs=1k 2>/dev/null; rm -f /voll/fueller; dd if=/dev/zero of=/voll/fueller bs=1k count=$(( $(df -k /voll | awk 'NR==2{print $4}') - 4 )) 2>/dev/null; df -k /voll | tail -1
cp /voll/.env /tmp/vorher.env
echo "== fast voll: set_env_key A (Inhalt größer als freier Platz)"; ( set_env_key A neu /voll/.env ); rc=$?; echo "  rc=$rc"; cmp -s /tmp/vorher.env /voll/.env && echo "  .env unverändert" || { echo "  .env GEÄNDERT"; wc -c /voll/.env; }; ls -A /voll | sed 's/^/    /'
# Anhängen, wenn eine neue Speicherseite nötig ist (.env genau 4096 Byte)
rm -f /voll/fueller /voll/.env.lock; { printf 'A=alt\n'; head -c 4084 /dev/zero | tr '\0' x; printf '\nB=e\n'; } | head -c 4096 > /voll/.env; printf '\n' | dd of=/voll/.env bs=1 seek=4095 conv=notrunc 2>/dev/null; wc -c < /voll/.env
dd if=/dev/zero of=/voll/fueller bs=4k 2>/dev/null; df -k /voll | tail -1; cp /voll/.env /tmp/vorher.env
echo "== voll, neue Seite nötig: set_env_key C (append)"; ( set_env_key C neu /voll/.env ); rc=$?; echo "  rc=$rc"; cmp -s /tmp/vorher.env /voll/.env && echo "  .env unverändert" || { echo "  .env GEÄNDERT"; wc -c < /voll/.env; tail -c 20 /voll/.env | od -c | head -3; }
# Anhängen, wenn nur ein Teil der Zeile passt (.env 4090 Byte, Zeile "C=neuneu" 9 Byte)
rm -f /voll/fueller /voll/.env.lock; { printf 'A=alt\n'; head -c 4083 /dev/zero | tr '\0' x; printf '\n'; } > /voll/.env; wc -c < /voll/.env
dd if=/dev/zero of=/voll/fueller bs=4k 2>/dev/null; df -k /voll | tail -1; cp /voll/.env /tmp/vorher.env
echo "== voll, Teil passt: set_env_key C neuneu (append)"; ( set_env_key C neuneu /voll/.env ); rc=$?; echo "  rc=$rc"; cmp -s /tmp/vorher.env /voll/.env && echo "  .env unverändert" || { echo "  .env GEÄNDERT, Bytes: $(wc -c < /voll/.env)"; printf '  letzte Zeile: '; tail -c 12 /voll/.env | od -An -c; }
rm -f /voll/fueller; echo "== danach Platz frei, set_env_key D x"; ( set_env_key D x /voll/.env ); echo "  rc=$?"; printf '  Ende: '; tail -c 20 /voll/.env | od -An -c; echo "  setup liest C=[$(get_env_var C /voll/.env)]"
# schreibgeschützt
echo "== ro: set_env_key A"; ( set_env_key A neu /ro/.env ); zeige $? /ro/.env
echo "== ro: lock schon da, set_env_key A"; ( _ENV_LOCK_HELD=/ro/.env; set_env_key A neu /ro/.env ); zeige $? /ro/.env
