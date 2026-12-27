#!/bin/bash
# row_value: alle Nachschlagestellen, Fassung $1
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh
A="$1"; set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml)
t() { local o rc; o=$( ("$@") 2>&1 ); rc=$?; printf '%q ' "$@"; printf '=> %s [%s]\n' "$rc" "$o"; }
echo "== retired";  for x in edge dev latest "" ed "edge renamed" 'a\b' '*' stable; do t retired_channel_reason "$x"; done
echo "== pointer";  for x in stable pinned latest nightly "" st '*' 'x\n' "stable latest"; do t lancache_stack_pointer_channel_for "$x"; done
echo "== code_ref"; for x in latest nightly stable nix "" '*'; do t lancache_channel_code_ref "$x" ""; t lancache_channel_code_ref "$x" latest; done; t lancache_channel_code_ref latest v1.2.3; t lancache_channel_code_ref latest sha-0123456789abcdef0123456789abcdef01234567
echo "== subdir";   keys=$(prod_state_keys); for x in $keys NIX "" CA '*'; do t prod_state_subdir "$x"; done
echo "== default";  list=$(runtime_defaults_list); while IFS= read -r l; do k="${l%%=*}"; [[ -z "$k" ]] || t runtime_default_in "$list" "$k" | sed 's/^runtime_default_in .* => /=> /'; done <<< "$list" | sha256sum; for x in NIX "" IP '*'; do t runtime_default_in $'A=1\nIP_X=2\nLEER=\nD=a=b\nD=zwei\nB=c\\n' "$x"; done; for x in LEER D B; do t runtime_default_in $'A=1\nIP_X=2\nLEER=\nD=a=b\nD=zwei\nB=c\\n' "$x"; done
echo "== compressor"; for x in zst bz2 gz xz "" '*'; do t archive_compressor command "$x"; done; t archive_compressor exts; t archive_compressor best; ( command_available() { return 1; }; t archive_compressor best )
echo "== generator"; openssl() { echo "openssl $*"; }; for x in hex32 base64_32 nix "" hex; do t secret_generator_output NAME "$x"; done
echo "== os-release"; for x in ID VERSION_ID PRETTY_NAME NIX "" VERSION; do t os_release_field "$x"; done
printf 'ID="debian"\nVERSION_CODENAME=trixie\nPRETTY_NAME='"'"'Debian "x"'"'"'\nLEER=\nQ="\n' > /etc/os-release; for x in ID VERSION_CODENAME PRETTY_NAME LEER Q; do t os_release_field "$x"; done
echo "== refs"; PROD_COMPOSE=C; lancache_image_ref_vars() { printf 'LANCACHE_IMAGE_REF_DNS dns\nLANCACHE_IMAGE_REF_UI ui\n'; }; validate_env_value() { :; }; set_env_key() { echo "set $*"; }; remove_env_key() { echo "rm $*"; }
for x in "" "LANCACHE_IMAGE_REF_DNS=a" $'LANCACHE_IMAGE_REF_DNS=a\nLANCACHE_IMAGE_REF_UI=b=c' "LANCACHE_IMAGE_REF=a" "LANCACHE_IMAGE_REF_UI="; do t write_lancache_image_refs E "$x"; done
echo "== readme"; blk=$(awk '/^    archived_install=""$/{p=1} p{print} p&&/^    archived_install="\$\{archived_install:-/{exit}' "$A"); [[ -n "$blk" ]] || echo FEHLT; DEFAULT_INSTALL_DIR=/def; backup_dir=/tmp/b; mkdir -p /tmp/b
for x in 'Install directory: /opt/x' $'Kopf\nInstall directory: /a b/c\nInstall directory: /zwei' 'kein' 'Install directory: ' ' Install directory: /x'; do printf '%s\n' "$x" > /tmp/b/README.txt; ( eval "$blk"; echo "[$archived_install]" ); done; rm /tmp/b/README.txt; ( eval "$blk"; echo "[$archived_install]" )
