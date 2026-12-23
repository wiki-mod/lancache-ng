mkdir -p /w; cp -r /p/repo /w/r; cd /w/r; ip link set lo up; ip link add dummy0 type dummy; ip addr add 192.0.2.20/24 dev dummy0; ip link set dummy0 up; ip route add default via 192.0.2.1
h=$(find /w/r -type f | sort | xargs sha256sum | sha256sum)
bash setup.sh list-prompts 2>&1 | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' ; echo "rc=${PIPESTATUS[0]}"
[[ "$h" = "$(find /w/r -type f | sort | xargs sha256sum | sha256sum)" ]] && echo "keine Datei geändert"; ip -4 -o addr show dev dummy0 | awk '{print $4}'
