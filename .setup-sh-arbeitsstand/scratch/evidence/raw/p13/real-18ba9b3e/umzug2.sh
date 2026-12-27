# umzug2.sh: der Image-Commit trägt den PR-Stand mit /neu.sh; der Kunde zieht ihn erneut
set -e
B=65a77979ab56a56e8689450d8a84ea230d6a4e82; export GIT_WORK_TREE=/srv/w2 GIT_INDEX_FILE=/srv/i2; mkdir -p /srv/w2; cd /srv/lng.git; export GIT_DIR=/srv/lng.git
git read-tree $B; h=$(git hash-object -w /neu.sh); git update-index --cacheinfo 100755,$h,setup.sh; T=$(git write-tree)
C=$({ echo "tree $T"; echo "parent $(GIT_NO_REPLACE_OBJECTS=1 git rev-parse $B^1)"; echo "author probe <probe@localhost> 1798371000 +0000"; echo "committer probe <probe@localhost> 1798371000 +0000"; echo; echo "probe: PR-Stand 2"; } | git hash-object -t commit -w --stdin)
git replace -f $B $C; unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
cd /opt/lancache-ng; git fetch -q origin '+refs/replace/*:refs/replace/*'; git checkout -q -f current_dev -- .; git reset -q; echo "$(git log --oneline -1) $(cmp setup.sh /neu.sh && echo setup.sh neu)"; git status -s; command -v dig || echo "kein dig"
