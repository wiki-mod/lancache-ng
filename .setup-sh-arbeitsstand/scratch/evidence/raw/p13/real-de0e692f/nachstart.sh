# nachstart.sh <restore-protokoll>: fuehrt genau die ausgegebenen Startbefehle aus und prueft danach
sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' $1 | tr '\r' '\n' | grep -aE '^ +(sudo )?(systemctl|rc-service) .*start|Not started' > start.txt; cat start.txt
grep -aoE '(systemctl|rc-service) .*' start.txt > start.cmd; docker cp -q start.cmd setupsh-neu:/start.cmd
[ -z "$IPS" ] || docker exec setupsh-neu sh -c "for i in $IPS; do ip addr add \$i/24 dev eth0; done"
docker exec setupsh-neu sh -c 'sh -e /start.cmd; echo "Startbefehle Exit $?"; for i in $(seq 60); do n=$(docker ps -q --filter health=healthy | wc -l); a=$(docker ps -aq | wc -l); [ "$n" = "$a" ] && [ "$a" -gt 0 ] && break; sleep 2; done; docker ps -a --format "{{.Names}} {{.Status}}"; for u in lancache.service lancache-converge.timer lancache-auto-update.timer; do echo "$u $(systemctl is-enabled $u) $(systemctl is-active $u)"; done'
