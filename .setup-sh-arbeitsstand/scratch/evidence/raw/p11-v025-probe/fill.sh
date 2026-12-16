# env_key_fill/remove_env_key aus setup-base.sh gegen Schlüssel, die Compose anders liest (export, Leerzeichen).
set -euo pipefail
src=/p/setup-base.sh
fn(){ awk -v n="$1" '$0 ~ "^"n"\\(\\) \\{" {p=1} p {print} p && /^}/ {exit}' "$src"; }
die(){ printf 'DIE: %s\n' "$*"; exit 9; }
print_warn(){ printf 'WARN: %s\n' "$*"; }
for f in _compose_parse_env_value env_raw_assignments get_env_var has_line_break env_value_is_safe validate_env_value env_key_is_secret \
         with_env_lock append_env_line append_env_line_locked rewrite_env_key rewrite_env_key_locked write_file_atomically \
         warn_env_key_overridden validate_env_assignment set_env_assignment set_env_key env_key_fill remove_env_key; do
  def=$(fn "$f"); [[ -n "$def" ]] || { echo "fehlt: $f"; continue; }; eval "$def"
done
w=$(mktemp -d); cd "$w"
printf '%s\n' 'export UI_BIND_IP=10.0.0.5' 'CACHE_SIZE_GB = 900' 'K2=wert' 'export K3=weg' > .env
export _ENV_LOCK_HELD="$w/.env"
env_key_fill UI_BIND_IP "$w/.env" absent 0.0.0.0
env_key_fill CACHE_SIZE_GB "$w/.env" absent 100
remove_env_key K3 "$w/.env" || true
echo "--- .env danach"; cat .env
echo "--- setup liest"; for k in UI_BIND_IP CACHE_SIZE_GB K3; do printf '%s=[%s]\n' "$k" "$(get_env_var "$k" "$w/.env")"; done
cp .env /out/fill-after.env
