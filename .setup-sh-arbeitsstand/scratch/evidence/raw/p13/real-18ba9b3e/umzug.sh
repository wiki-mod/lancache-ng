# umzug.sh: lokales Abbild von GitHub, in dem der Image-Commit den PR-Stand trägt; danach "git pull" des Kunden
set -e
B=65a77979ab56a56e8689450d8a84ea230d6a4e82; U=https://github.com/wiki-mod/lancache-ng.git
git clone -q --bare $U /srv/lng.git; cd /srv/lng.git; T=$(git rev-parse 'cld/1683-setup-sh-owners^{tree}')
C=$({ echo "tree $T"; echo "parent $(git rev-parse $B^1)"; echo "author probe <probe@localhost> 1798370000 +0000"; echo "committer probe <probe@localhost> 1798370000 +0000"; echo; echo "probe: PR-Stand"; } | git hash-object -t commit -w --stdin)
git replace $B $C; git update-ref refs/heads/current_dev $B
git config --system url.file:///srv/lng.git.insteadOf $U; git config --system --add remote.origin.fetch '+refs/replace/*:refs/replace/*'; git config --system --add safe.directory '*'
cd /opt/lancache-ng; git fetch -q origin '+refs/heads/*:refs/remotes/origin/*' '+refs/replace/*:refs/replace/*'; git checkout -q -B current_dev origin/current_dev
echo "Stand: $(git log --oneline -1) | $(wc -l < setup.sh) Zeilen"; git status -s | head
