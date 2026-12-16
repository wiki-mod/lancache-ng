#!/usr/bin/env bash
# E-0078 Suche C004: alle Suchbefehle mit vollständiger Ausgabe und rc.
# Aufruf: bash e0078-suche.sh <baseline/setup.sh> <main-checkout> <sot.yml> <ci.sh> <lng.rs>
set -u
B="${1:?baseline}" M="${2:?main checkout}" S="${3:?sot}" C="${4:?ci.sh}" R="${5:?lng.rs}"
s() { printf '\n$ %s\n' "$1"; bash -c "$1"; printf '[rc=%s]\n' "$?"; }
printf 'origin/current_dev: %s\n' "$(git -C "$M" rev-parse origin/current_dev)"
# Schritt 2: alle git-Aufrufe (ohne Kommentarzeilen) und Aufrufer der C004-Funktionen.
s "grep -nE '(^|[^_[:alnum:]-])git( |\$)' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
for f in git_tracked_changes require_clean_repo sync_repo_to_code_ref channel_ref_commit resolve_setup_bootstrap_ref \
         config_prod_edited_files lancache_channel_source_branches lancache_channel_branches is_channel_branch \
         lancache_channel_branch_words lancache_channel_code_ref pin_channel_stack channel_stack_commit \
         checkout_branch_name clone_code checkout_own_branch checkout_head channel_checkout_target \
         ensure_channel_checkout channel_code_checkout install_repo_follow_channel remove_root_checkout \
         update_repo_and_resume lancache_repo_file_text exec_setup_sh export_update_resume_state \
         switch_channel_dir_and_resume channel_follows_images set_active_channel_dir channel_code_dir channel_active_link; do
    s "grep -nE '(^|[^_[:alnum:]])${f}([^_[:alnum:]]|\$)' '$B' | grep -vE '^[0-9]+:${f}\\(\\) *[{(]'"
done
# Schritt 3: Literale.
s "grep -nE 'LANCACHE_REPO_URL|LANCACHE_ARCHIVE_REF|LANCACHE_SETUP_GIT_REF|github\\.com|raw\\.githubusercontent|codeload|/archive/|\\.tar\\.gz' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
s "grep -nwE 'master|current_dev' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
s "grep -nE 'refs/heads|refs/remotes|refs/tags|FETCH_HEAD|symbolic-ref|rev-parse|merge-base|rev-list|ls-remote|ls-files|status --porcelain|diff --name-only|diff --quiet' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
s "grep -nE '\\.git\\b' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
# Schritt 4: repositoryweit.
for p in 'LANCACHE_REPO_URL' 'LANCACHE_SETUP_GIT_REF' 'LANCACHE_ARCHIVE_REF' 'Format:%' 'export-subst' 'raw\.githubusercontent' \
         'source_ref' 'curl -fsSL' 'setup\.sh \| ?(sudo )?bash|\| ?sudo bash|\| ?bash'; do
    s "git -C '$M' grep -nE '$p' origin/current_dev -- . | cut -c1-240"
done
s "git -C '$M' show origin/current_dev:.gitattributes"
s "grep -nE '^release:|^  channels:|source_ref|former|stack_pointer|^  [a-z_]+:' '$S' | awk -F: '\$1>=2400 && \$1<=2700' | head -80"
s "grep -nE 'source_ref|channel_branch|_ci_release_|current_dev|LANCACHE_REPO_URL' '$C' | cut -c1-200 | head -60"
s "grep -nE 'source_ref|current_dev|\"master\"|git (clone|fetch|checkout)|LANCACHE_REPO|channel' '$R' | cut -c1-200 | head -60"
