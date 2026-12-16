#!/bin/sh
# Probe: Exit-Status von rc-service start/stop bei schon gestartetem bzw. gestopptem Dienst; rc-service status (3 = gestoppt).
printf '#!/sbin/openrc-run\ndescription="probe"\nstart() { ebegin "probe start"; eend 0; }\nstop() { ebegin "probe stop"; eend 0; }\n' > /etc/init.d/probe-e0088
chmod 0755 /etc/init.d/probe-e0088
mkdir -p /run/openrc && touch /run/openrc/softlevel
rc-service probe-e0088 status; echo "status0 rc=$?"
rc-service probe-e0088 start; echo "start1 rc=$?"
rc-service probe-e0088 start; echo "start2 rc=$?"
rc-service probe-e0088 status; echo "status1 rc=$?"
rc-service probe-e0088 stop; echo "stop1 rc=$?"
rc-service probe-e0088 stop; echo "stop2 rc=$?"
