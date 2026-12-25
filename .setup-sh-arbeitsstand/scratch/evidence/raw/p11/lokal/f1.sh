# f1.sh <ip>: Fälle R12, R14, R17, R19, R20, R18, P7, R9 in einer laufenden Installation
S=/opt/lancache-ng/current/setup.sh E=/opt/lancache-ng/current/deploy/prod/.env ip=$1
f() { echo "=== $1"; shift; timeout 900 "$@" > /root/o 2>&1 < /dev/null; echo "rc $?"; sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' /root/o | tr '\r' '\n' | grep -vE '^\s*$|Pulling|Container .*(Running|Waiting|Healthy)|^\[\+\]' | uniq | tail -${N:-6}; }
g() { docker ps --filter health=healthy -q | wc -l; }
f "Hilfe" $S --help; N=2
for b in install update backup restore secondary update-ip configure-upstream-dns reset-sign-in debug reset-to-last-known-good-config create-logs-for-issue; do timeout 60 $S $b --help >/root/o 2>&1 </dev/null || echo "$b --help rc $?"; done; echo "Hilfen durch"
f "unbekannt" $S quatsch; N=6
f "R12 configure-upstream-dns ohne Terminal" $S configure-upstream-dns
bash /root/stand.sh > /root/a1; f "R14 backup --config" $S backup --config; N=4 f "R17 debug" $S debug; bash /root/stand.sh > /root/a2; diff /root/a1 /root/a2 && echo "Stand unverändert"
f "R17 create-logs-for-issue" $S create-logs-for-issue; A=$(grep -oE '/[^ ]+\.(tar\.gz|tgz|zip|txt)' /root/o | tail -1); echo "Archiv $A"
if [ -n "$A" ]; then mkdir -p /root/x && tar -xzf "$A" -C /root/x 2>/dev/null || cp "$A" /root/x/; for k in $(grep -oE '^[A-Z_]*(TOKEN|KEY|PASSWORD|SECRET|HASH)[A-Z_]*' $E); do v=$(sed -n "s/^$k=//p" $E | tr -d "'\""); [ ${#v} -ge 8 ] || continue; grep -rqF -- "$v" /root/x && echo "GEHEIMNIS $k im Archiv"; done; echo "Geheimnissuche fertig"; rm -r /root/x; fi
f "update (kein neuer Stand)" $S update; bash /root/stand.sh > /root/a3; diff /root/a1 /root/a3 && echo "Stand unverändert"; echo "gesund $(g)"
ls -la /opt/lancache-ng | tail -n +2 | awk '{print $1,$9,$10,$11}'
echo FERTIG
