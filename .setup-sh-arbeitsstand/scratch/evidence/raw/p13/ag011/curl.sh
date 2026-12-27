# curl.sh: setup.sh nur über stdin, leerer Ordner, keine Datei daneben
for f in alt neu; do mkdir -p /leer; cd /leer; for a in "" "help" "--help" "help install" "help update"; do echo "## [$a]"; cat /k/$f.sh | bash -s -- $a; echo "rc=$?"; done > /$f.txt 2>&1; ls -A /leer; done
wc -l /alt.txt /neu.txt; cmp /alt.txt /neu.txt && echo GLEICH; grep -E '^(##|rc=)' /neu.txt; head -20 /neu.txt
echo "== leerer Stackpfad"; for f in alt neu; do ( eval "$(sed -n '/^deploy_prod_repo_root()/,/^}/p' /k/$f.sh)"; PROD_STACK_REL=""; echo "$f: $(deploy_prod_repo_root /opt/lancache-ng/deploy/prod)" ); done
