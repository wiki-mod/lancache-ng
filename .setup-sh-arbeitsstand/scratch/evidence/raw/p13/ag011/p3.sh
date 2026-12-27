f=$1; hol() { for n; do eval "$(sed -n "/^$n()/,/^[})]/p" "$f")"; done; }
hol docker_volume_exists list_has run_rollback rollback_is_over resume_convergence_at_exit check_dns_upstream_or_restore copy_volume_to_dir merge_retired_ui_settings adopt_quickstart_domains
die() { echo "DIE: $*"; exit 1; }; print_error() { echo "ERR: $*"; }; print_skip() { echo "SKIP: $*"; }; print_ok() { echo "OK: $*"; }; print_warn() { echo "WARN: $*"; }
keep_convergence_paused() { echo "TIMER bleibt aus"; CONVERGENCE_HINT=""; }; resume_convergence() { echo "TIMER wieder an"; }; list_items_into() { :; }
dns_upstream_is_live() { return 1; }; command_available() { :; }; compose_config_value() { echo vol; }; prod_env_default() { echo f; }; volume_file() { :; }; get_env_var() { :; }; path_manifest() { die "bis hierher"; }
echo "== Rückweg"; for art in gut fehler abbruch; do ( ROLLBACK_RUNS=0; trap 'resume_convergence_at_exit $?' EXIT
 rollback_env_keys() { case $art in gut) return 0;; fehler) return 1;; *) kill -TERM $BASHPID;; esac; }; trap 'exit 143' TERM
 check_dns_upstream_or_restore a b; echo "$art rc=$?" ); done
echo "== Volume"; for l in "vol" "x" "" F; do docker() { [ "$l" != F ] && printf '%s\n' "$l"; }; for k in "copy_volume_to_dir vol /d /r" "merge_retired_ui_settings a b merge" "adopt_quickstart_domains a b c"; do ( $k; echo "[$l] ${k%% *} rc=$?" ); done; done
