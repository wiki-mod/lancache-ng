#!/bin/bash
set -uo pipefail
S="$1"
f() { awk -v f="$2" '$0 ~ "^"f"\\(\\) *[{(]"{p=1} p{print} p&&/^[})]/{exit}' "$1"; }
for n in list_items_into lines_joined list_has is_channel_branch write_lancache_image_refs host_unit_enabled choose_snapshot; do
  t=$(f "$S" "$n"); [[ -n "$t" ]] || { echo "FEHLT $n"; exit 9; }; eval "$t"; done
print_ok() { echo "ok: $*"; }; print_warn() { echo "warn: $*"; }; print_step() { echo "step: $*"; }
die() { echo "die: $*"; exit 1; }
echo "== branch"; lancache_channel_source_branches() { printf 'latest master\nnightly current_dev\nedge feature/x\n'; }
for a in "" master aster current_dev feature/x x latest "latest master" m; do for b in "" master; do ( is_channel_branch "$a" "$b" ); echo "[$a][$b] $?"; done; done
echo "== refs"; PROD_COMPOSE=C; lancache_image_ref_vars() { printf 'LANCACHE_IMAGE_REF_DNS dns\nLANCACHE_IMAGE_REF_UI ui\n'; }
validate_env_value() { :; }; set_env_key() { echo "set $*"; }; remove_env_key() { echo "rm $*"; }
for x in "" "LANCACHE_IMAGE_REF_DNS=a" $'LANCACHE_IMAGE_REF_DNS=a\nLANCACHE_IMAGE_REF_UI=b=c' "LANCACHE_IMAGE_REF=a" "IMAGE_REF_UI=a" "dns=a" "LANCACHE_IMAGE_REF_UIX=1"; do echo "- $x"; ( write_lancache_image_refs E "$x" ); echo "rc $?"; done
echo "== openrc"; host_service_manager() { echo openrc; }; openrc_service_for_unit() { echo "$1"; }
rc-update() { printf '            lancache-ng | default\n        lancache-ng-x | default\n   docker default\n'; }
for u in lancache-ng lancache-n docker lancache-ng-x default ""; do ( host_unit_enabled "$u" ); echo "[$u] $?"; done
rc-update() { :; }; ( host_unit_enabled lancache-ng ); echo "leer $?"
echo "== snapshot"; for x in $'1 100\n12 200\n3 300' "12 200" ""; do for w in "" 1 12 2 200 "12 200"; do sn="$w"; ( choose_snapshot sn "$x" H none "unbekannt $w"; echo "-> $sn" ); echo "rc $?"; done; done
echo "== secondary"
blk=$(sed -n '/^    for kept_file in "\${kept_files\[@\]}"; do/,/^    done/p' "$S"); [[ -n "$blk" ]] || exit 9
env_file_keys() { cut -d= -f1 "$1"; }; env_raw_assignments() { sed -n "s/^$1=//p" "$2" | tail -1; }
printf 'IP_HTTP=9\nIP=1\nHTTP=2\nMEIN=a=b\nLISTEN_IP=7\n' > /tmp/a; printf 'MEIN=zwei\nNOCH=3\n' > /tmp/b
kept_files=(/tmp/a /tmp/b); env_lines=(); env_text=$'IP_HTTP=1\nLISTEN_IP=\nTAG=IP=5'; eval "$blk"; printf '%s\n' "$env_text"
kept_files=(); env_text="A=1"; eval "$blk"; printf '%s\n' "$env_text"
