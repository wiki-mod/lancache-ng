#!/usr/bin/env bash
# Spiegelt den committeten Scratch-Stand von setup.sh in den Review-Branch
# cld/setup-sh-konsolidierung (Ordner .setup-sh-arbeitsstand/), committet und pusht.
# Aufruf: bash scripts/arbeitsstand_sync.sh "<Anlass>"
set -euo pipefail
anlass="${1:?Anlass fehlt}"
root=/opt/lancache_ng
scratch="${root:?}/scratch/setup.sh"
wt="${root:?}/worktree/setup_sh_konsolidierung"
ziel="${wt:?}/.setup-sh-arbeitsstand"
cd "${wt:?}"
[[ "$(git branch --show-current)" == cld/setup-sh-konsolidierung ]] || { echo "falscher Branch" >&2; exit 1; }
rm -r -- "${ziel:?}/scratch" "${ziel:?}/werkzeuge" 2>/dev/null || true
mkdir -p "${ziel:?}/scratch" "${ziel:?}/werkzeuge/arbeit" "${ziel:?}/werkzeuge/proben"
git -C "${scratch:?}" archive HEAD | tar -x -C "${ziel:?}/scratch"
find "${scratch:?}/.arbeit" -maxdepth 1 -type f \( -name '*.py' -o -name '*.sh' \) -size -200k \
    -exec cp -p -t "${ziel:?}/werkzeuge/arbeit" {} +
for d in "${root:?}"/tmp/rw42 "${root:?}"/tmp/v91; do
    [[ -d "$d" ]] || continue
    mkdir -p "${ziel:?}/werkzeuge/proben/${d##*/}"
    find "$d" -maxdepth 1 -type f -name '*.sh' ! -name 'lib.sh' ! -name 'funcs.sh' -size -200k \
        -exec cp -p -t "${ziel:?}/werkzeuge/proben/${d##*/}" {} +
done
cp -p "${root:?}/scripts/arbeitsstand_sync.sh" "${ziel:?}/werkzeuge/"
git add -A -- .setup-sh-arbeitsstand
if git diff --cached --quiet; then echo "keine Änderung"; else
    git -c user.name=claude-scratch -c user.email=scratch@localhost commit -q \
        -m "CLD-$(date +%s) work state: ${anlass} (scratch $(git -C "${scratch:?}" rev-parse --short HEAD))"
fi
git push -q -u origin cld/setup-sh-konsolidierung
git fetch -q origin cld/setup-sh-konsolidierung
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/cld/setup-sh-konsolidierung)" ]] && echo "Remote = $(git rev-parse --short HEAD)"
