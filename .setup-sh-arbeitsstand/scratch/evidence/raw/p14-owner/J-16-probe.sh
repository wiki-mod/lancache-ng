# Probe J-16: Regel und Abbruch in Basis und neuem Stand
die() { echo "DIE: $*"; exit 1; }
for t in alt neu; do
  unset -f is_valid_ipv4 require_lan_ip require_separate_lan_ips
  eval "$(sed -n '/^is_valid_ipv4()/,/^}/p;/^require_lan_ip()/,/^}/p;/^require_separate_lan_ips()/,/^}/p' /$t.sh)"
  for v in 192.0.2.1 0.0.0.0 255.255.255.255 256.1.1.1 192.0.2.01 192.0.2 fd00::1 '' ' 192.0.2.1' name; do
    is_valid_ipv4 "$v"; r=$?
    echo "$t '$v' Regel=$r $(require_separate_lan_ips "$v" 192.0.2.9; echo "rc=$?")" | tr '\n' ' '; echo
  done
done
echo "neu, ohne HTTPS: $(require_lan_ip fd00::1)"
echo "neu, Secondary: $(require_lan_ip 1.2.3 --listen-ip)"
