s=open('d.sh').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r('key_file="${key_dir}/docker.gpg"','key_file="${key_dir}/docker.asc"')
r('''    apt_install ca-certificates curl gnupg \\
        || die "Failed to install ca-certificates, curl and gnupg (exit $?)."
''','''    apt_install ca-certificates curl \\
        || die "Failed to install ca-certificates and curl (exit $?)."
''')
r('''    # What: gpg replaces an existing key without asking
    # Why: a rerun has no terminal for gpg's question
    # From: Issue #1683
    curl -fsSL "${DOCKER_REPO_URL}/${os_id}/gpg" \\
        | gpg --batch --yes --dearmor -o "${key_file}" \\
        || die "Failed to install Docker's apt signing key (exit $?)."
    chmod a+r "${key_file}" || die "Failed to make Docker's apt signing key readable (exit $?)."
''','''    # What: apt reads the key as text; the old one stays
    # Why: a broken download must not replace a good key
    # From: Issue #1683
    write_file_atomically "${key_file}" 0644 -- curl -fsSL "${DOCKER_REPO_URL}/${os_id}/gpg" \\
        || die "Failed to install Docker's apt signing key (exit $?)."
''')
open('d.sh','w').write(s)
