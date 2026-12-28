#!/bin/bash
# probe16.sh <alt> <neu>: Update-Grund in 72 Zuständen gegen die Erwartung, Snapshot-Liste und Portmeldungen alt gegen neu
f() { local n; for n in "${@:2}"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&/^[})]$/{exit}' "$1"; done; }
schlecht=0
K='print_warn() { echo "W $*"; }; print_ok() { echo "O $*"; }; print_step() { echo "S $*"; }; print_error() { echo "E $*"; }; die() { echo "DIE $*"; exit 1; }
install_dir_is() { return 1; }; image_pin_fingerprints() { :; }; stack_container_drift() { :; }; _UPDATE_ENV_FILE=/tmp/e; want="" have=""
env_raw_assignments() { sed -n "s/^$1=//p" "$2" | grep .; true; }'
G=$(f "$2" trim_blanks bool_word secret_value_is_placeholder ui_password_missing update_pending_reasons get_env_var_x)
G+='
get_env_var() { sed -n "s/^$1=//p" "$2" | tail -1; }'
for u in '' admin; do for h in '' CHANGE_ME abc123; do for o in '' true 0 falsch; do for p in '' geheim CHANGE_ME; do
    printf 'UI_AUTH_USER=%s\nUI_AUTH_PASSWORD_HASH=%s\nALLOW_INSECURE_UI=%s\nUI_AUTH_PASSWORD=%s\n' "${u}" "${h}" "${o}" "${p}" > /tmp/e
    s="kein Grund"
    if [[ -n "${p}" ]]; then s="the Admin UI password is not hashed yet"
    elif [[ "${u}" = admin && "${h}" = CHANGE_ME ]]; then s="the Admin UI user has no password hash"
    elif [[ "${u}" = admin && -z "${h}" && "${o}" = falsch ]]; then s="ABBRUCH"
    elif [[ "${u}" = admin && -z "${h}" && "${o}" != true ]]; then s="the Admin UI user has no password hash"; fi
    rc=0; i=$(bash -c "${K}
${G}
update_pending_reasons /x stay" 2>/tmp/err) || rc=$?
    [[ "${rc}" = 0 ]] || i=ABBRUCH
    e=RICHTIG; [[ "${i:-kein Grund}" = "${s}" ]] || { e=FALSCH; schlecht=1; }
    echo "${e} | user=${u} hash=${h} offen=${o} klar=${p} | ${i:-kein Grund} | $(head -c 200 /tmp/err)"
done; done; done; done
v() { local x y e=GLEICH; x=$(bash -c "${K}
$2" 2>&1; echo "rc=$?"); y=$(bash -c "${K}
$3" 2>&1; echo "rc=$?"); [[ "${x}" = "${y}" ]] || { e=ANDERS; [[ "$1" = IPv6* ]] || schlecht=1; }; echo "${e} | $1 | $(tr '\n' '~' <<< "${x}")"; [[ "${e}" = GLEICH ]] || echo "    neu: $(tr '\n' '~' <<< "${y}")"; }
F='list_has lines_joined output_with_exit choose_snapshot'; A=$(f "$1" ${F}); B=$(f "$2" ${F})
for l in '5 1700000000' $'5 1700000000\n4 1600000000' '5 kaputt' ''; do for w in '' 5 9; do
    C="s='${w}'; choose_snapshot s $(printf '%q' "${l}") Titel keine unbekannt; echo \"s=\$s\""; v "Snapshot '${l//$'\n'/;}' Wahl '${w}'" "${A}
${C}" "${B}
${C}"; done; done
F='host_port _tcp_port_reachable _verify_healthz_endpoint'; A=$(f "$1" ${F}); B=$(f "$2" ${F})
for i in 127.0.0.1 ::1; do
    n=IPv4; [[ "${i}" != *:* ]] || n=IPv6
    v "${n} TCP ${i}" "${A}
_tcp_port_reachable ${i} 9" "${B}
_tcp_port_reachable ${i} 9"
    C="prod_env_default() { echo 80; }; service_container_id() { echo c; }; _proxy_container_publishes_port() { return 1; }; _tcp_port_reachable() { :; }; _verify_healthz_endpoint proxy ${i}"
    v "${n} Bindung ${i}" "${A}
${C}" "${B}
${C}"
done
exit "${schlecht}"
