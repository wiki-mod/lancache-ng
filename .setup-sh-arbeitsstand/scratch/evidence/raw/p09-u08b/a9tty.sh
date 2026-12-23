source /q/j36lib.sh
install_missing_tools() { :; }
strip2() { sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g'; }
cat > /w/t.sh <<'X'
source /q/lib.sh; source /q/secshim.sh; install_missing_tools() { :; }
[[ -z "${KEINLAN:-}" ]] || detect_lan_ip() { return 1; }
set -e; cmd_secondary --primary http://192.0.2.20:8080 --token t --name sec1 --listen-ip 192.0.2.77
X
declare -f sec > /dev/null; export PHTTPS="" LANCACHE_IMAGE_CHANNEL=nightly
t() { echo "--- $1"; : > /w/log; ANT="$2" timeout 60 python3 -I /r/ant.py env KEINLAN="$3" bash /w/t.sh > /w/o 2>&1; echo "rc=$?"; strip2 < /w/o | grep -E '✗|⚠|added|Add ' | cut -c1-200; echo "Protokoll: $(tr '\n' ';' < /w/log) Adressen: $(ip -4 -o addr show dev dummy0 | awk '{print $4}' | tr '\n' ' ')"; rm -f $STACK/.env; ip addr del 192.0.2.77/24 dev dummy0 2>/dev/null; }
t "Terminal, keine LAN-IP erkannt, Adresse fehlt" "" 1
t "Terminal, Antwort nein" "Add now=n" ""
t "Terminal, Antwort ja" "Add now=y" ""
