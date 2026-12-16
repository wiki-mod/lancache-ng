set -uo pipefail
source /p/lib.sh
mkdir -p /w/p/.github/yaml && cp /p/bm.yml /w/p/.github/yaml/build-manifest.yml
SCRIPT_DIR=/w/p
load_script_dir_sot; ensure_default_install_dir
echo "DEFAULT_INSTALL_DIR=$DEFAULT_INSTALL_DIR PROD_STACK_REL=$PROD_STACK_REL"
echo "--channels"; lancache_release_rows channel
echo "--selectable"; lancache_selectable_channels
echo "--src"; lancache_channel_source_branches
for c in $(lancache_release_rows channel); do printf '%s -> %s\n' "$c" "$(lancache_stack_pointer_channel_for "$c")"; done
echo "role2=$(prod_env_default DNS_REPLICATION_ROLE_SECONDARY)"
