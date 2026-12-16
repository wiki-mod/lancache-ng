#!/bin/sh
# Probe 2: rc-service start zweimal auf einen Dienst mit supervisor=supervise-daemon (Image pc-setuphost-orc:3).
mkdir -p /run/openrc && touch /run/openrc/softlevel
cat > /etc/init.d/probe2-e0089 <<'X'
#!/sbin/openrc-run
description="probe2"
supervisor=supervise-daemon
command=/bin/sleep
command_args=300
X
chmod 0755 /etc/init.d/probe2-e0089
rc-service probe2-e0089 start; echo "start1 rc=$?"
rc-service probe2-e0089 start; echo "start2 rc=$?"
sleep 1
echo "Prozesse:"; ps -o pid,args 2>/dev/null || ps; echo "sleep 300 gezählt: $(ps -o args 2>/dev/null | grep -c "^/bin/sleep 300")"
rc-service probe2-e0089 status; echo "status rc=$?"
