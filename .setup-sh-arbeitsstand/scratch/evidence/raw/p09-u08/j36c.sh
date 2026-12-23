source /q/j36lib.sh
echo "##### Secondary ohne Terminal"
s() { occ "$2"; echo "--- $1"; shift 2; N=3 PHTTPS=$PH sec "$@"; rel; }
PH=""; s "frei" "" --listen-ip 192.0.2.31
s "--rotate, eigene Ports gehalten" "192.0.2.31 8081 tcp" --rotate --listen-ip 192.0.2.31; rm -f $STACK/.env
for c in "53 udp" "5300 tcp" "8081 tcp" "8083 tcp"; do s "192.0.2.31 $c belegt" "192.0.2.31 $c" --listen-ip 192.0.2.31; rm -f $STACK/.env; done
s "127.0.0.2:53/udp belegt (HTTPS aus)" "127.0.0.2 53 udp" --listen-ip 192.0.2.31; rm -f $STACK/.env
s "--listen-ip 127.0.0.2 (Adresse des HTTPS-aus-Binds)" "" --listen-ip 127.0.0.2; rm -f $STACK/.env
PH=192.0.2.21; s "HTTPS-IP frei" "" --listen-ip 192.0.2.31 --listen-ip-https 192.0.2.41; rm -f $STACK/.env
s "HTTPS-IP 53/tcp belegt" "192.0.2.41 53 tcp" --listen-ip 192.0.2.31 --listen-ip-https 192.0.2.41; rm -f $STACK/.env
echo "##### Install-Block"
awk '/^# What: (port 53 free on each used IP|every port free on each used IP)/{p=1} p{print} p&&/^fi$/{exit}' /p/repo/setup.sh > /w/inst.sh
inst() { occ "$2"; ( set -e; ENV_FILE=$STACK/.env INSTALL_DIR=$STACK WIZARD_INTROSPECT_MODE=0 HTTPS_ENABLED=0 IP_HTTP=192.0.2.40 IP_HTTPS=""; source /w/inst.sh ) > /w/o 2>&1 < /dev/null; echo "--- $1: rc=$? $(strip < /w/o | grep -E '✗' | tail -1)"; rel; }
inst "frei" ""; inst "80/tcp belegt" "192.0.2.40 80 tcp"; inst "127.0.0.1:8081 belegt" "127.0.0.1 8081 tcp"; inst "127.0.0.2:443 belegt" "127.0.0.2 443 tcp"
primenv ""; sed -i 's/192.0.2.20/192.0.2.40/' $STACK/.env; inst "Neuinstallation über laufenden eigenen Stack" "192.0.2.40 80 tcp"
echo "##### Bindung des Proxy-Containers (docker port)"
docker() { echo "$B"; }
for B in 192.0.2.20:80 0.0.0.0:80 "[::]:80" 192.0.2.21:80 "[::ffff:192.0.2.20]:80" 192.0.2.20:8080; do _proxy_container_publishes_port c 192.0.2.20 80; echo "$B rc=$?"; done
echo "Reste im TMPDIR: $(ls -A ${TMPDIR:-/tmp} | grep -c '^tmp')"
