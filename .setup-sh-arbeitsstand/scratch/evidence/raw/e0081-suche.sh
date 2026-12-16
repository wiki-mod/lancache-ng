# Suche C007 (E-0081) nach Reasoning-Commit 0e33f6f; Ausgabe e0081-suche.out
B=/opt/lancache_ng/scratch/setup.sh/baseline/setup.sh
SOT=/opt/lancache_ng/tmp/sot.yml
CI=/opt/lancache_ng/tmp/ci.sh.cur
RS=/opt/lancache_ng/tmp/lng.rs
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
export B SOT CI RS M
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
for f in yn_default prod_env_default env_or_sot_default shell_or_env_value ensure_default_install_dir runtime_defaults_list runtime_defaults_expand runtime_default_in sot_compose_env lancache_release_rows lancache_sot_read lancache_sot_value lancache_sot_list archive_compressor secondary_name_max load_script_dir_sot lancache_repo_file_text; do
  s "grep -nw -- '$f' \"\$B\" | grep -v '^[0-9]*:$f() [({]' | wc -l; grep -nw -- '$f' \"\$B\" | grep -v '^[0-9]*:$f() [({]' | cut -c1-110 | sed -n '1,12p'"
done
s 'grep -n -- "LANCACHE_SOT_TEXT\|RUNTIME_DEFAULTS_ROWS\|\bLANCACHE_SOT\b\|build-manifest" "$B" | cut -c1-140'
s 'grep -n -- "^lancache_repo_file_text() {" "$B"'
s 'grep -noE -- "lancache_sot_(value|list) [a-z_]+ [a-z_]+" "$B" | awk -F: "{print \$3}" | sort | uniq -c | sort -rn'
s 'grep -noE -- "@[A-Z_0-9]+@" "$B" | cut -c1-80 | sed -n "1,20p"'
s 'grep -n -- "awk .*[.]github\|<<< \"\$text\"\|<<< \"\$LANCACHE_SOT_TEXT\"" "$B" | cut -c1-140'
s 'awk -F= "/^  defaults:/{f=1;next} f&&/^  [a-z]/{exit} f&&/^    - /{k=substr(\$1,7); c[k]++} END{for(k in c) if(c[k]>1) print c[k], k}" "$SOT"'
s 'grep -n -- "^_ci_required_field() {\|^_ci_default_in() {\|^_ci_sot_[a-z_]*() {\|^_ci_runtime_defaults[a-z_]*() {\|@\[A-Za-z0-9_\]\|runtime_defaults_expand\|setup.sh.*runtime" "$CI" | cut -c1-150'
s 'grep -n -- "build-manifest" "$CI" | wc -l'
s 'grep -n -- "build-manifest\|runtime.defaults\|runtime_defaults\|fn expand\|@.*@" "$RS" | cut -c1-150 | sed -n "1,40p"'
s 'grep -n -- "archive_compressors\|DNS_SECONDARY_NAME_MAX\|state_dir_keys\|quickstart_volume_keys" "$RS" "$CI" | cut -c1-150'
s 'git -C "$M" grep -l -- "build-manifest" origin/current_dev | sed "s/^origin.current_dev://"'
s 'command -v yq; command -v python3; grep -n -- "yq\b\|python3\|ruby\b" "$B" | cut -c1-140'
s 'grep -n -- "Subcommand\|fn main\|\"sot\"\|\"config\" *=>\|args.get(1)" "$RS" | cut -c1-140 | sed -n "1,30p"'
