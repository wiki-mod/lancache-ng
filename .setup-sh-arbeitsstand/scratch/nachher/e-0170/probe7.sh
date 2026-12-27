#!/bin/bash
# D1, D2 und der Text zu leeren Pflichtschlüsseln; Fassung $1
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh; set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml); DEFAULT_INSTALL_DIR=/opt/lancache-ng; PROD_STACK_REL=deploy/prod
echo "== D1"; for v in "" 1 31536000 0 31536001 abc -5; do echo "UI_SESSION_TTL_SECONDS=$v" > /e; echo "[$v]"
( if declare -F stored_ui_session_ttl > /dev/null; then stored_ui_session_ttl /e; else x=$(get_env_var UI_SESSION_TTL_SECONDS /e) || exit $?; [[ -z "$x" ]] || validate_ui_session_ttl_seconds "$x" /e; printf '%s\n' "$x"; fi ); echo "rc $?"; done
echo "== D2"; G=(git -c user.name=p -c user.email=p@p -c init.defaultBranch=m); export GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z
mkdir /g; cd /g; "${G[@]}" init -q; "${G[@]}" commit -q --allow-empty -m 1; "${G[@]}" tag -a t1 -m t; git clone -q --bare /g /o.git; git remote add origin /o.git; git fetch -q origin; mkdir /leer; cd /leer; git init -q; cd /
for d in /g /leer /nix; do ( checkout_head $d ); echo "rc $?"; done
for r in m t1 $(git -C /g rev-parse HEAD) fehlt; do ( channel_follows_images() { return 1; }; channel_ref_commit /g $r ); echo "$r rc $?"; done
( channel_images_commit() { :; }; channel_stack_commit /g m ); echo "rc $?"; ( channel_images_commit() { :; }; channel_stack_commit /g fehlt ); echo "rc $?"
echo "== Pflichtschlüssel"; if declare -F require_env_value > /dev/null; then echo A= > /e; ( require_env_value A /e "The update did not fill it." ); echo "rc $?"; fi
