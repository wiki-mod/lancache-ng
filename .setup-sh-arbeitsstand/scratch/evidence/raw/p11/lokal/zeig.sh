#!/bin/bash
# zeig.sh <vm> <name> <Zeilen> [Wartezeit]: wartet auf das Ende, zeigt Protokoll ohne Pull-Zeilen
for i in $(seq $((${4:-540}/5))); do timeout 20 bash s.sh $1 "grep -q ^rc /root/$2.rc" < /dev/null && break; sleep 5; done
timeout 30 bash s.sh $1 "cat /root/$2.rc; tail -c 60000 /root/$2.log" < /dev/null | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' | tr '\r' '\n' | grep -vE '^\s*$|Pulling|Pull complete|Waiting |Downloading|Extracting|Verifying|Download complete|Already exists|^ *[⠀-⣿]' | uniq | tail -$3
