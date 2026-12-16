# Nachsuche C007 (E-0081); Ausgabe e0081-nachsuche.out
B=/opt/lancache_ng/scratch/setup.sh/baseline/setup.sh
SOT=/opt/lancache_ng/tmp/sot.yml
CI=/opt/lancache_ng/tmp/ci.sh.cur
RS=/opt/lancache_ng/tmp/lng.rs
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
export B SOT CI RS M
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
s 'grep -n -- "^_ci_fill() {\|CI_AT_KEY_RE=" "$CI"'
s 'n=$(grep -n "^_ci_fill() {" "$CI" | cut -d: -f1); sed -n "$((n-4)),$((n+45))p" "$CI"'
s 'n=$(grep -n "CI_AT_KEY_RE=" "$CI" | head -1 | cut -d: -f1); sed -n "$((n-3)),$((n+1))p" "$CI"'
s 'git -C "$M" show origin/current_dev:.github/scripts/ci.bats > /opt/lancache_ng/tmp/ci.bats.cur; grep -n -- "lancache_sot_read\|lancache_sot_list\|lancache_sot_value\|runtime_defaults_expand\|prod_env_default\|lancache_release_rows\|yq is not\|setup.sh.*SOT\|SOT.*setup.sh" /opt/lancache_ng/tmp/ci.bats.cur "$CI" | cut -c1-170'
s 'grep -noE -- "lancache_sot_(value|list) [a-z_]+ [a-z_]+" "$B" | cut -d: -f2 | sort | uniq -c | sort -rn'
s 'awk "/^  defaults:/{f=1;next} f&&/^  [a-z]/{exit} f&&/@[A-Za-z0-9_]+@/" "$SOT" | grep -c .'
s 'awk "/^  defaults:/{f=1;next} f&&/^  [a-z]/{exit} f" "$SOT" | grep -oE "@[A-Za-z0-9_]+@" | grep -vE "^@[A-Z][A-Z0-9_]*@$"'
s 'awk "/^  defaults:/{f=1;next} f&&/^  [a-z]/{exit} f&&/@[A-Z][A-Z0-9_]*@/{sub(/^ *- /,\"\"); print}" "$SOT" | cut -c1-110'
s 'grep -n -- "\[\|{" "$SOT" | grep -v "^ *[0-9]*: *#" | grep -E "^[0-9]+:  [a-z_]+: *\[|^[0-9]+:  [a-z_]+: *\{" | cut -c1-120'
s 'grep -nE -- "^  (compose_file|compose_keys|docker_daemon_json|docker_userland_proxy|gid|install_channel|install_lock_poll_seconds|install_lock_tries|promote_lock_ref|registry|tag_commit|tag_final|tag_prerelease):" "$SOT" | cut -c1-140'
s 'grep -nE -- "^  (secret_generators|state_dir_keys|quickstart_volume_keys|quickstart_path_keys|quickstart_bundle_copies|quickstart_volumes_kept|defaults|archive_compressors):" "$SOT"'
s 'grep -nE -- "^[a-z_]+:" "$SOT" | cut -c1-80'
s 'grep -n -- "fn load_defaults\|build-manifest\|DEFAULTS_BAKED\|baked\b\|env!(\|include_str!" "$RS" | cut -c1-150 | sed -n "1,25p"'
s 'grep -n -- "runtime.defaults\|RUNTIME_DEFAULTS\|LNG_DEFAULTS\|defaults blocklist" "$CI" /opt/lancache_ng/tmp/ci.bats.cur | cut -c1-160 | sed -n "1,30p"'
s 'git -C "$M" show origin/current_dev:.github/build-tools/Dockerfile | grep -n -- "build-manifest\|yq" | cut -c1-150'
s 'git -C "$M" grep -n -- "build-manifest\|BAKED\|defaults" origin/current_dev -- "services/*Dockerfile*" "**/Dockerfile" | cut -c1-170 | sed -n "1,20p"'
