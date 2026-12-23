. /fx.sh
for f in alt neu; do rm -rf /q; mkdir -p /q/d /q/z; cd /q/d
 { grep '^die() ' /p/$f/setup.sh; fx /p/$f/setup.sh copy_with_attributes; } > /q/fn.sh; print_error() { echo "ERR $*"; }; . /q/fn.sh
 echo '{"a":1}' > daemon.json; chmod 640 daemon.json; chown 12:34 daemon.json; touch -d 2026-01-02T03:04:05.5 daemon.json; echo x > admin.env; ln -s daemon.json link.json
 if [[ $f = neu ]]; then k=(copy_with_attributes --content); else k=(copy_with_attributes); fi
 echo "== $f: ${k[*]}"
 "${k[@]}" daemon.json daemon.json.bak; "${k[@]}" admin.env admin.env.merged; "${k[@]}" link.json link.json.bak
 echo "-- gleiche Groesse und Zeit, anderer Inhalt:"; echo '{"a":2}' > daemon.json; touch -d 2026-01-02T03:04:05.5 daemon.json; "${k[@]}" daemon.json daemon.json.bak; cat daemon.json.bak
 echo "-- Aufrufart Sicherung/Restore (Datei, Link, Ordner):"; copy_with_attributes /q/d/daemon.json /q/z/neu/daemon.json; copy_with_attributes /q/d/link.json /q/z/link.json; copy_with_attributes /q/d /q/z/ordner
 (cd /q; find d z -printf '   %p %m %U:%G %TY-%Tm-%Td %l\n' | sort); "${k[@]}" fehlt fehlt.bak; echo "   fehlende Quelle rc=$?"
done
