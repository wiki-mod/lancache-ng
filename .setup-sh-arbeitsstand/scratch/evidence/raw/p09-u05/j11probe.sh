#!/bin/bash
# J-11 Funktionsprobe; $1 = setup.sh unter Test, $2 = Name
S="$1"
fx() { awk -v n="$1" '$0 ~ "^"n"\\(\\) \\{" {p=1} p {print} p && /^}/ {exit}' "$S"; }
{ grep '^die() ' "$S"; for f in git_tracked_changes require_clean_repo unpushed_commit sync_repo_to_code_ref channel_ref_commit; do fx "$f"; done; } > /w/fns.sh
grep -c '() {' /w/fns.sh
set -uo pipefail
export GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z
source /w/fns.sh
print_error() { echo "ERR: $*"; }
channel_follows_images() { return 1; }
pin_channel_stack() { :; }
g() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main "$@"; }
mk() { # frisches origin mit work: c1 -> c2, Tag v1 auf Seitenzweig
  rm -rf /w/o /w/c; g init -q /w/o; cd /w/o || exit
  echo 1 > f; g add f; g commit -qm c1; g branch work; g checkout -q work
  echo 2 > f; g commit -qam c2; g checkout -q -b side main; echo s > f; g commit -qam side; g tag v1; g checkout -q main; g branch -qD side
  g clone -q /w/o /w/c; cd /w/c || exit; g checkout -q -b work "$(git -C /w/o rev-parse work~1)"
}
show() { echo "   work=$(git -C /w/c rev-parse --short work 2>/dev/null) head=$(git -C /w/c rev-parse --short HEAD) L=$(git -C /w/c log --all --format=%s | grep -c '^L$')"; }
echo "== s1 lokaler Commit auf work, Ziel work"; mk; echo L > g; g add g; g commit -qm L; show
( sync_repo_to_code_ref /w/c work ) 2>&1 | sed 's/^/   /' | sed 's/[0-9a-f]\{40\}/<sha>/'; echo "   rc=${PIPESTATUS[0]}"; show
echo "== s2 kein lokaler Commit, work hinter origin"; mk; show
( sync_repo_to_code_ref /w/c work ) 2>&1 | sed 's/^/   /'; echo "   rc=${PIPESTATUS[0]}"; show
echo "== s3 keine lokale work-Branch"; mk; g checkout -q --detach; g branch -qD work; show
( sync_repo_to_code_ref /w/c work ) 2>&1 | sed 's/^/   /'; echo "   rc=${PIPESTATUS[0]}"; show
echo "== s4 HEAD auf Tag v1 (auf keiner Remote-Branch), Ziel work"; mk; g checkout -q --detach v1; show
( sync_repo_to_code_ref /w/c work ) 2>&1 | sed 's/^/   /'; echo "   rc=${PIPESTATUS[0]}"; show
echo "== s5 Ziel Tag v1, lokaler Commit auf work"; mk; echo L > g; g add g; g commit -qm L; show
( sync_repo_to_code_ref /w/c v1 ) 2>&1 | sed 's/^/   /'; echo "   rc=${PIPESTATUS[0]}"; show
echo "== s6 Owner fuer remove_root_checkout: HEAD --branches"; mk; unpushed_commit /w/c HEAD --branches; echo "   leer=[${UNPUSHED_COMMIT}]"; echo L > g; g add g; g commit -qm L; unpushed_commit /w/c HEAD --branches; echo "   L=[$(git -C /w/c log -1 --format=%s "${UNPUSHED_COMMIT}")]"
