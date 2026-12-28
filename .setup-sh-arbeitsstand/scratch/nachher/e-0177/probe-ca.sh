#!/bin/bash
# probe-ca.sh: migrate_legacy_ca, Ziel ohne Zertifikat, aber mit anderem Schlüssel; dazu Normalfälle
S=/v/setup.sh
f() { local n; for n in "$@"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&/^[})]$/{exit}' "$S"; done; }
eval "$(f migrate_legacy_ca copy_with_attributes)"
die() { echo "DIE $*"; exit 1; }; print_ok() { echo "OK $*"; }; print_warn() { echo "W $*"; }; print_error() { echo "E $*"; }; remove_empty_dirs_up() { :; }; install_missing_tools() { :; }; tool_usable() { command -v "$1"; }
prod_state_dir_for_key() { echo /z/ca; }; prod_env_default() { case $1 in CA_CERT_FILE) echo ca.crt;; CA_KEY_FILE) echo ca.key;; CA_SERIAL_FILE) echo ca.srl;; esac; }
lauf() { rm -rf /z /a; mkdir -p /z/ca /a; echo alt-crt > /a/ca.crt; echo alt-key > /a/ca.key; echo 01 > /a/ca.srl; eval "$2"; echo "== $1"; ( migrate_legacy_ca /a /z/.env 1 ) 2>&1; echo "rc=$?"; (cd /z/ca && grep -H . -- *); echo "alter Ort: $(ls /a | tr '\n' ' ')"; }
lauf "Ziel leer" :
lauf "Ziel schon gleich" 'cp /a/* /z/ca/'
lauf "Ziel hat andere vollständige CA" 'echo neu-crt > /z/ca/ca.crt; echo neu-key > /z/ca/ca.key'
lauf "Ziel hat nur anderen Schlüssel" 'echo neu-key > /z/ca/ca.key'
echo "== zweiter Lauf danach"; ( migrate_legacy_ca /a /z/.env 1 ) 2>&1; echo "rc=$?"
