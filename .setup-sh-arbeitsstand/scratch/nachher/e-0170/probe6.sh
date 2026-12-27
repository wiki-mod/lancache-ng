#!/bin/bash
# K1-K5: Fassung $1
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh; set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml); PROD_STACK_REL=deploy/prod
DEFAULT_INSTALL_DIR=/opt/lancache-ng; D=${DEFAULT_INSTALL_DIR}; mkdir -p "$D"/{latest,nightly,fremd}/deploy/prod; ln -s latest "$D/current"
echo "== K1"; for p in "$D" "$D/" "$D/latest" "$D/nightly/" "$D/current" "$D/fremd" "$D/latest/deploy" /latest / /tmp "" "$D/../lancache-ng/latest" "$D/gibtsnicht"; do ( is_channel_layout_repo "$p" ); echo "$? '$p'"; done
echo "== K2"; mkdir -p /s1/deploy/prod; for e in "" "LANCACHE_STATE_DIR=/z" "KEA_DATA_DIR=/k" $'LANCACHE_STATE_DIR=/z\nDNS_REPLICATION_ROLE=secondary'; do printf '%s\n' "$e" > /s1/deploy/prod/.env; echo "[${e//$'\n'/ }]"; ( command_available() { :; }; install_missing_tools() { :; }; printf 'KEA_CTRL_TOKEN=x\n' >> /s1/deploy/prod/.env; require_stack_env_file() { echo /s1/deploy/prod/.env; }; reset_kea_to_last_known_good_config /s1/deploy/prod "" 1 ); echo "rc $?"; done
( install_missing_tools() { :; }; echo A=b > /s1/deploy/prod/.env; require_stack_env_file() { echo /s1/deploy/prod/.env; }; reset_kea_to_last_known_good_config /s1/deploy/prod "" 1 ); echo "rc $?"
echo "== K4"; utc_stamp() { echo ZEIT; }
f() { rm -rf /a /i; mkdir -p /a /i; echo x > /a/.env; }
f; echo l > /i/.env.local; echo o > /i/docker-compose.override.yml; printf '/i\n/i/docker-compose.override.yml\n' > /m; ( restore_move_unarchived_files_aside /a /i /i /m ); echo "rc $?"; ls -A /i
f; echo o > /i/docker-compose.override.yml; echo /i > /m; ( restore_move_unarchived_files_aside /a /i /i /m ); echo "rc $?"; ls -A /i
f; echo l > /i/.env.local; echo /i > /m; ( mv() { return 1; }; restore_move_unarchived_files_aside /a /i /i /m ); echo "rc $?"; ls -A /i
mkdir -p "$D/secondary" ; echo x > "$D/secondary/.env"; echo y > "$D/latest/deploy/prod/docker-compose.yml"; ( stack_settings_dir() { echo "$D/secondary"; }; restore_move_unarchived_files_aside /a "$D/latest/deploy/prod" "$D/latest/deploy/prod" /m ); echo "rc $?"; ls -A "$D" | sort
echo "== K5"; ( move_ran=1; stack_compose() { echo "$STACK_SETUP_SH | $*"; }; for d in "$D/current/deploy/prod" "$D/latest/deploy/prod" "/x y/deploy/prod"; do old_secondary_act start "$d"; echo "rc $?"; done; move_ran=0; old_secondary_act start "$D/latest/deploy/prod"; echo "rc $?" )
