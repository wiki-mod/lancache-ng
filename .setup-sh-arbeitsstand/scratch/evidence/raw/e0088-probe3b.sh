#!/bin/sh
# Probe 3b: wie Probe 3, aber A und B im Runlevel default; nach restart B Status von A bis zu 10 s abfragen; danach stop B, start B.
for s in pb pa; do
  printf '#!/sbin/openrc-run\ndescription="%s"\nstart() { ebegin "%s start"; eend 0; }\nstop() { ebegin "%s stop"; eend 0; }\n' "$s" "$s" "$s" > /etc/init.d/probe-$s
  chmod 0755 /etc/init.d/probe-$s
done
printf 'depend() {\n\tneed probe-pb\n}\n' >> /etc/init.d/probe-pa
mkdir -p /run/openrc && touch /run/openrc/softlevel && printf 'default\n' > /run/openrc/softlevel
rc-update add probe-pb default >/dev/null 2>&1; rc-update add probe-pa default >/dev/null 2>&1
a() { rc-service probe-pa status 2>&1 | sed 's/.*status: //'; }
st() { printf '%s: A=%s B=%s\n' "$1" "$(a)" "$(rc-service probe-pb status 2>&1 | sed 's/.*status: //')"; }
rc-service probe-pa start >/dev/null 2>&1; st "start A"
rc-service probe-pb restart >/dev/null 2>&1; st "restart B sofort"
i=0; while [ "$i" -lt 10 ] && [ "$(a)" = starting ]; do sleep 1; i=$((i+1)); done; st "restart B nach ${i} s"
rc-service probe-pb stop >/dev/null 2>&1; st "stop B"
rc-service probe-pb start >/dev/null 2>&1; st "start B"
sleep 2; st "start B nach 2 s"
