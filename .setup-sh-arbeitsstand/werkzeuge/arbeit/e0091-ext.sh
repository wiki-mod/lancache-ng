#!/bin/bash
# S4/S5 E-0091: lng.rs, Compose, CI, README zu Netz (nur lesend, Stand 37921576)
set -u
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
R=37921576e8fef2ac73365dc2116e254d421c20f8
O=/opt/lancache_ng/scratch/setup.sh/evidence/raw
L=/opt/lancache_ng/tmp/lng.rs
{
echo "## lng.rs: Adress-, Routen-, Port- und Erreichbarkeitslogik (grep, Stand $R, byte-gleich)"
grep -n -E 'route get|ip -4|"ip"|getifaddrs|local_ip|ss -|"ss"|bind_ip|detect_lan|TcpListener::bind|UdpSocket::bind|AddrInUse|in use|port_holders|free_bind' "$L" | cut -c1-220
} > "$O/e0091-ext-lng.txt"
{
echo "## Repo (Stand $R)"
for spec in "deploy/prod/docker-compose.yml 150 170" "deploy/prod/docker-compose.yml 230 250" "deploy/prod/docker-compose.yml 320 345" ".github/scripts/ci.sh 15445 15475"; do
  set -- $spec
  echo "### $1 $2-$3"
  git -C "$M" show "$R:$1" | awk -v a="$2" -v b="$3" 'NR>=a && NR<=b {print NR": "$0}'
done
echo "### README: Netz-, IP- und Port-Stellen (grep)"
git -C "$M" show "$R:README.md" | grep -n -i -E 'update-ip|second (lan )?ip|bind ip|port 53|already in use|ip addr add|netplan|listen-ip' | cut -c1-200
} > "$O/e0091-ext-repo.txt"
