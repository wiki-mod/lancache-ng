mkdir -p /w; source /q/lib.sh; source /q/upshim.sh
echo "##### J-37 Schalterwörter: neue Leser"
if declare -F bool_word >/dev/null; then for v in 1 true YES On '' 0 false no OFF 2 maybe ' 1 '; do ( r=$(bool_word K "$v"); echo "[$v] -> ${r:-Abbruch}" ) 2>&1 | strip; done; else echo "kein bool_word"; fi
echo "##### J-37 HTTPS_ENABLED=true / AUTO_UPDATE_ENABLED=yes in der Migration"
for v in 1 true yes 0 maybe; do base "DHCP_MODE=off\nIP_HTTPS=192.0.2.21\n"; sed -i "s/^HTTPS_ENABLED=.*/HTTPS_ENABLED=$v/" $STACK/.env; mig; echo "[$v] rc=$rc $(key 'HTTPS_ENABLED|IP_HTTPS') $(grep ✗ /w/o2)"; done
echo "##### J-30 UI_BIND_IP, DHCP_PROXY_CUSTOM_OPTIONS in der Migration"
for v in '' 192.0.2.20 127.0.0.1; do base "DHCP_MODE=off\nUI_BIND_IP=$v\n"; mig; echo "[$v] rc=$rc nachher: $(key UI_BIND_IP) $(grep ✗ /w/o2)"; done
base "DHCP_MODE=off\nDHCP_PROXY_CUSTOM_OPTIONS=dhcp-option-pxe=6,1\n"; mig; echo "eigener Wert: rc=$rc nachher: $(key DHCP_PROXY_CUSTOM_OPTIONS)"
echo "##### J-28 PDNS_DIR"
for c in 'gesetzt, fremd|/srv/p' 'flach|/w/st/pdns' 'Vorgabe mit Rolle|/w/st/pdns/primary'; do for fl in leer flach; do rm -rf /w/st; mkdir -p /w/st/pdns; [[ $fl = flach ]] && touch /w/st/pdns/pdns.sqlite3; base "DHCP_MODE=off\nLANCACHE_STATE_DIR=/w/st\nPDNS_DIR=${c#*|}\n"; vor=$(prod_state_dir_for_key PDNS_DIR $STACK/.env); mig; echo "${c%|*} / Bestand $fl: rc=$rc nachher: $(key PDNS_DIR) | wirksam vorher $vor nachher $(prod_state_dir_for_key PDNS_DIR $STACK/.env) $(grep ✗ /w/o2)"; done; done
echo "##### J-09 Plattform"
eval "$(sed -n '/^assert_prebuilt_image_platform_supported() {/,/^}/p' /p/repo/setup.sh)"
for m in x86_64 aarch64 armv7l riscv64; do ( uname() { echo $m; }; dpkg() { return 1; }; docker() { echo $m; }; assert_prebuilt_image_platform_supported ) > /w/o 2>&1; echo "$m rc=$? $(strip < /w/o | grep ✗)"; done
echo "##### BF-017 Farbe je Ausgabekanal"
source /w/repo/fns.sh
script -qec 'bash -c "source /w/repo/fns.sh; print_error E; print_ok O" 2>/w/err' /dev/null > /w/out; echo "stderr in Datei: $(cat -v /w/err) | stdout Terminal: $(tr -d '\r' < /w/out | cat -v)"
script -qec 'bash -c "source /w/repo/fns.sh; print_error E; print_ok O" >/w/out' /dev/null > /w/err; echo "stdout in Datei: $(cat -v /w/out) | stderr Terminal: $(tr -d '\r' < /w/err | cat -v)"
