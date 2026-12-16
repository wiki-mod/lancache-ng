# C008 Suche (nach Reasoning-Commit 5d25d44): Leser, Wertprüfungen, .env.local, Rust read_file/effective, Compose-Leser
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
RS=/opt/lancache_ng/tmp/lng.rs
CI=/opt/lancache_ng/tmp/ci.sh.cur
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S RS CI M
s 'for f in env_raw_assignments env_file_keys get_env_var _compose_parse_env_value env_or_sot_default shell_or_env_value note_env_overrides require_env_value_for_update stack_env_context runtime_env_file_for_install_dir require_stack_env_file env_keys_snapshot lancache_image_refs_in_env; do printf "%s %s\n" "$f" "$(grep -cw -- "$f" "$B")"; done'
s 'grep -nE "die \"[^\"]*\b[A-Z][A-Z0-9_]{3,}\b[^\"]*(must|invalid|Invalid|one of|is no |not a |no longer|positive|whole number|required|is empty)" "$B" | cut -c1-170'
s 'grep -nE "print_warn \"[^\"]*\b[A-Z][A-Z0-9_]{3,}\b[^\"]*(must|invalid|Invalid|one of|is no |not a |positive|removed)" "$B" | cut -c1-170'
s 'grep -noE "ask_checked [A-Z][A-Z0-9_]+ .* (is_[a-z_0-9]+|uint_in_range[^\"]*|[a-z_]+_check)" "$B" | sed -E "s/ \"[^\"]*\"//g" | cut -c1-150'
s 'grep -nE "^(is_[a-z0-9_]+|[a-z_]+_valid[a-z_]*|validate_[a-z_]+|require_[a-z_]+)\(\) \{" "$B"'
s 'grep -n "\.env\.local\|env.local\|\.local\b" "$B" | cut -c1-150 | sed -n "1,40p"'
s 'grep -c "\.local" "$B"'
s 'git -C "$M" grep -n "\.env\.local\|env\.local" origin/current_dev -- . ":!setup.sh" | cut -c1-170 | sed -n "1,40p"'
s 'grep -n "fn read_file\|fn read_raw\|fn line_entry\|\.local\|LOCAL" "$RS" | cut -c1-150 | sed -n "1,30p"'
s 'grep -n "config --environment\|config --variables\|--env-file\|env_file:" "$B" | cut -c1-160'
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml | grep -n "env_file\|\.env" | cut -c1-160'
s 'grep -n "CHANGE_ME\|placeholder" "$B" | cut -c1-150'
