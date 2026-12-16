# Nachsuche C006 (E-0080), Ausgabe e0080-nachsuche.out
B=/opt/lancache_ng/scratch/setup.sh/baseline/setup.sh
SOT=/opt/lancache_ng/tmp/sot.yml
CI=/opt/lancache_ng/tmp/ci.sh.cur
RS=/opt/lancache_ng/tmp/lng.rs
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
export B SOT CI RS M
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
s 'grep -n -- "STATE_SUBDIR_\|- LANCACHE_STATE_DIR=\|DNS_REPLICATION_ROLE\|- UI_DATA_DIR=\|SNAPSHOT_DIR=" "$SOT" | cut -c1-160'
s 'grep -n -- "SYSLOG_NG_LOG_DIR\|CACHEHAMSTER_DATA_DIR\|PDNS_FILTER_STATE_DIR\|NTP_DATA_DIR\|CA_DIR\b" "$SOT" | cut -c1-160'
s 'sed -n "19320,19370p" "$CI"'
s 'grep -n -- "prod_state\|STATE_SUBDIR\|LANCACHE_STATE_DIR" "$CI" | cut -c1-160'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml > /opt/lancache_ng/tmp/compose.yml && grep -n -- "SYSLOG_NG\|CACHE_DIR\|proxy-cache\|driver_opts\|device:\|create_host_path\|^volumes:\|bind:" /opt/lancache_ng/tmp/compose.yml'
s 'grep -n -- "SYSLOG_NG_LOG_DIR\|NTP_DATA_DIR\|CACHEHAMSTER_DATA_DIR\|PDNS_FILTER_STATE_DIR" "$B" | cut -c1-160'
s 'grep -n -- "^ask_checked() {\|^ask() {\|^confirm_flag() {\|WIZARD_PRESET\|LANCACHE_SETUP_ANSWER\|_from_env\b" "$B" | cut -c1-160'
s 'grep -n -- "/primary\|role_sub\|STATE_ROLE\|replication_role\|secondary/" "$RS" | cut -c1-160 | head -30'
s 'grep -n -- "SYSLOG_NG_LOG_DIR\|syslog.ng.*log_dir\|LOG_ROOT" "$RS" | cut -c1-160 | head -20'
s 'git -C "$M" grep -n -- "LANCACHE_STATE_DIR\|state_dir_keys\|STATE_SUBDIR" origin/current_dev -- . ":!setup.sh" ":!**/lng.rs" | cut -c1-170 | head -60'
s 'grep -n -- "^[[:space:]]*source \|^[[:space:]]*\. \|set -a\|set -o allexport" "$B"'
s 'awk "NR>=5357 && NR<=5532 && /(^|[^_a-z])(return|exit)([^_a-z]|\$)/" "$B" | grep -v "|| exit \\\$?\|die "'
s 'for n in 3114 3882 6466 7905; do awk -v n=$n "NR<=n && /^[a-z_]+\\(\\) *[({]/ {l=NR\": \"\$0} END{print n\" in \"l}" "$B"; done'
s 'grep -n -- "_ci_state_keys() {\|_ci_sot_compose_env() {" "$CI"'
s 'grep -c -- "@LANCACHE_STATE_DIR@" "$SOT"'
s 'grep -c -- ":-/\|:-\\\$" /opt/lancache_ng/tmp/compose.yml'
s 'grep -c -- "/primary\|role_sub\|STATE_ROLE\|replication_role\|secondary/" "$RS"'
s 'sed -n "11205,11208p" "$B"'
s 'grep -n -- ":-/\|:-\\$" /opt/lancache_ng/tmp/compose.yml | cut -c1-120'
s 'grep -n -- "perform_stack_update_flow\b\|^cmd_update() \|^    update) \|^    update)" "$B" | cut -c1-140'
s 'grep -n -- "chown" "$B" | cut -c1-120'
