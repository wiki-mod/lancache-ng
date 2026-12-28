#!/bin/bash
# probe15.sh <alt> <neu>: ensure_ui_password_hash in allen Zuständen, dazu neu: Grund für ein Update
f() { local n; for n in "${@:2}"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&/^[})]$/{exit}' "$1"; done; }
K='BOLD="" RESET=""; print_warn() { echo "W $*"; }; print_ok() { echo "O $*"; }; die() { echo "DIE $*"; exit 1; }
get_env_var() { sed -n "s/^$1=//p" "$2"; }; remove_env_key() { sed -i "/^$1=/d" "$2"; }; set_ui_password_hash() { echo "HASH fuer $2"; }; generate_managed_secret() { echo neu; }'
H='trim_blanks bool_word secret_value_is_placeholder env_key_has_usable_secret ensure_ui_password_hash print_new_ui_password ui_password_missing'
A=$(f "$1" ${H}); B=$(f "$2" ${H}); anders=0
for u in '' admin; do for h in '' CHANGE_ME abc123; do for o in '' true 0 falsch; do for p in '' geheim CHANGE_ME; do
    z="UI_AUTH_USER=${u}
UI_AUTH_PASSWORD_HASH=${h}
ALLOW_INSECURE_UI=${o}
UI_AUTH_PASSWORD=${p}"
    printf '%s\n' "${z}" > /tmp/e; x=$(bash -c "${K}
${A}
ensure_ui_password_hash /tmp/e" 2>&1; echo "rc=$?"; cat /tmp/e)
    printf '%s\n' "${z}" > /tmp/e; g=$(bash -c "${K}
${B}
! ui_password_missing /tmp/e || echo GRUND" 2>&1); y=$(bash -c "${K}
${B}
ensure_ui_password_hash /tmp/e" 2>&1; echo "rc=$?"; cat /tmp/e)
    e=GLEICH; [[ "${x}" = "${y}" ]] || { e=ANDERS; anders=1; }
    echo "${e} | user=${u} hash=${h} offen=${o} klar=${p} | Grund: ${g:-keiner} | ${y%%rc=*}" | tr '\n' '~'; echo
done; done; done; done
exit "${anders}"
