# Funktionen von setup.sh ohne Hauptteil laden
awk '/^setup_command="\$\{1:-\}"/{exit} {print}' /p/repo/setup.sh > /w/repo-fns.sh
mkdir -p /w/repo && cp -r /p/repo/. /w/repo/ && mv /w/repo-fns.sh /w/repo/fns.sh
source /w/repo/fns.sh
SCRIPT_DIR=/w/repo; DEFAULT_INSTALL_DIR=/w/repo; setup_command=secondary; load_script_dir_sot
set +e
strip() { sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g'; }
