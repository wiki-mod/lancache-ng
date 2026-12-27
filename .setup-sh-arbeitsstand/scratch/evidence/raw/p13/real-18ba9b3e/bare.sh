# bare.sh: lokaler Stand von GitHub im Testhost; current_dev = PR-Stand + 1 Testcommit
set -e
R=/opt/lancache-ng/nightly; git clone -q --bare $R /srv/lng.git; cd /srv/lng.git
H=$(git rev-parse cld/1683-setup-sh-owners); git branch -f current_dev $H
git worktree add -q /srv/w current_dev; cd /srv/w; echo '<!-- probe -->' >> README.md; git -c user.name=probe -c user.email=probe@localhost commit -qam "probe: code moves"; cd /; git -C /srv/lng.git worktree remove --force /srv/w
git config --system url./srv/lng.git.insteadOf https://github.com/wiki-mod/lancache-ng.git; git config --system --add safe.directory '*'
git -C $R fetch -q origin '+refs/heads/current_dev:refs/remotes/origin/current_dev'; git -C $R branch -f current_dev $H; git -C $R checkout -q current_dev; git -C $R branch -q -u origin/current_dev; git -C $R status -sb | head -2
