# E-0079 Suche C005 (Suchplan Schritte 2–4); Baseline-setup.sh, SOT/ci.sh/lng.rs als Kopien von origin/current_dev
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
B=baseline/setup.sh; SOT=/opt/lancache_ng/tmp/sot.yml; CI=/opt/lancache_ng/tmp/ci.sh.cur; RS=/opt/lancache_ng/tmp/lng.rs
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here; export B SOT CI RS M
# Schritt 2: Aufrufer der 18 Elemente
for f in resolve_stack_dir_checked install_dir_is resolve_stack_dir stack_unit_install_dir deploy_prod_repo_root legacy_repo_root deploy_prod_repo_input_paths ensure_default_install_dir die_no_stack_found require_stack_env_file is_same_channel_install channel_code_dir CHANNEL_STACK_FILES channel_active_link is_channel_root_dir is_channel_layout_repo set_active_channel_dir own_secondary_dir; do
  s "grep -nw -- '$f' \"\$B\" | grep -v '^[0-9]*:$f() {' | wc -l; grep -nw -- '$f' \"\$B\" | grep -v '^[0-9]*:$f() {' | cut -c1-150"
done
# Schritt 2/3: Darstellungsformen von Pfadableitungen
s 'grep -n -- "/\.\./\.\.\|\.\./\.\./" "$B" | cut -c1-160'
s 'grep -n -- "%/\"\$PROD_STACK_REL\"\|%/\$PROD_STACK_REL\|/\$PROD_STACK_REL\|/\${PROD_STACK_REL}\|\$PROD_STACK_REL\b" "$B" | cut -c1-160'
s 'grep -n -- "realpath\|readlink\|pwd -P\|cd -P" "$B" | cut -c1-160'
s 'grep -n -- " -ef " "$B" | cut -c1-160'
s 'grep -n -- "DEFAULT_INSTALL_DIR\|LANCACHE_STATE_DIR" "$B" | cut -c1-160'
s 'grep -n -- "/current\b\|current/" "$B" | grep -v "^[0-9]*:\s*#" | cut -c1-160'
s 'grep -n -- "deploy/prod\|/opt/lancache-ng" "$B" | cut -c1-160'
s 'grep -n -- "WorkingDirectory\|working_dir\|--project-directory\|compose ls" "$B" | cut -c1-160'
s 'grep -n -- "PROD_COMPOSE%/\*\|\${PROD_COMPOSE%\|\$install_dir/docker-compose.yml\|/docker-compose.yml\" \]\]" "$B" | cut -c1-160'
s 'grep -n -- "DNS_REPLICATION_ROLE\|LISTEN_IP\" \"\$dir\|env_raw_assignments LISTEN_IP" "$B" | cut -c1-160'
s 'grep -n -- "rev-parse --show-toplevel" "$B"'
# Schritt 4: repositoryweit
s 'grep -n -- "LANCACHE_STATE_DIR\|compose_file\|DNS_REPLICATION_ROLE" "$SOT" | cut -c1-160'
s 'grep -n -- "LANCACHE_STATE_DIR\|/current\b\|deploy/prod\|working_dir\|WorkingDirectory\|PROD_STACK" "$RS" | cut -c1-160 | head -60'
s 'grep -n -- "LANCACHE_STATE_DIR\|deploy/prod\|/current\b\|\.\./\.\./" "$CI" | cut -c1-160 | head -40'
s 'git -C "$M" grep -n -- "\.\./\.\./" origin/current_dev -- deploy/prod/docker-compose.yml | cut -c1-160'
s 'git -C "$M" grep -n -- "WorkingDirectory\|/current\|LANCACHE_STATE_DIR" origin/current_dev -- "*.service" "*.timer" "*.initd" "deploy" "packaging" | cut -c1-160 | head -20'
s 'git -C "$M" grep -n -- "/opt/lancache-ng/current\|/opt/lancache-ng/latest\|deploy/prod" origin/current_dev -- README.md docs | cut -c1-160 | head -30'

# Nachtrag nach Schritt-1-Lesen: weitere Darstellungsformen
s 'grep -n -- "docker-compose.override\|\.env\.local docker\|(\.env \.env\.local" "$B" | cut -c1-160'
s 'grep -n -- "\[\[ -f \"\$env_file\" \]\] ||\|Missing \$env_file\|No \.env found" "$B" | cut -c1-160'
s 'grep -n -- "install_dir_is secondary" "$B" | cut -c1-160'
s 'grep -n -- "prod_env_default DNS_REPLICATION_ROLE" "$B" | cut -c1-160'
s 'grep -n -- "export .*DEFAULT_INSTALL_DIR\|DEFAULT_INSTALL_DIR=" "$B"; git -C "$M" grep -n DEFAULT_INSTALL_DIR origin/current_dev -- ":!setup.sh"'
s 'grep -n -B1 -A3 -- "LANCACHE_STATE_DIR=/opt/lancache-ng" "$SOT"'
s 'sed -n "10609,10614p" "$B"'
s 'grep -n -- "PROD_COMPOSE=\|PROD_STACK_REL=\|PROD_COMPOSE_REL=" "$B"'
