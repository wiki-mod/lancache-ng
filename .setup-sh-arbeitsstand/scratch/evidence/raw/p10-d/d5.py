s=open('d.sh').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
# G1
r('''        bash "${STACK_SETUP_SH}" compose "${install_dir}" "$@"
''','''        env -u STACK_SETUP_SH bash "${STACK_SETUP_SH}" compose "${install_dir}" "$@"
''')
# G2
r('''        STACK_SETUP_SH="${dir%/"${PROD_STACK_REL}"}/setup.sh" stack_compose "${dir}" "${dir}/.env" up -d
''','''        ( STACK_SETUP_SH="${dir%/"${PROD_STACK_REL}"}/setup.sh" stack_compose "${dir}" "${dir}/.env" up -d )
''')
# G3
r('"${COMPOSE_OVERRIDE_FILES[@]/#/${settings}/}"','"${COMPOSE_OVERRIDE_FILES[@]/#/"${settings}/"}"',2)
# G4
r('''    install_packages "missing tool(s) ${missing[*]}" "${packages[@]}" \\
''','''    install_packages "missing tool(s) ${missing[*]}" "${packages[@]}" >&2 \\
''')
r('        install_missing_tools curl >&2\n','        install_missing_tools curl\n')
# G5
r('''        for f in "${CHANNEL_STACK_FILES[@]}"; do
            rm -f -- "${LANCACHE_UPDATE_REPO}/${PROD_STACK_REL}/${f}" \\
                || { print_error "Failed to remove ${LANCACHE_UPDATE_REPO}/${PROD_STACK_REL}/${f} (exit $?)."; return 1; }
        done
''','''        remove_stack_settings "${LANCACHE_UPDATE_REPO}/${PROD_STACK_REL}" || return 1
''')
r('''    for f in "${CHANNEL_STACK_FILES[@]}"; do
        rm -f -- "${dir}/${PROD_STACK_REL}/${f}" || die "Failed to remove ${dir}/${PROD_STACK_REL}/${f} (exit $?)."
    done
''','''    remove_stack_settings "${dir}/${PROD_STACK_REL}" || exit $?
''')
r('''        for f in "${CHANNEL_STACK_FILES[@]}" .env.lock; do
            rm -f -- "${dir}/${f}" || die "Failed to remove ${dir}/${f} (exit $?)."
        done
''','''        remove_stack_settings "${dir}" || exit $?
''')
r('''    for f in "${CHANNEL_STACK_FILES[@]}" .env.lock; do
        rm -f -- "${root}/${PROD_STACK_REL}/${f}" || die "Failed to remove ${root}/${PROD_STACK_REL}/${f} (exit $?)."
    done
''','''    remove_stack_settings "${root}/${PROD_STACK_REL}" "$2" || exit $?
''')
r('        remove_root_checkout "${DEFAULT_INSTALL_DIR}"\n','        remove_root_checkout "${DEFAULT_INSTALL_DIR}" "${install_dir}"\n')
i=s.index('remove_root_checkout() {'); j=s.rfind('\n}\n',0,i)+3
s=s[:j]+'''
# What: removes the settings files of the stack dir $1
# Why: an override that the stack dir $2 lacks stays
# From: Issue #1683 | PR #2002
remove_stack_settings() {
    local dir="$1" active="${2:-}" settings="" f
    [[ -z "${active}" ]] || settings=$(stack_settings_dir "${active}") || return $?
    for f in "${CHANNEL_STACK_FILES[@]}" .env.lock; do
        if [[ -n "${active}" && "${f}" != .env* && -f "${dir}/${f}" ]] \\
            && ! { [[ -f "${settings}/${f}" ]] && yes_no_or_die "${dir}/${f}" cmp -s -- "${dir}/${f}" "${settings}/${f}"; }; then
            print_warn "${dir}/${f} stays: ${settings} does not have it like this. Copy it there if the stack needs it, or remove it."
            continue
        fi
        rm -f -- "${dir}/${f}" || { print_error "Failed to remove ${dir}/${f} (exit $?)."; return 1; }
    done
}
'''+s[j:]
# G6
r('[[ -f "${ENV_FILE}" || -f "${ENV_FILE}.local" ]]','has_settings_file "${INSTALL_DIR}"',3)
open('d.sh','w').write(s)
s=open('d.sh').read()
r('channel="$3" target="$4" dir old="" f\n','channel="$3" target="$4" dir old=""\n')
r('local name="$1" dirs dir stored f\n','local name="$1" dirs dir stored\n')
open('d.sh','w').write(s)
