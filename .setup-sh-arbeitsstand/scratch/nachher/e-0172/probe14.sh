#!/bin/bash
# probe14.sh <alt> <neu>: D1 bis D7, alte gegen neue Fassung
f() { local n; for n in "${@:2}"; do awk -v n="${n}" '$0 ~ "^" n "\\(\\) *[{(]"{p=1} p{print} p&&/^[})]$/{exit}' "$1"; done; }
K='BOLD="<b>" RESET="</b>"
print_error() { printf "E %s\n" "$*"; }; print_warn() { printf "W %s\n" "$*"; }; print_ok() { printf "O %s\n" "$*"; }
die() { printf "DIE %s\n" "$*"; exit 1; }
CONVERGENCE_HINT=""; CONVERGENCE_PAUSED_BY=x'
anders=0
v() { # v <Name> <alter Text> <neuer Text>
    local x y e=GLEICH
    x=$(bash -c "${K}
$2" 2>&1; echo "rc=$?"); y=$(bash -c "${K}
$3" 2>&1; echo "rc=$?")
    [[ "${x}" = "${y}" ]] || { e=ANDERS; anders=1; }
    echo "${e} | $1 | $(tr '\n' '~' <<< "${x}")"; [[ "${e}" = GLEICH ]] || echo "    neu: $(tr '\n' '~' <<< "${y}")"
}
H=$(f "$1" uint_in_range is_positive_integer has_line_break is_absolute_path row_value list_has list_items_into)
N=$(f "$2" uint_in_range is_positive_integer has_line_break is_absolute_path path_from_dir row_value list_has list_items_into)
mkdir -p /tmp/o/a/b; ln -s /tmp/o/a /tmp/o/link
for p in '' /abs /abs/../x ./cache cache ../up a/./b '~/x' 'mit blank' link/b; do
    v "D1 Schreiben '${p}'" "value='${p}'; old_dir=/tmp/o; for i in 1; do [[ -n \"\${value}\" && \"\${value}\" != /* ]] || continue; echo SETZE \$(realpath -m \"\${old_dir}/\${value}\"); done" \
        "${N}
value='${p}'; old_dir=/tmp/o; for i in 1; do dest=\$(path_from_dir \"\${old_dir}\" \"\${value}\") || exit \$?; [[ \"\${dest}\" != \"\${value}\" ]] || continue; echo SETZE \${dest}; done"
    v "D1 Vergleich '${p}'" "o='${p}'; [[ -z \"\${o}\" || \"\${o}\" == /* ]] || o=\$(realpath -m \"/tmp/o/\${o}\") || exit \$?; echo \"[\${o}]\"" \
        "${N}
o='${p}'; o=\$(path_from_dir /tmp/o \"\${o}\") || exit \$?; echo \"[\${o}]\""
done
for x in '' 0 9 09 200 -1 a 1a ' 1' 999999999999999999; do
    v "D2 fd '${x}'" "$(f "$1" holds_operation_lock); OPERATION_LOCK_FILE=/tmp/l; exec 9>/tmp/l; LANCACHE_OPERATION_LOCK_FD='${x}' holds_operation_lock" \
        "${N}
$(f "$2" holds_operation_lock); OPERATION_LOCK_FILE=/tmp/l; exec 9>/tmp/l; LANCACHE_OPERATION_LOCK_FD='${x}' holds_operation_lock"
done
for x in 50 50g 2048m 2047m 1048576k 0 0g '' x 050g -5; do
    v "D2 Cache '${x}'" "${H}
$(f "$1" cache_size_gb_from_env); cache_size_gb_from_env '${x}'" "${N}
$(f "$2" cache_size_gb_from_env); cache_size_gb_from_env '${x}'"
done
v "D4 Link" "cd /tmp/o/link/b; pwd -P" "$(f "$2" physical_dir); cd /tmp/o/link/b; physical_dir ."
for w in "0 0" "1 0" "0 1" "1 1"; do
    S="host_unit_command() { echo \"systemctl \$2 \$1\"; }; CONVERGE_TIMER_UNIT=t; CONVERGENCE_TIMER_WAS_ENABLED=${w% *}; CONVERGENCE_TIMER_WAS_ACTIVE=${w#* }; ROLLBACK_RUNS=1; SCRIPT_DIR=/s; LANCACHE_REPO_URL=u; DEFAULT_INSTALL_DIR=/d
resume_convergence() { echo RESUME; }; put_settings_back() { return 1; }; with_env_lock() { return 1; }; restart_noted_stack() { return 1; }; WORK_PATHS=(/tmp/c1); SECONDARY_ENTRY=''; SETTINGS_COMPLETE=0; SETTINGS_FILE=/tmp/env; SETTINGS_COPY=/tmp/c1; SETTINGS_OVERRIDE_COPY=/tmp/fehlt; ENV_CHANGE_FILE=/tmp/env; ENV_CHANGE_ROWS=(); install_dir=/i; stack_stopped=1; stack_was_running=1; : > /tmp/c1
list_has() { return 0; }"
    F='convergence_resume_command keep_convergence_paused rollback_is_over print_recovery_help die_with_recovery_help die_convergence_kept_paused resume_convergence_at_exit settings_exit env_change_exit resumed_update_stopped restore_cleanup'
    A=$(f "$1" ${F}); B=$(f "$2" ${F})
    for a in 'die_convergence_kept_paused "Kaputt." /x' 'resume_convergence_at_exit 3' 'settings_exit 4' 'env_change_exit 5' 'resumed_update_stopped 0' 'resumed_update_stopped 7' 'restore_cleanup 2 0' 'restore_cleanup 0 1' 'CONVERGENCE_PAUSED_BY=; restore_cleanup 2 0'; do
        E="rm -f /tmp/c1.kept; ${a}; r=\$?; echo \"rc=\$r by=[\${CONVERGENCE_PAUSED_BY}] kept=\$(ls /tmp/c1*)\""
        v "D6 ${w} ${a}" "${A}
${S}
${E}" "${B}
${S}
${E}"
    done
done
S='host_ipv4_addresses() { echo "10.0.0.2 24 eth0"; }; is_loopback_ip() { return 1; }; terminal_available() { return 1; }; WIZARD_INTROSPECT_MODE=0; lan_ip_state_into() { :; }'
for x in 10.0.0.2 10.0.0.3 ''; do
    v "D7 HTTPS-IP '${x}'" "${H}
$(f "$1" ensure_host_ipv4); ${S}; h='${x}'; ensure_host_ipv4 '10.0.0.2 ' 10.0.0.2 \${h:+\"\${h}\"}" "${N}
$(f "$2" ensure_host_ipv4); ${S}; h='${x}'; ensure_host_ipv4 '10.0.0.2 ' 10.0.0.2 \"\${h}\""
done
exit "${anders}"
