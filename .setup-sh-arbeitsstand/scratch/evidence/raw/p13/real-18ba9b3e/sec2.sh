# sec.sh <protokoll> <weitere Argumente für setup.sh secondary>
L=$1; shift; B=cld/1683-setup-sh-owners
T=$(docker exec setupsh-primary sed -n 's/^SECONDARY_REGISTRATION_TOKEN=//p' /opt/lancache-ng/current/deploy/prod/.env); T="${T//[\"\']/}"
timeout 570 python3 -I fahrer.py setupsh-neu $L "curl -fsSL https://raw.githubusercontent.com/wiki-mod/lancache-ng/$B/setup.sh | (cd /root; sudo BASH_ENV=/cov/env LANCACHE_SETUP_GIT_REF=$B bash -s -- secondary $*)" 'from nightly anyway=y' '^Registration token='"$T" '^Release channel=nightly' '^Name of this secondary=dns2' '^Primary Admin-UI URL .*\[\]=http://10.77.0.10:8080'
T="$T" python3 -I -c 'import os,sys
p=sys.argv[1]; d=open(p,"rb").read(); t=os.environ["T"].encode(); assert t
open(p,"wb").write(d.replace(t,b"<token>"))' $L
sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' $L | tr '\r' '\n' | grep -aE '✓|✗|⚠|↷|▶|FAHRER|\? |\]:|: $|rror' | grep -avE 'Get:|liberror' | cut -c1-300 | uniq | tail -70
