mkdir -p /w; source /q/lib.sh; source /q/upshim.sh; install_missing_tools() { :; }; pause_convergence_until_exit() { :; }; generate_managed_secret() { echo neuesPasswort1; }
up() { mig; ( set -e; ensure_ui_password_hash $STACK/.env ) > /w/o 2>&1; r2=$?; echo "--- $1: rc=$rc/$r2 | vorher: $(grep -E '^(UI_AUTH[A-Z_]*|ALLOW_INSECURE_UI)=' /w/vor | tr '\n' ' ') | nachher: $(key 'UI_AUTH[A-Z_]*|ALLOW_INSECURE_UI') | $(strip < /w/o | tr '\n' ';')"; }
D="DHCP_MODE=off\n"
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD_HASH=\nALLOW_INSECURE_UI=true\n"; up "Zustand nach reset-sign-in"; cp $STACK/.env /w/vor; up "zweites Update"
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD_HASH=\n"; up "Benutzer ohne Hash, Schlüssel fehlt"
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD_HASH=\nALLOW_INSECURE_UI=false\n"; up "Benutzer ohne Hash, ausdrücklich false"
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD=geheim-klartext\nALLOW_INSECURE_UI=true\n"; up "echtes Klartextpasswort"
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD_HASH=JGFyZ29uMmlkJHY9MTk\nALLOW_INSECURE_UI=false\n"; up "echter Hash"
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD_HASH=CHANGE_ME\nALLOW_INSECURE_UI=true\n"; up "Platzhalter-Hash"
base "${D}"; up "Installation ohne Anmeldung"
echo "##### reset-sign-in mit altem Klartextschlüssel, dann Update"
DEFAULT_INSTALL_DIR=$STACK; resolve_stack_dir() { echo $STACK; }; stack_compose() { return 0; }
base "${D}UI_AUTH_USER=admin\nUI_AUTH_PASSWORD=alter-klartext\nUI_AUTH_PASSWORD_HASH=JGFyZ29uMmlkJHY9MTk\n"; ( set -e; cmd_reset_sign_in --yes $STACK ) > /w/o 2>&1; echo "reset rc=$? $(strip < /w/o | grep -vE "^$" | tail -1) | $(key 'UI_AUTH[A-Z_]*|ALLOW_INSECURE_UI')"; cp $STACK/.env /w/vor
stack_compose() { real_stack_compose "$@"; }; up "Update danach"
