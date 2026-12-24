. /fx.sh
mkdir -p /q/lc/{latest,nightly}/deploy/prod /q/b; touch /q/b/lancache-ng-config-1.tar.zst
echo IMMER > /q/lc/nightly/deploy/prod/.env
printf '#!/bin/bash\necho "RESTORE $*"\n' > /q/lc/latest/setup.sh
for f in alt neu; do for fall in schreibbar gesperrt; do
 ln -sfn nightly /q/lc/current; chown -R -h 65534:65534 /q/lc; [[ $fall = schreibbar ]] || chown root:root /q/lc
 { echo 'set -euo pipefail; CHANNEL_STACK_FILES=(.env .env.local docker-compose.override.yml docker-compose.override.yaml); CHANNEL_LINK_NAME=current; PROD_STACK_REL=deploy/prod; BACKUP_ROOT=/q/b; SCRIPT_DIR=/q/lc/latest; DEFAULT_INSTALL_DIR=/q/lc
 LANCACHE_UPDATE_SWITCHED_FROM=/q/lc/latest LANCACHE_UPDATE_REPO=/q/lc/nightly LANCACHE_UPDATE_FROM_INSTALL=/q/lc/latest/deploy/prod
 print_error() { echo "FEHLER: $*"; }; print_warn() { echo "WARNUNG: $*"; }; print_ok() { echo "OK: $*"; }; die() { print_error "$*"; exit 1; }
 remove_containers_of_dir() { :; }; set_env_key() { :; }; runtime_env_file_for_install_dir() { echo x; }; wait_for_whole_stack() { :; }
 die_convergence_kept_paused() { echo "HILFE: Konvergenz bleibt angehalten"; exit 1; }'
 fx /p/$f/setup.sh is_channel_root_dir channel_active_link set_active_channel_dir link_top_setup_sh remove_stack_settings rollback_stack_update
 echo 'rollback_stack_update /q/lc/nightly/deploy/prod || die_convergence_kept_paused x'; } > /q/r.sh
 echo "== $f / $fall"; setpriv --reuid=65534 --regid=65534 --clear-groups bash /q/r.sh 2>&1 | sed 's/^/   /'; echo "   rc=${PIPESTATUS[0]} current -> $(readlink /q/lc/current)"; echo "   nightly: $(ls -A /q/lc/nightly/deploy/prod | tr "\n" " ")"; echo IMMER > /q/lc/nightly/deploy/prod/.env; touch /q/lc/nightly/deploy/prod/.env.lock
done; done
