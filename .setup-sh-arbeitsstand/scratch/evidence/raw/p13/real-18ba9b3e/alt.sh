# alt.sh: HEAD = Vorgänger der Basis mit altem setup.sh; der Image-Commit liefert den PR-Stand
set -e
cd /opt/lancache-ng/nightly; B=65a77979ab56a56e8689450d8a84ea230d6a4e82; P=$(git rev-parse 18ba9b3e05d579b94627be208d7ccc100d6d9ff3)
git replace -d $B 2>/dev/null || true; A=$(git rev-parse $B^1); git checkout -q -f current_dev; git reset -q --hard $A
N=$(git show -s --format='tree %T' $P); { echo "$N"; echo "parent $A"; git show -s --format='author probe <probe@localhost> %at +0000%ncommitter probe <probe@localhost> %ct +0000' $P; echo; echo "probe: PR-Stand"; } > /c; C=$(git hash-object -t commit -w /c); git replace $B $C
echo "alt: $(git log --oneline -1)"; echo "alt gleich Basis: $(git diff --stat $A 65a77979^{tree} 2>/dev/null | tail -1)"; echo "Ziel: $(git log --oneline -1 $B)"; wc -l < setup.sh; git show $B:setup.sh | wc -l
