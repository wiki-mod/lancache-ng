s=open('d.sh').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r('''    local env_file="${1:-}" tag="${LANCACHE_IMAGE_TAG:-}" channel="" words kind

    words=$(lancache_channel_words) || exit $?
''','''    local env_file="${1:-}" tag="${LANCACHE_IMAGE_TAG:-}" channel="" kind

''')
r('''    if [[ -n "${channel}" ]] && list_has "${channel}" "${words}"; then
        lancache_stack_pointer_channel_for "${channel}"
        return 0
    elif [[ -n "${channel}" ]]; then
        validate_lancache_image_channel "${channel}"
    fi
''','''    if [[ -n "${channel}" ]]; then
        validate_lancache_image_channel "${channel}"
        lancache_stack_pointer_channel_for "${channel}"
        return 0
    fi
''')
open('d.sh','w').write(s)
