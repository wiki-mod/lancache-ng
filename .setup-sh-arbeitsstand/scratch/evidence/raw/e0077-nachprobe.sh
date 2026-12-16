#!/usr/bin/env bash
# E-0077 Nachprobe: Endpunkt von V-10/V-11 und install_missing_tools ohne Root.
# Funktionen werden unverändert aus der Baseline gezogen und unter den Optionen
# von setup.sh (Zeile 18: set -euo pipefail) in Containern ausgeführt.
set -u
B="${1:?Pfad zur Baseline setup.sh}"
harness() {
    printf 'set -euo pipefail\n'
    printf 'RED= GREEN= YELLOW= BOLD= CYAN= RESET=\n'
    sed -n '67p' "$B"                                   # DOCKER_BUILDX_PLUGIN
    grep -E '^(print_step|print_error|die)\(\)|^print_error\(\)|^die\(\) ' "$B"
    local f
    for f in command_available host_package_manager apt_install announce_install install_packages \
             apk_install apt_package_available apt_package_candidate_version package_name_for_tool \
             install_missing_tools tool_usable require_docker_buildx; do
        awk -v f="$f" '$0 ~ "^" f "\\(\\) *\\{" {p=1} p {print} p && /^\}/ {exit}' "$B"
    done
}
run() {
    local title="$1"; shift
    local rc=0
    printf '=== %s\n' "$title"
    harness | docker run -i --rm "$@" || rc=$?
    printf -- '--- rc=%s\n' "$rc"
}
# Fall A: Debian trixie, docker.io + docker-cli ohne Buildx; Aufruf wie in 5018.
run 'A: require_docker_buildx auf trixie mit docker.io + docker-cli' debian:trixie bash -c '
cat > /h.sh
apt-get update -qq >/dev/null && apt-get install -y -qq --no-install-recommends docker.io docker-cli >/dev/null 2>&1 || exit 90
bash -c ". /h.sh; require_docker_buildx \"resolve LANCACHE_IMAGE_CHANNEL=nightly\"; echo nicht-erreicht"'
# Fall B: install_missing_tools als Nicht-Root (backup ruft "tar rsync", 6188; kein require_root).
run 'B: install_missing_tools tar rsync als UID 65534' --user 65534 debian:trixie bash -c '
cat > /tmp/h.sh
command -v rsync >/dev/null; echo "rsync vorher vorhanden: rc=$?"
bash -c ". /tmp/h.sh; install_missing_tools tar rsync; echo nicht-erreicht"'
