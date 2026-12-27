# alt2.sh: alte Installation (Vorgänger der Basis); Image-Commit liefert den PR-Stand mit /neu.sh
set -e
cd /opt/lancache-ng/nightly; B=65a77979ab56a56e8689450d8a84ea230d6a4e82; P=18ba9b3e05d579b94627be208d7ccc100d6d9ff3
git replace -d $B >/dev/null 2>&1 || true; git checkout -q -f current_dev; git reset -q --hard $P; cp /neu.sh setup.sh; git add setup.sh; T=$(git write-tree); A=$(git rev-parse $B^1); git reset -q --hard $A
{ echo "tree $T"; echo "parent $A"; git show -s --format='author probe <probe@localhost> %at +0000%ncommitter probe <probe@localhost> %ct +0000' $P; echo; echo "probe: PR-Stand"; } > /c; git replace $B $(git hash-object -t commit -w /c)
rm -f /opt/lancache-ng/setup.sh; systemctl enable -q --now lancache-converge.timer
echo "alt: $(wc -l < setup.sh) Zeilen; Ziel: $(git show $B:setup.sh | wc -l); Timer $(systemctl is-active lancache-converge.timer)/$(systemctl is-enabled lancache-converge.timer)"
