#!/bin/bash
# Probe: Compose-Auslegung der Stack-.env gegen get_env_var/env_raw_assignments der Baseline.
set -euo pipefail
B=/opt/lancache_ng/scratch/setup.sh/baseline/setup.sh
D=/opt/lancache_ng/scratch/setup.sh/.arbeit/p76
die() { printf 'DIE: %s\n' "$*" >&2; exit 1; }
fn() { local s; s=$(grep -n "^$1() *{" "$B" | cut -d: -f1); sed -n "${s},/^}/p" "$B"; }
eval "$(fn _compose_parse_env_value)"; eval "$(fn env_raw_assignments)"; eval "$(fn get_env_var)"; eval "$(fn env_file_keys)"
cat > "$D/c.yml" <<'Y'
services:
  x:
    image: alpine
Y
cat > "$D/e" <<'E'
K_PLAIN=abc
K_DQ="a b # c"
K_SQ='x y'
K_INL=val # comment
K_HASH=val#nocomment
 K_LEAD=1
K_DUP=first
K_DUP=second
K_EL=set
K_DOLLAR=a$b
K_REF=${K_PLAIN}
export K_EXP=1
K_DQESC="a\"b"
K_SPEQ = spaced
K_EMPTY=
E
printf 'K_TRAIL=abc   \n' >> "$D/e"
printf 'K_EL=\nK_LOC=fromlocal\n' > "$D/e.local"
printf '%s\n' '--- compose config --environment (K_*)'
rc=0; out=$(env -i PATH="$PATH" HOME="$HOME" docker compose --env-file "$D/e" --env-file "$D/e.local" -f "$D/c.yml" config --environment 2>&1) || rc=$?
printf 'compose rc=%s\n' "$rc"; [[ "$rc" -eq 0 ]] || { printf '%s\n' "$out"; exit 1; }
printf '%s\n' "$out" | grep -E '^K_' | sort
printf '%s\n' '--- setup.sh get_env_var'
for k in K_PLAIN K_DQ K_SQ K_INL K_HASH K_LEAD K_DUP K_EL K_DOLLAR K_REF K_TRAIL K_EXP K_DQESC K_SPEQ K_EMPTY K_LOC; do
  printf '%s=[%s]\n' "$k" "$(get_env_var "$k" "$D/e")"
done
printf '%s\n' '--- setup.sh env_file_keys'
env_file_keys "$D/e" | paste -sd' '
