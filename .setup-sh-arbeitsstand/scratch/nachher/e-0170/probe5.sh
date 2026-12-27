#!/bin/bash
# remove_root_checkout und drei Fehlerfunktionen; Fassung $1
awk '/^setup_command=/{exit} {print}' "$1" > /tmp/kopf.sh; set --; source /tmp/kopf.sh
LANCACHE_SOT_TEXT=$(cat /w/.github/yaml/build-manifest.yml)
write_top_setup_sh() { :; }; PROD_STACK_REL=deploy/prod
G=(git -c user.name=p -c user.email=p@p -c init.defaultBranch=m)
neu() { rm -rf /r /o.git; mkdir -p /r/services/ui/nginx /r/deploy/prod /r/cache; cd /r || exit; echo a > setup.sh; echo b > services/ui/nginx/x.conf; echo /services/ui/nginx/public_suffix_list.dat > .gitignore; "${G[@]}" init -q; "${G[@]}" add -A; "${G[@]}" commit -qm 1; git init -q --bare /o.git; git remote add origin /o.git; git push -q origin m; git fetch -q; echo data > cache/d; echo psl > services/ui/nginx/public_suffix_list.dat; cd /; }
z() { find /r -path /r/.git -prune -o -type f -print | sort | tr '\n' ' '; echo; }
echo "== sauber"; neu; ( remove_root_checkout /r "" ); echo "rc $?"; z
echo "== ohne PSL"; neu; rm /r/services/ui/nginx/public_suffix_list.dat; ( remove_root_checkout /r "" ); echo "rc $?"; z
echo "== eigene Datei daneben"; neu; echo mein > /r/services/ui/nginx/mein.conf; ( remove_root_checkout /r "" ); echo "rc $?"; z
echo "== geaendert"; neu; echo c > /r/setup.sh; ( remove_root_checkout /r "" ); echo "rc $?"; z
echo "== nicht gepusht"; neu; cd /r; echo c > n; "${G[@]}" add n; "${G[@]}" commit -qm 2; cd /; ( remove_root_checkout /r "" ); echo "rc $?"; z
echo "== PSL laden"; neu; ( curl() { while [ "$1" != -o ]; do shift; done; printf '%s\n' '// ===BEGIN ICANN DOMAINS===' '// ===END ICANN DOMAINS===' '// ===BEGIN PRIVATE DOMAINS===' '// ===END PRIVATE DOMAINS===' com > "$2"; }; install_missing_tools() { :; }; psl_file_is_valid() { [[ -s "$1" ]]; }; psl_backup() { :; }; ensure_public_suffix_list /r ); echo "rc $?"; head -c 30 /r/services/ui/nginx/public_suffix_list.dat; echo
echo "== print_host_addresses_failed"; ( print_host_addresses_failed 5 ); ( print_host_addresses_failed 5 warn ); ( print_host_addresses_failed 5 warn "Enter them below." )
echo "== manifest_mismatch_die"; ( manifest_mismatch_die "Kopie" $'a\nb\nc' $'a\nx\nc' ); echo "rc $?"; ( manifest_mismatch_die "Kopie" a $'a\nb' ); echo "rc $?"; ( manifest_mismatch_die "Kopie" $'a\nb' a ); echo "rc $?"; ( manifest_mismatch_die "Kopie" a a ); echo "rc $?"
echo "== die_convergence_kept_paused"; ( finish_gated_change 2 "zurueck" "festgefahren." /opt/x ); echo "rc $?"; ( finish_gated_change 1 "zurueck" "festgefahren." /opt/x ); echo "rc $?"; ( finish_gated_change 0 a b /opt/x ); echo "rc $?"
( run_rollback() { return 1; }; _UPDATE_ROLLBACK=(x); _UPDATE_ROLLBACK_DIR=/opt/x; rollback_stopped_update 0 ); echo "rc $?"
