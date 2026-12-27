#!/bin/bash
# What: runs the CI file checks on the PR worktree
# Why: a push must not be the first run of these checks
W=/opt/lancache_ng/worktree/1683_setup_sh_owners
G=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here/.git
O=/opt/lancache_ng/tmp/ci_vor_push
mkdir -p "${O:?}" || exit 1
rm -r -- "${O:?}/kopie" 2>/dev/null
mkdir "$O/kopie" || exit 1
# What: the checks run on a writable copy of the tracked files
# Why: ci-bats writes deploy/prod/.env
( cd "$W" && git ls-files -z | tar --null -T - -cf - ) | tar -xf - -C "$O/kopie" || exit 1
cp "$W/.git" "$O/kopie/.git" || exit 1
git -C "$W" diff --name-only 65a77979 > "$O/liste" || exit 1
docker run --rm --network none --memory 3g -v "$O/kopie":"$W" -v "$G":"$G":ro -v "$O/liste":/liste:ro -w "$W" \
    -e GITHUB_REPOSITORY=wiki-mod/lancache-ng -e CHANGED_FILES=/liste -e GIT_CONFIG_COUNT=1 \
    -e GIT_CONFIG_KEY_0=safe.directory -e GIT_CONFIG_VALUE_0='*' \
    6457440c39ff timeout 500 bash .github/scripts/ci.sh check all > "$O/ausgabe" 2>&1
rc=$?
grep -E '^\[CI-INFO-CHECK-0206\]|^check-all=|^not ok|^\[CI-ERROR|^setup.sh:' "$O/ausgabe" | cut -c1-250
rm -r -- "${O:?}/kopie"
echo "rc=$rc"
exit "$rc"
