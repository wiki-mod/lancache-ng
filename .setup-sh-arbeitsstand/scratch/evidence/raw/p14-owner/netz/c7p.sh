# LAN aus zwei Netz-Namensräumen: hier 192.0.2.20, fremdes Gerät 192.0.2.50
mkdir -p /w; source /q/lib.sh
unshare -n sleep 300 & NS=$!; sleep 0.5
ip link set lo up; ip link add v0 type veth peer name v1; ip link set v1 netns $NS; ip addr add 192.0.2.20/24 dev v0; ip link set v0 up
nsenter -t $NS -n sh -c 'ip addr add 192.0.2.50/24 dev v1; ip link set v1 up'; sleep 1
cat > /w/e.sh <<'X'
source /q/lib.sh; set -e
install_packages() { shift; echo "PAKET $*" >> /w/log; [[ "$PK" != keins ]] || return 1; cp -a /q/apk/$PK/usr/lib/. /usr/lib/; cp /q/apk/$PK/usr/sbin/arping /usr/local/bin/arping; }
ip() { [[ "$1 $2" != "addr add" ]] || echo "IP $*" >> /w/log; command ip "$@"; }
WIZARD_INTROSPECT_MODE=${INTRO:-0}
if [[ $V = alt ]]; then for i in "$@"; do ensure_host_ipv4 "$i" 192.0.2.20; done; else ensure_host_ipv4 "${REF:-192.0.2.20}" "$@"; fi
echo WEITER
X
f() { # name paket ip
 echo "=== $1"; export PK=$2; : > /w/log; ip addr del 192.0.2.60/24 dev v0 2>/dev/null; ip addr del 192.0.2.50/24 dev v0 2>/dev/null; ip addr del 192.0.2.61/24 dev v0 2>/dev/null
 (sleep ${S:-6}; printf 'y\n'; sleep 1; printf 'y\n'; sleep 1) | timeout 20 script -qec "bash /w/e.sh $3" /dev/null 2>&1 | strip | grep -v '^$' | grep -v 'netplan\|interfaces:\|persistent'; echo "Protokoll: $(tr '\n' ';' < /w/log)"; echo "Adressen: $(ip -4 -o addr show dev v0 | awk '{printf "%s ",$4}')"; }
for host in apt-get dnf yum pacman apk; do host_package_manager() { echo $host; }; echo "Paket für arping mit $host: $(package_name_for_tool arping)"; done
for v in ipu hab; do rm -f /usr/local/bin/arping; hash -r
 f "$v: IP frei" $v 192.0.2.60; f "$v: IP gehört dem anderen Gerät" $v 192.0.2.50; f "$v: IP schon am Host" $v 192.0.2.20
 f "$v: zwei IPs, die zweite belegt" $v "192.0.2.60 192.0.2.50"; f "$v: zwei IPs, beide frei" $v "192.0.2.60 192.0.2.61"; f "$v: erste am Host, zweite frei" $v "192.0.2.20 192.0.2.60"
 REF="192.0.2.99 192.0.2.20" f "$v: Bezug: nur die zweite Adresse am Host" $v 192.0.2.60
 ip link set v0 down; f "$v: Link unten" $v 192.0.2.60; ip link set v0 up; sleep 1
 command -v arping; arping -V 2>&1 | head -1; done
rm -f /usr/local/bin/arping; f "Paket nicht installierbar" keins 192.0.2.60
rm -f /usr/local/bin/arping; INTRO=1; export INTRO; S=1 f "list-prompts" ipu 192.0.2.60
kill $NS
