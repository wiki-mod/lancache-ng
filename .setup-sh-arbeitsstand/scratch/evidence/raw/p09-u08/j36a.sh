source /q/j36lib.sh
echo "##### update-ip auf 192.0.2.40"
uip "alles frei" "" "192.0.2.40|y" "" ""
for c in "53 udp" "53 tcp" "5300 tcp" "5300 udp" "80 tcp" "443 tcp" "123 udp" "5514 udp" "8080 tcp"; do uip "192.0.2.40 $c belegt" "192.0.2.40 $c" "192.0.2.40|y" "" ""; done
