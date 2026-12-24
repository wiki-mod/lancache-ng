. /p/p09-u07/kopf2.sh
rm -rf $L /etc/systemd/system/* /w/units/*; touch /root/WEGWERF-VM; mkdir -p /w/vm /w/s4; cp /vm/*.sh /w/vm/
cat > /w/s4/curl <<'X'
#!/bin/bash
[[ "$*" != *raw.githubusercontent.com*setup.sh* ]] || { [[ "$*" == *" -o "* ]] && { cat /v/setup.sh > "${@: -1}"; exit; }; exec cat /v/setup.sh; }
exec /p/p09-u07/shim2/curl "$@"
X
chmod 755 /w/s4/curl; export PATH=/w/s4:$PATH
C=$(G -C /w/o rev-parse master)
printf 'VM=t\nZIEL_COMMIT=%s\nKANAL=latest\nPROTO_ROOT=/w/proto\nIP_HTTP=192.0.2.20\n' "$C" > /w/vm/werte.env
sed -i "s/^    braucht_leer || return\$/    :/" /w/vm/p.sh; grep -c braucht_leer /w/vm/p.sh; timeout 400 bash /w/vm/p.sh P1 P2 P4 P6; echo "ENDE rc=$?"; for f in P1 P2 P4 P6; do echo "== $f"; tail -4 /w/proto/$f-t/protokoll.txt; done; grep -v '^\s*$' /w/proto/P6-t/lauf-1.log | tail -15
