#!/bin/sh
# Probe: Exit-Status von rc-update add/del bei bereits vorhandenem bzw. fehlendem Eintrag (OpenRC im Image pc-setuphost-orc:3).
printf '#!/sbin/openrc-run\ndescription="probe"\n' > /etc/init.d/probe-e0088 && chmod 0755 /etc/init.d/probe-e0088
rc-update --version 2>&1 | head -1
rc-update add probe-e0088 default; echo "add1 rc=$?"
rc-update add probe-e0088 default; echo "add2 rc=$?"
rc-update del probe-e0088 default; echo "del1 rc=$?"
rc-update del probe-e0088 default; echo "del2 rc=$?"
