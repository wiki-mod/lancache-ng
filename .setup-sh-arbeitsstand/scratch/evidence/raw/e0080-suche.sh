# E-0080 Suche C006 (Schritte 2–4); grep-rc sichtbar, Leerzeichen am Zeilenende entfernt
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
B=baseline/setup.sh; SOT=/opt/lancache_ng/tmp/sot.yml; CI=/opt/lancache_ng/tmp/ci.sh.cur; RS=/opt/lancache_ng/tmp/lng.rs
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here; export B SOT CI RS M
# Schritt 2: Aufrufer der Elemente
for f in legacy_state_path legacy_state_root_has_known_children legacy_dir_or_default set_optional_env_path_override_if_needed install_state_root stack_env_context prod_state_subdir prod_state_keys quickstart_volume_dirs prod_state_dir_for_key prod_state_role_sub LEGACY_STATE_ROOT LEGACY_STATE_CHILDREN LEGACY_PDNS_SUBDIR STATE_ROOT_DEFAULT; do
  s "grep -nw -- '$f' \"\$B\" | grep -v '^[0-9]*:$f() {' | cut -c1-150"
done
# Schritt 3: Darstellungsformen in setup.sh
s 'grep -n -- "state_dir_keys\|quickstart_volume_keys\|STATE_ROLE_KEYS\|_SUBDIR\b\|_subdir=" "$B" | cut -c1-150'
s 'grep -n -- "\$LANCACHE_STATE_DIR/\|\${LANCACHE_STATE_DIR}/\|\$state/\|\$state_dir/\|\$state_root/" "$B" | cut -c1-150'
s 'grep -n -- "/srv/lancache\|pdns-standard\|LEGACY_" "$B" | cut -c1-150'
s 'grep -n -- "mkdir -p\|install -d\|chown \|chmod \|chgrp " "$B" | cut -c1-150'
s 'grep -n -- "is_absolute_path\|== /\*\|= /\*\|\^/" "$B" | cut -c1-150'
s 'grep -n -- "volume_dir\|Mountpoint" "$B" | cut -c1-150'
s 'grep -nE -- "(CACHE|KEA_DATA|NTP_DATA|PDNS|CA|SYSLOG_NG_LOG|UI_DATA|STATUS|RETENTION_STATE|SERVICES_API|RUN)_DIR" "$B" | cut -c1-150'
# Schritt 4: repositoryweit
s 'grep -n -A12 -- "^  state_dir_keys:\|^  quickstart_volume_keys:" "$SOT" | cut -c1-150'
s 'grep -n -- "_SUBDIR=\|STATE_ROLE_KEYS\|@LANCACHE_STATE_DIR@" "$SOT" | cut -c1-150'
s 'git -C "$M" grep -n -- "_DIR}" origin/current_dev -- deploy/prod/docker-compose.yml | cut -c1-150 | head -40'
s 'git -C "$M" grep -n -- "LANCACHE_STATE_DIR\|:-/\|:-\$" origin/current_dev -- deploy/prod/docker-compose.yml | cut -c1-150 | head -20'
s 'grep -n -- "state_dir_keys\|STATE_ROLE_KEYS\|_SUBDIR\|role_sub\|/primary\|/secondary/" "$RS" | cut -c1-150 | head -40'
s 'grep -n -- "CACHE_DIR\|KEA_DATA_DIR\|NTP_DATA_DIR\|PDNS_DIR" "$RS" | cut -c1-150 | head -30'
s 'grep -n -- "create_dir_all\|set_permissions\|chown" "$RS" | cut -c1-150 | head -30'
s 'grep -n -- "state_dir_keys\|STATE_ROLE_KEYS\|_SUBDIR\|/srv/lancache\|quickstart_volume_keys" "$CI" | cut -c1-150 | head -30'
s 'git -C "$M" grep -n -- "/srv/lancache\|pdns-standard" origin/current_dev | cut -c1-150 | head -20'
s 'git -C "$M" grep -n -- "/opt/lancache-ng/cache\|data directory\|Data folder" origin/current_dev -- README.md docs | cut -c1-150 | head -20'
