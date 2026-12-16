#!/usr/bin/env bash
# E-0077 Suche (Abschnitte 3 und 4): alle Suchbefehle mit vollständiger Ausgabe und rc.
# Aufruf: bash e0077-suche.sh <baseline/setup.sh> <main-checkout> <sot.yml> <ci.sh> <lng.rs>
set -u
B="${1:?baseline}" M="${2:?main checkout}" S="${3:?sot}" C="${4:?ci.sh}" R="${5:?lng.rs}"
s() { printf '\n$ %s\n' "$1"; bash -c "$1"; printf '[rc=%s]\n' "$?"; }
printf 'origin/current_dev: %s\n' "$(git -C "$M" rev-parse origin/current_dev)"
# Abschnitt 3: Aufrufer der Installations- und Prüffunktionen (Definitionszeilen ausgenommen).
for f in install_missing_tools install_packages apt_install apk_install install_health_gate_tools \
         install_secret_generator_tools install_docker_parts tool_usable require_functional_check_tool \
         require_docker_buildx compose_v2_version verify_docker_installation os_release_field \
         host_package_manager package_name_for_tool apt_package_available announce_install \
         ensure_stack_requirements_installed require_root verify_stack_functional_health \
         _verify_healthz_endpoint lancache_channel_image_refs assert_resolved_image_tag_platform_supported; do
    s "grep -nE '(^|[^_[:alnum:]])${f}([^_[:alnum:]]|\$)' '$B' | grep -vE '^[0-9]+:${f}\\(\\) *[{(]'"
done
s "grep -nE '^(require|ensure)_[a-z_]+\\(\\)' '$B'"
s "grep -nE '(^|[^_[:alnum:]])command_available ' '$B'"
s "grep -nE 'command -v|type -P|type -p|(^|[ (;])hash [a-z]|which ' '$B'"
s "grep -nE 'docker (compose version|buildx version|info|--version|version)' '$B'"
s "grep -nE '(^|[^_[:alnum:]-])(apt-get|apt-cache|dnf|yum|apk|pacman|rpm|dpkg|dpkg-query|yum-config-manager) ' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
s "grep -nE 'buildx|BUILDX' '$B'"
s "grep -nE '/etc/os-release|os-release' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
s "grep -nE '^set |^shopt|^trap ' '$B'"
# Abschnitt 4: repositoryweit (origin/current_dev).
for p in 'install-requirements' 'bind-tools' 'bind9-dnsutils' 'dnsutils' 'bind-utils' 'util-linux' 'iproute' \
         'docker-compose-plugin' 'docker-buildx' 'docker-cli-compose' 'docker-cli-buildx' 'docker\.io' 'os-release' \
         'get\.docker\.com' 'download\.docker\.com' 'apk add' 'apt-get install' 'dnf install' 'pacman -S' \
         'busybox' 'argon2' 'rsync' 'host_tools'; do
    s "git -C '$M' grep -lE '$p' origin/current_dev -- ."
done
s "grep -nE 'host_tools|flock|secret_generators|archive_compressors|os_release_file|bind-tools|util-linux|iproute|docker-cli-compose|docker-cli-buildx|rsync|argon2' '$S'"
s "sed -n '19304,19327p;13536,13570p;16393,16402p' '$C'"
s "grep -nE '_ci_setup_run ' '$C'"
s "grep -nE 'os-release|apt-get|apk add|command -v|busybox|docker buildx|compose version|docker info' '$R'"
s "sed -n '13895,13906p' '$R'"
s "git -C '$M' show origin/current_dev:docs/README.md | sed -n '530,533p'"
s "git -C '$M' show origin/current_dev:docs/design-plannings/capability-inventory.md | sed -n '368,374p'"
# Nachtrag: andere Darstellungen derselben Prüfungen (Strich-Begründungen I-0084, I-0090/91, I-0102, I-0294).
s "grep -nE '\\[\\[ -x |\\[ -x |test -x ' '$B'"
s "grep -niE 'busybox' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
s "grep -nE 'apt-cache (show|madison|search)|dpkg (-s|-l|--status)|dpkg-query|rpm -q[^a]|apk info|pacman -Q' '$B'"
s "grep -nE '\\b(dnf|yum|apk|pacman|apt-get) (install|add|-S)' '$B' | grep -vE '^[0-9]+:[[:space:]]*#'"
