#!/usr/bin/env bash
# E-0071 Probe: erreicht der Einstieg von cmd_debug (8348, 8350) die Umbenennung .env.local -> .env aus
# runtime_env_file_for_install_dir? Funktionen per sed aus baseline/setup.sh (Blob 42d7557), set -euo pipefail wie das Skript.
# Gegenfall: Verzeichnis mit .env und .env.local -> keine Umbenennung.
set -euo pipefail
B=baseline/setup.sh
fn() { local s; s=$(grep -n "^$1() *{" "$B" | cut -d: -f1); [[ -n "$s" ]] || { echo "FEHLT $1" >&2; exit 1; }; sed -n "${s},/^}/p" "$B"; }
eval "$(sed -n '86,106p' "$B")"
eval "$(fn resolve_stack_dir)"; eval "$(fn resolve_stack_dir_checked)"; eval "$(fn die_no_stack_found)"
eval "$(fn runtime_env_file_for_install_dir)"
PROD_STACK_REL=deploy/prod PROD_COMPOSE_REL=deploy/prod/docker-compose.yml
root=$(mktemp -d "${TMPDIR:?}/e0071dbg.XXXXXX"); trap 'rm -rf -- "${root:?}"' EXIT
for fall in nur_local beide; do
    d="$root/$fall"; mkdir -p "$d"; : > "$d/docker-compose.yml"; printf 'A=1\n' > "$d/.env.local"
    [[ "$fall" = nur_local ]] || printf 'A=0\n' > "$d/.env"
    printf '== Fall %s, vorher: %s\n' "$fall" "$(cd "$d" && ls -A | paste -sd' ')"
    install_dir=$(resolve_stack_dir_checked "$d")
    env_file=$(runtime_env_file_for_install_dir "$install_dir")
    printf 'env_file=%s\n' "${env_file#"$root"/}"
    printf '   nachher: %s\n' "$(cd "$d" && ls -A | paste -sd' ')"
done
