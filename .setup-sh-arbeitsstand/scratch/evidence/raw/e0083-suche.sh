# C009 Suche S1/S4/S9/S10 in der Baseline-setup.sh (= origin/current_dev 3792157), nur lesend.
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe/setup.sh
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B
s 'grep -nE "^[a-z_0-9]+\(\) *[{(]" "$B" | grep -iE "env|config|setting|profile|pin|image_ref|secret|key" | grep -iE "set|write|put|store|save|persist|update|rewrite|replace|edit|patch|append|add|fill|ensure|migrate|rename|move|drop|remove|delete|unset|adopt|apply|commit|render|emit|generate|pin|record|normalize|reconcile|lock"'
s 'grep -nE "^(with_env_lock|write_file_atomically|set_env_key|set_env_assignment|rewrite_env_key|rewrite_env_key_locked|append_env_line|append_env_line_locked|validate_env_assignment|validate_env_value|env_value_is_safe|env_key_fill|env_key_or_old_name|drop_non_positive_env_key|warn_env_key_overridden|apply_env_change_gated|write_lancache_image_refs|set_compose_profiles|ensure_secret_env_key|get_or_generate_secret|render_initial_env|validate_initial_env)\(\)" "$B"'
s 'grep -nE "flock|exec [0-9]*\{?[a-z_]*\}?>|noclobber|\.lock\b|_lock\b" "$B"'
s 'grep -nE "sed -i" "$B"'
s 'grep -nE "(>>|>) *\"?\\$\{?(env_file|ENV_FILE|secondary_env_file|new_env|old_env|target|_UPDATE_ENV_FILE|deploy_env|existing_env_file|dest_env|tmp_env)" "$B"'
s 'grep -nE "\bmv\b.*(env|\.env)" "$B"'
for f in set_env_key set_env_assignment rewrite_env_key append_env_line with_env_lock write_file_atomically env_key_fill apply_env_change_gated drop_non_positive_env_key env_key_or_old_name; do
  s "grep -nwE \"$f\" \"\$B\" | grep -vE \"^[0-9]+:$f\\(\\)\" | wc -l; grep -nwE \"$f\" \"\$B\" | grep -vE \"^[0-9]+:$f\\(\\)\" | cut -c1-150 | head -60"
done
