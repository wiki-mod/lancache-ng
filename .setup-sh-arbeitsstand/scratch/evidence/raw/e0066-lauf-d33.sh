set -euo pipefail
print_step() { printf "\n${BOLD}${CYAN}▶ %s${RESET}\n" "$*"; }
print_ok()   { printf "  ${GREEN}✓${RESET} %s\n" "$*"; }
print_warn() { printf "  ${YELLOW}⚠${RESET} %s\n" "$*"; }
print_error(){ printf "  ${RED}✗${RESET} %s\n" "$*" >&2; }
print_skip() { printf "  ${YELLOW}↷${RESET} SKIP: %s\n" "$*" >&2; }
die()        { print_error "$*"; exit 1; }
git_tracked_changes() {
    git -C "$1" status --porcelain --untracked-files=no -- . "${@:2}" \
        || die "Failed to read the git status of $1 (exit $?)."
}
require_clean_repo() {
    local repo_dir="$1" changes
    changes=$(git_tracked_changes "$repo_dir") || exit $?
    [[ -z "$changes" ]] \
        || die "Existing repository at $repo_dir has local changes. Clean it first or remove $repo_dir, then rerun setup.sh."
}
W=$(mktemp -d "${TMPDIR:?}/e0066.XXXXXX")
export GIT_AUTHOR_NAME=p GIT_AUTHOR_EMAIL=p@localhost GIT_COMMITTER_NAME=p GIT_COMMITTER_EMAIL=p@localhost
git init -q -b nightly "$W/src" && git -C "$W/src" commit -q --allow-empty -m base
git clone -q --bare "$W/src" "$W/origin.git"
git clone -q -b nightly "$W/origin.git" "$W/co"
git -C "$W/co" commit -q --allow-empty -m "local work"
local_commit=$(git -C "$W/co" rev-parse HEAD)
printf 'tracked changes: [%s]\n' "$(git_tracked_changes "$W/co")"
require_clean_repo "$W/co" && echo "require_clean_repo: passes"
printf 'commits on no remote (remove_root_checkout 7584): [%s]\n' "$(git -C "$W/co" rev-list --max-count=1 HEAD --branches --not --remotes | cut -c1-12)"
commit=$(git -C "$W/co" rev-parse origin/nightly)
git -C "$W/co" checkout -q -B nightly "$commit"   # form of sync_repo_to_code_ref 3509
printf 'branches containing the local commit after checkout -B: [%s]\n' "$(git -C "$W/co" branch --contains "$local_commit" | paste -sd ' ')"
rm -rf -- "${W:?}"
