#!/bin/bash
# Baut je Abschnitt den Baum des PR-Zweigs (nur Index, keine Commits). Lauf im Worktree setup_sh_pr.
# Die Arbeitskopie ist frisch: git worktree add -b cld/setup-sh-pr ../setup_sh_pr origin/current_dev
cd /opt/lancache_ng/worktree/setup_sh_pr || exit
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/current_dev)" ] && [ -z "$(git status --porcelain)" ] || { echo "nicht frisch"; exit 1; }
while read -r name rest; do for c in $rest; do
  git -c user.name=claude-scratch -c user.email=scratch@localhost cherry-pick -n "$c" > /opt/lancache_ng/tmp/pick.txt 2>&1
  git rm -rqf --ignore-unmatch .setup-sh-arbeitsstand
  u=$(git diff --name-only --diff-filter=U)
  if [ -n "$u" ]; then echo "KONFLIKT $name $c: $u ($(grep -c '^<<<<<<<' setup.sh))"; exit 1; fi
done; echo "$name $(git write-tree) $(wc -l < setup.sh)"; done < /opt/lancache_ng/scratch/setup.sh/evidence/raw/p09-pr/abschnitte.txt
