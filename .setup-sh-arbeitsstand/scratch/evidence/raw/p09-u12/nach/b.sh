. /p/lib.sh; mkdir -p /q
echo "=== Rueckweg: Archiv einer migrierten neuen .env, Restore mit alt"
for lage in rolle flachdaten; do
 lab_new neu; { env_std; printf 'UI_BIND_IP=192.0.2.20\nCACHE_MAX_GB=50\nNOTIZ=behalten\n'; } > $D/.env
 if [[ $lage = flachdaten ]]; then rm -r /opt/lancache-ng/pdns; mkdir /opt/lancache-ng/pdns; echo flach > /opt/lancache-ng/pdns/pdns.sqlite3; fi
 mig; schl $D/.env > /q/n.env; pfade > /q/n.pf; cfg | sed /KEA_CTRL/d > /q/n.cfg
 s backup $D > /dev/null; cp /var/backups/lancache-ng/*.tar.* /q/n.tar.zst
 lab_new alt; { env_std; echo ANDERS=1; } > $D/.env; rm -r /opt/lancache-ng/pdns; touch /w/running
 ZEILEN=1; echo "-- $lage: $(s restore /q/n.tar.zst $D | cut -c1-110)"; schl $D/.env > /q/a.env; pfade > /q/a.pf; cfg | sed /KEA_CTRL/d > /q/a.cfg
 echo "fehlend im Archiv: $(for k in CACHE_DIR DHCP_MODE UI_BIND_IP PDNS_DIR; do grep -q ^$k= /q/n.env || printf '%s ' $k; done)"
 echo "Schluessel:"; diff /q/n.env /q/a.env | grep '^[-+][A-Z]'; echo "Pfade:"; diff /q/n.pf /q/a.pf && echo gleich; echo "Compose ($(wc -l < /q/a.cfg) Zeilen):"; diff /q/n.cfg /q/a.cfg | grep '^[-+] '; find /opt/lancache-ng/pdns -type f; done
echo "=== J-29: Restore in einen anderen Ordner, alter Pfad in .env.local"
for F in alt neu; do lab_new $F; env_std > $D/.env; printf "CACHE_DIR=$D/cache\nLOG_QUERIES=1\n" > $D/.env.local; s backup $D >/dev/null; cp /var/backups/lancache-ng/*.tar.* /q/o.tar.zst; h=$(sha256sum < $D/.env.local)
 cp -a /opt/lancache-ng/nightly /opt/lancache-ng/latest; N=/opt/lancache-ng/latest/deploy/prod; rm $N/.env $N/.env.local; ZEILEN=30; s restore /q/o.tar.zst $N > /w/r; echo "-- $F $(head -1 /w/r)"; grep -E 'old path' /w/r; echo "   .env.local gleich: $([[ $(sha256sum < $N/.env.local) = "$h" ]] && echo ja || echo NEIN)"; done
echo "=== J-29/J-27: schreibende Befehle"
stub='ask_checked() { printf -v "$1" %s 192.0.2.21; }; confirm() { :; }; choose_bind_ip() { :; }; ensure_host_ipv4() { :; }; assert_prebuilt_image_platform_supported() { :; }; pause_convergence_until_exit() { :; }; prompt_dns_upstream() { DNS_UPSTREAM_SERVERS=192.0.2.1; DNS_UPSTREAM_ZONES=; DNS_UPSTREAM_UNSIGNED_ZONES=; }; prompt_dns_local_reverse_zones() { DNS_LOCAL_REVERSE_ZONES=1; }; check_dns_upstream_or_restore() { :; }; apply_env_change_gated() { local e=$3 p; shift 5; for p; do set_env_key "${p%%=*}" "${p#*=}" "$e"; done; };'
for F in alt neu; do for c in "cmd_update_ip $D" "cmd_configure_upstream_dns $D" "cmd_reset_sign_in --yes $D"; do for l in beide allein; do lab_new $F; env_std > $D/.env; if [[ $l = beide ]]; then printf 'LOG_QUERIES=1\nIP_SSL=192.0.2.30\n' > $D/.env.local; else mv $D/.env $D/.env.local; fi; h=$(sha256sum 2>/dev/null < $D/.env.local)
 f "$stub $c" > /w/o; echo "-- $F ${c%% *} $l rc=$?: $(ls -A $D | tr '\n' ' ') $( [[ $l = allein ]] || { [[ $(sha256sum < $D/.env.local) = "$h" ]] && echo .env.local gleich || echo GEAENDERT; })"; grep '✗' /w/o; grep -E '^(IP_HTTP|DNS_UPSTREAM_SERVERS|ALLOW_INSECURE_UI)=' $D/.env | tr '\n' ' '; echo; done; done; done
