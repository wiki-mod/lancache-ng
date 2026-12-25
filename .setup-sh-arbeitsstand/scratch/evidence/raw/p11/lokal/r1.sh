#!/bin/bash
# r1.sh <vm> <ip> <name> <Befehl nach bash -s --> [Muster=Antwort...]: Lauf über die Pipe, im Hintergrund der VM
v=$1 ip=$2 n=$3 b=$4; shift 4
U=https://raw.githubusercontent.com/wiki-mod/lancache-ng/cld/setup-sh-pr/setup.sh
q=$(printf ' %q' '[Cc]hannel \[nightly=nightly' 'from nightly anyway=y' "Server IP=$ip" "$@")
timeout 30 bash s.sh $v "nohup python3 /root/drive.py /root/$n.log 'curl -fsSL $U | LANCACHE_SETUP_GIT_REF=cld/setup-sh-pr bash -s -- $b' $q > /root/$n.rc 2>&1 < /dev/null &" < /dev/null
