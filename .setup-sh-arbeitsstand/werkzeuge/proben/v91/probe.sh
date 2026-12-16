set -euo pipefail
mkdir -p /w/fremd/.github/yaml && cd /w/fremd
git init -q -b main . && git -c user.name=p -c user.email=p@p commit -q --allow-empty -m init
cp /p/bm.yml .github/yaml/build-manifest.yml
source /p/funcs.sh; RED= GREEN= YELLOW= BLUE= BOLD= NC= CYAN= RESET=
SCRIPT_DIR="$(cd "$(dirname "")" && pwd)"
LANCACHE_SOT=.github/yaml/build-manifest.yml
echo "SCRIPT_DIR=$SCRIPT_DIR"
load_script_dir_sot
echo "PROD_COMPOSE=$PROD_COMPOSE exists=$([[ -f $PROD_COMPOSE ]] && echo ja || echo nein)"
channel_code_checkout stable
echo "CHANNEL_CODE_DIR=$CHANNEL_CODE_DIR IN_PLACE=$CHANNEL_CODE_IN_PLACE"
INSTALL_DIR="${PROD_COMPOSE%/*}"
( with_env_lock "$INSTALL_DIR/.env" true ) ; echo "with_env_lock rc=$?"
ls -la /w/fremd
