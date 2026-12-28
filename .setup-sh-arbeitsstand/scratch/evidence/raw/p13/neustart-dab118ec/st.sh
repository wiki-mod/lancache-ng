echo "IPs: $(ip -4 -br addr show eth0)"
echo "Stack-Dienst: $(systemctl is-active lancache.service), Timer: $(systemctl is-active lancache-converge.timer)"
docker ps -a --format '{{.Names}} | {{.Status}}'
echo "DNS auf .10: $(dig +short +time=2 +tries=1 @10.77.0.10 lancache.steamcontent.com 2>&1 | tail -1)"
echo "DNS auf .11: $(dig +short +time=2 +tries=1 @10.77.0.11 lancache.steamcontent.com 2>&1 | tail -1)"
echo "Proxy auf .10: $(curl -s -m 3 -o /dev/null -w '%{http_code}' http://10.77.0.10/healthz)"
journalctl -b -u docker -u lancache --no-pager 2>/dev/null | grep -iE 'cannot assign|failed to bind|failed to start container' | tail -4 | cut -c1-260
