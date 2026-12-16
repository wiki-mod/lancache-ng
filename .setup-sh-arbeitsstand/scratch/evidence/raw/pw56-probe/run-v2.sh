set -uo pipefail
# Fremdes Gerät: eigener Netz-Namespace mit 192.0.2.50, über veth am selben Segment wie der Host (192.0.2.20/24)
ip netns add fremd
ip link add vhost type veth peer name vfremd
ip link set vfremd netns fremd
ip addr add 192.0.2.20/24 dev vhost; ip link set vhost up
ip -n fremd addr add 192.0.2.50/24 dev vfremd; ip -n fremd link set vfremd up; ip -n fremd link set lo up
sleep 1
echo "--- Gegenprobe: 192.0.2.50 antwortet im Segment (arping -D meldet Duplikat mit rc!=0):"
arping -D -c 2 -w 3 -I vhost 192.0.2.50 >/dev/null 2>&1; echo "arping -D rc=$?"
echo "--- Negativkontrolle: freie Adresse 192.0.2.51 (Erwartung rc=0):"
arping -D -c 2 -w 3 -I vhost 192.0.2.51 >/dev/null 2>&1; echo "arping -D rc=$?"
echo "--- setup.sh ensure_host_ipv4 192.0.2.50 192.0.2.20 (Enter = Vorgabe Y):"
cat > /tmp/t.sh <<'T'
WIZARD_INTROSPECT_MODE=0
source /p/funcs.sh
ensure_host_ipv4 192.0.2.50 192.0.2.20; echo "rc=$?"
T
(sleep 1; printf '\n') | script -qfec "bash /tmp/t.sh" /dev/null | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' 
echo "--- Adressen am Host:"; ip -4 -o addr show dev vhost | awk '{print $4}'
