#!/bin/sh
# Probe: rc-service start auf einen bereits gestarteten Dienst (OpenRC im Image pc-setuphost-orc:3).
# Zählt, wie oft start() läuft; entspricht der Stack-Unit, deren start() compose up -d wäre.
mkdir -p /run/openrc && touch /run/openrc/softlevel
cat > /etc/init.d/probe-e0089 <<'X'
#!/sbin/openrc-run
description="probe"
start() { echo run >> /tmp/probe-e0089.count; return 0; }
stop() { return 0; }
X
chmod 0755 /etc/init.d/probe-e0089
rc-service probe-e0089 start; echo "start1 rc=$?"
rc-service probe-e0089 start; echo "start2 rc=$?"
echo "start() lief $(wc -l < /tmp/probe-e0089.count) mal"
rc-service probe-e0089 restart; echo "restart rc=$?"
echo "nach restart: start() lief $(wc -l < /tmp/probe-e0089.count) mal"
