#!/bin/sh
# Probe: OpenRC need-Kopplung. A braucht B (need). Was passiert mit A bei stop/start/restart von B?
for s in pb pa; do
  printf '#!/sbin/openrc-run\ndescription="%s"\nstart() { ebegin "%s start"; eend 0; }\nstop() { ebegin "%s stop"; eend 0; }\n' "$s" "$s" "$s" > /etc/init.d/probe-$s
  chmod 0755 /etc/init.d/probe-$s
done
printf 'depend() {\n\tneed probe-pb\n}\n' >> /etc/init.d/probe-pa
mkdir -p /run/openrc && touch /run/openrc/softlevel
st() { printf '%s: A=%s B=%s\n' "$1" "$(rc-service probe-pa status 2>&1 | sed 's/.*status: //')" "$(rc-service probe-pb status 2>&1 | sed 's/.*status: //')"; }
rc-service probe-pa start >/dev/null 2>&1; st "start A"
rc-service probe-pb restart >/dev/null 2>&1; st "restart B"
rc-service probe-pb stop >/dev/null 2>&1; st "stop B"
rc-service probe-pb start >/dev/null 2>&1; st "start B"
