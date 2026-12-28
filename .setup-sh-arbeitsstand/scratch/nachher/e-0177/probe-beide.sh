#!/bin/bash
# probe-beide.sh: Verdachtspunkte an alter (basis) und heutiger Fassung, echte Funktionen, Umgebung nachgestellt
set -uo pipefail; export LC_ALL=C
[ "$1" = basis ] && set -e
S=/v/$1.sh
f() { local n; for n in "$@"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&(/^[})]$/||/^[a-z_]+\(\) *\{.*\}$/){exit}' "$S"; done; }
eval "$(f secret_value_is_placeholder trim_blanks migrate_legacy_ca psl_backup psl_backup_list http_post_json curl_user_config list_items_into)"
die() { echo "DIE $*"; exit 1; }; print_ok() { echo "OK $*"; }; print_warn() { echo "W $*"; }; print_error() { echo "E $*"; }; remove_empty_dirs_up() { :; }
copy_with_attributes() { cp -p -- "$2" "$3"; }; prod_state_dir_for_key() { echo /z/ca; }
prod_env_default() { case $1 in CA_CERT_FILE) echo ca.crt;; CA_KEY_FILE) echo ca.key;; CA_SERIAL_FILE) echo ca.srl;; NGINX_PSL_FILE) echo p.dat;; NGINX_PSL_BACKUP_KEEP) echo "${KEEP}";; esac; }
psl_backup_dir() { echo /z/psl; }; write_file_atomically() { local t=$1; shift 3; "$@" > "$t"; }
echo "######## $1"
echo "== Platzhalter"; for v in Sommer_here meine-Welt-here your_dog lancache_top_secret Winter2026 change_me; do if secret_value_is_placeholder "$v"; then echo "$v: Platzhalter"; else echo "$v: echt"; fi; done
echo "== CA: Ziel hat nur anderen Schlüssel"; rm -rf /z /a; mkdir -p /z/ca /a; echo alt-crt > /a/ca.crt; echo alt-key > /a/ca.key; echo neu-key > /z/ca/ca.key; ( migrate_legacy_ca /a /z/.env 1 ) 2>&1 | tail -1 || true; (cd /z/ca && grep -H . ./*)
for KEEP in 3 drei; do echo "== PSL-Sicherungen, KEEP=${KEEP}"; rm -rf /z/psl; mkdir -p /z/psl; for i in 1 2 3; do echo $i | gzip > /z/psl/alt$i.gz; done; echo neu > /z/neu; ( psl_backup /z/neu ) 2>&1 | tail -1 || true; echo "danach: $(ls /z/psl | wc -l) Dateien"; done
echo "== Server nimmt an und antwortet nicht"; command -v nc > /dev/null && { (nc -l -p 9999 > /dev/null 2>&1 &) ; sleep 1; b= c=; export -f http_post_json curl_user_config; SECONDS=0; rc=0; timeout 20 bash -c 'b= c=; http_post_json b c http://127.0.0.1:9999/ "{}"' || rc=$?; echo "nach ${SECONDS}s rc=${rc} (124 = von der Probe abgebrochen)"; } || echo "nc fehlt"
