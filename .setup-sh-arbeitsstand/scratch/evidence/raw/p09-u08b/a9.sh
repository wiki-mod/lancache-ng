source /q/j36lib.sh
install_missing_tools() { :; }
zeig() { ip -4 -o addr show dev dummy0 | awk '{print $4}' | tr '\n' ' '; }
a() { echo "--- $1"; shift; N=2 PHTTPS=$PH sec "$@"; echo "  Adressen: $(zeig)"; rm -f $STACK/.env; }
PH=""; zeig; echo
a "eigene Adresse am Host" --listen-ip 192.0.2.20
a "Adresse nicht am Host" --listen-ip 192.0.2.77
a "Loopback" --listen-ip 127.0.0.9
PH=192.0.2.21; a "HTTPS-Adresse nicht am Host" --listen-ip 192.0.2.20 --listen-ip-https 192.0.2.78
