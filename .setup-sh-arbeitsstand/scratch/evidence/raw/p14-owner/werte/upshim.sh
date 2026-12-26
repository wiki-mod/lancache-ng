source /q/secshim.sh
docker() { [[ "$1" = volume ]] && return 0; command docker "$@"; }
set_ui_password_hash() { set_env_key UI_AUTH_PASSWORD_HASH "HASH-von-${#2}-Zeichen" "$1"; }
base() { { printf 'DNS_REPLICATION_ROLE=primary\nIP_HTTP=192.0.2.20\nHTTPS_ENABLED=0\nLANCACHE_IMAGE_CHANNEL=nightly\n'; printf '%b' "$1"; } > $STACK/.env; cp $STACK/.env /w/vor; }
mig() { ( set -e; migrate_env_for_update $STACK 1 ) > /w/o 2>&1 < /dev/null; rc=$?; strip < /w/o > /w/o2; }
key() { grep -E "^($1)=" $STACK/.env | tr '\n' ' '; }
