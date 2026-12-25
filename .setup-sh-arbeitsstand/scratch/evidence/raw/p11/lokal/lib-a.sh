export PATH=$PATH:/usr/sbin; S=/opt/lancache-ng/current/setup.sh E=/opt/lancache-ng/current/deploy/prod/.env
f() { echo "=== $1"; shift; timeout 6000 "$@" > /root/o 2>&1 < /dev/null; echo "rc $?"; sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' /root/o | tr '\r' '\n' | grep -vE '^\s*$|Pulling|Pull|Download|Extract|Verify|Container .*(Running|Waiting|Healthy|Starting|Stopping)|^\[\+\]|^ [0-9a-f]{12} ' | uniq | tail -${N:-12}; }
g() { docker ps --filter health=healthy -q | wc -l; }
